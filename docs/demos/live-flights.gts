import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { array, hash } from '@ember/helper';
import { registerDestructor } from '@ember/destroyable';
import { on } from '@ember/modifier';

import { MaplibreGl } from '@prysmex-engineering/ember-mapbox-gl/maplibre';

import { bearing, distance, greatCircle, wrap } from './lib/geo.ts';

import type { LngLat } from './lib/geo.ts';
import type Owner from '@ember/owner';
import type { Map, MapLayerMouseEvent } from 'maplibre-gl';

const AIRPORTS: Record<string, { city: string; at: LngLat }> = {
  JFK: { city: 'New York', at: [-73.7781, 40.6413] },
  LAX: { city: 'Los Angeles', at: [-118.4085, 33.9416] },
  ORD: { city: 'Chicago', at: [-87.9073, 41.9742] },
  YVR: { city: 'Vancouver', at: [-123.1815, 49.1967] },
  MEX: { city: 'Mexico City', at: [-99.0721, 19.4361] },
  BOG: { city: 'Bogotá', at: [-74.1469, 4.7016] },
  GRU: { city: 'São Paulo', at: [-46.4731, -23.4356] },
  SCL: { city: 'Santiago', at: [-70.7858, -33.393] },
  LHR: { city: 'London', at: [-0.4543, 51.47] },
  CDG: { city: 'Paris', at: [2.5479, 49.0097] },
  FRA: { city: 'Frankfurt', at: [8.5622, 50.0379] },
  MAD: { city: 'Madrid', at: [-3.5676, 40.4983] },
  IST: { city: 'Istanbul', at: [28.8146, 41.2753] },
  CAI: { city: 'Cairo', at: [31.4056, 30.1219] },
  JNB: { city: 'Johannesburg', at: [28.246, -26.1392] },
  DXB: { city: 'Dubai', at: [55.3657, 25.2532] },
  DEL: { city: 'Delhi', at: [77.1025, 28.5562] },
  SIN: { city: 'Singapore', at: [103.9915, 1.3644] },
  HKG: { city: 'Hong Kong', at: [113.9185, 22.308] },
  PEK: { city: 'Beijing', at: [116.5975, 40.0799] },
  NRT: { city: 'Tokyo', at: [140.3929, 35.772] },
  SYD: { city: 'Sydney', at: [151.1772, -33.9399] },
  AKL: { city: 'Auckland', at: [174.785, -37.0082] },
  HNL: { city: 'Honolulu', at: [-157.9225, 21.3187] },
};
const CODES = Object.keys(AIRPORTS);
const FLIGHTS = 70;
const CRUISE_KMH = 900;
/** Simulated time runs this much faster than real time. */
const TIME_LAPSE = 1500;

interface Leg {
  id: string;
  from: string;
  to: string;
  arc: LngLat[];
  meters: number;
}

interface Flight {
  leg: Leg;
  t: number;
}

let seed = 7;
function random() {
  seed = (seed * 16807) % 2147483647;
  return (seed - 1) / 2147483646;
}

function leg(from: string, number: number): Leg {
  let to = from;
  while (to === from) to = CODES[Math.floor(random() * CODES.length)]!;
  const a = AIRPORTS[from]!.at;
  const b = AIRPORTS[to]!.at;
  return { id: `EM${100 + number}`, from, to, arc: greatCircle(a, b, 128), meters: distance(a, b) };
}

/** Where along its arc a flight is: the point, and the heading there. */
function locate({ leg: { arc }, t }: Flight): { at: LngLat; heading: number; index: number } {
  const x = t * (arc.length - 1);
  const i = Math.min(arc.length - 2, Math.floor(x));
  const f = x - i;
  const a = arc[i]!;
  const b = arc[i + 1]!;
  return { at: [a[0] + (b[0] - a[0]) * f, a[1] + (b[1] - a[1]) * f], heading: bearing(a, b), index: i };
}

function routesOf(flights: Flight[]) {
  return {
    type: 'geojson',
    data: {
      type: 'FeatureCollection',
      features: flights.map(({ leg }) => ({
        type: 'Feature',
        properties: {},
        geometry: { type: 'LineString', coordinates: leg.arc },
      })),
    },
  } as const;
}

/** An airliner seen from above, nose up (north), drawn on a canvas: `map.image` takes the pixels. */
function planeImage(color: string): ImageData {
  const size = 64;
  const ctx = document.createElement('canvas').getContext('2d', { willReadFrequently: true })!;
  ctx.canvas.width = ctx.canvas.height = size;
  ctx.translate(size / 2, size / 2);
  ctx.fillStyle = color;
  ctx.strokeStyle = 'rgba(0,0,0,0.55)';
  ctx.lineWidth = 2;
  ctx.beginPath();
  // fuselage, wings, tail
  ctx.moveTo(0, -28);
  ctx.bezierCurveTo(4, -24, 4, -16, 4, -8);
  ctx.lineTo(28, 6);
  ctx.lineTo(28, 11);
  ctx.lineTo(4, 5);
  ctx.lineTo(3, 18);
  ctx.lineTo(11, 25);
  ctx.lineTo(11, 28);
  ctx.lineTo(0, 25);
  ctx.lineTo(-11, 28);
  ctx.lineTo(-11, 25);
  ctx.lineTo(-3, 18);
  ctx.lineTo(-4, 5);
  ctx.lineTo(-28, 11);
  ctx.lineTo(-28, 6);
  ctx.lineTo(-4, -8);
  ctx.bezierCurveTo(-4, -16, -4, -24, 0, -28);
  ctx.closePath();
  ctx.stroke();
  ctx.fill();
  return ctx.getImageData(0, 0, size, size);
}

/**
 * An animated image: `map.image` hands it to `addImage`, and the map calls `render()` before each
 * frame. This one is Mapbox's pulsing dot, an expanding ring that fades out.
 */
function pulsingDot(size = 120) {
  let ctx: CanvasRenderingContext2D;
  let map: Map | undefined;
  return {
    width: size,
    height: size,
    data: new Uint8ClampedArray(size * size * 4),
    onAdd(m: Map) {
      map = m;
      ctx = document.createElement('canvas').getContext('2d', { willReadFrequently: true })!;
      ctx.canvas.width = ctx.canvas.height = size;
    },
    onRemove() {
      map = undefined;
    },
    render() {
      const t = (performance.now() % 1800) / 1800;
      const inner = (size / 2) * 0.22;
      const outer = (size / 2) * 0.7 * t + inner;
      ctx.clearRect(0, 0, size, size);
      ctx.beginPath();
      ctx.arc(size / 2, size / 2, outer, 0, Math.PI * 2);
      ctx.fillStyle = `rgba(255, 170, 90, ${0.5 * (1 - t)})`;
      ctx.fill();
      ctx.beginPath();
      ctx.arc(size / 2, size / 2, inner, 0, Math.PI * 2);
      ctx.fillStyle = '#ffb35c';
      ctx.strokeStyle = '#fff';
      ctx.lineWidth = 3;
      ctx.fill();
      ctx.stroke();
      this.data = ctx.getImageData(0, 0, size, size).data;
      map?.triggerRepaint();
      return true; // the image changed
    },
  };
}

const airports = {
  type: 'geojson',
  data: {
    type: 'FeatureCollection',
    features: CODES.map((code) => ({
      type: 'Feature',
      properties: { code },
      geometry: { type: 'Point', coordinates: AIRPORTS[code]!.at },
    })),
  },
} as const;

const airportLayer = {
  id: 'airports',
  type: 'symbol',
  layout: {
    'icon-image': 'pulsing-dot',
    'icon-size': 0.5,
    'icon-allow-overlap': true,
    'text-field': ['get', 'code'],
    'text-font': ['Noto Sans Regular'],
    'text-size': 11,
    'text-offset': [0, 1.3],
    'text-anchor': 'top',
  },
  paint: { 'text-color': '#ffd9a8', 'text-halo-color': '#0b1a3d', 'text-halo-width': 1.5 },
} as const;

const routeLayer = {
  id: 'routes',
  type: 'line',
  paint: { 'line-color': '#5b7fe8', 'line-width': 1, 'line-opacity': 0.35, 'line-dasharray': [2, 3] },
} as const;

const trailLayer = {
  id: 'trails',
  type: 'line',
  layout: { 'line-cap': 'round' },
  paint: { 'line-color': '#7fa2f7', 'line-width': 1.6, 'line-opacity': 0.8 },
} as const;

const sky = {
  'sky-color': '#020817',
  'horizon-color': '#1d3b8f',
  'fog-color': '#020817',
  'atmosphere-blend': ['interpolate', ['linear'], ['zoom'], 0, 1, 5, 1, 7, 0],
};
const globe = { type: 'globe' } as const;

/**
 * 70 simulated flights on great circles, at 60 frames a second. The flights are tracked state:
 * every frame replaces the array, and the getters below turn it into GeoJSON. The sources see new
 * `data` and call `setData`; nothing else touches the map. Following a flight is the same idea:
 * `@center` reads its position.
 */
export default class LiveFlights extends Component {
  @tracked flights: Flight[] = Array.from({ length: FLIGHTS }, (_, i) => ({ leg: leg(CODES[i % CODES.length]!, i), t: random() }));
  // Only replaced when a flight lands: the dashed routes don't change every frame.
  @tracked routes = routesOf(this.flights);
  @tracked selectedId?: string;
  @tracked zoom?: number;
  @tracked cursor = '';

  plane = planeImage('#e8eeff');
  selectedPlane = planeImage('#ff8a3d');
  dot = pulsingDot();
  frame = 0;
  last = 0;
  legs = FLIGHTS;

  constructor(owner: Owner, args: object) {
    super(owner, args);
    registerDestructor(this, () => cancelAnimationFrame(this.frame));
  }

  mapLoaded = (map: Map) => {
    map.once('idle', () => {
      this.last = performance.now();
      this.frame = requestAnimationFrame(this.tick);
    });
  };

  tick = (now: number) => {
    const hours = (Math.min(100, now - this.last) / 3_600_000) * TIME_LAPSE;
    this.last = now;
    let landed = false;
    this.flights = this.flights.map((flight) => {
      const t = flight.t + (CRUISE_KMH * 1000 * hours) / flight.leg.meters;
      if (t < 1) return { leg: flight.leg, t };
      // Landed: take off again from there, to somewhere new (keeping the flight number).
      landed = true;
      const next = leg(flight.leg.to, this.legs++);
      return { leg: { ...next, id: flight.leg.id }, t: 0 };
    });
    if (landed) this.routes = routesOf(this.flights);
    this.frame = requestAnimationFrame(this.tick);
  };

  get trails() {
    return {
      type: 'geojson',
      data: {
        type: 'FeatureCollection',
        features: this.flights.map((flight) => {
          const { at, index } = locate(flight);
          return {
            type: 'Feature',
            properties: {},
            geometry: { type: 'LineString', coordinates: [...flight.leg.arc.slice(0, index + 1), at] },
          };
        }),
      },
    } as const;
  }

  get planes() {
    return {
      type: 'geojson',
      data: {
        type: 'FeatureCollection',
        features: this.flights.map((flight) => {
          const { at, heading } = locate(flight);
          return {
            type: 'Feature',
            properties: { id: flight.leg.id, heading },
            geometry: { type: 'Point', coordinates: wrap(at) },
          };
        }),
      },
    } as const;
  }

  // The selected plane in orange, on top: two images, picked per feature.
  get planeLayer() {
    const selected = this.selectedId ?? '';
    return {
      id: 'planes',
      type: 'symbol',
      layout: {
        'icon-image': ['case', ['==', ['get', 'id'], selected], 'plane-selected', 'plane'],
        'icon-size': ['case', ['==', ['get', 'id'], selected], 0.75, 0.45],
        'icon-rotate': ['get', 'heading'],
        'icon-rotation-alignment': 'map',
        'icon-allow-overlap': true,
        'icon-ignore-placement': true,
        'symbol-sort-key': ['case', ['==', ['get', 'id'], selected], 1, 0],
      },
    } as const;
  }

  get selected() {
    return this.flights.find((f) => f.leg.id === this.selectedId);
  }

  get selectedInfo() {
    const flight = this.selected;
    if (!flight) return undefined;
    const { from, to, meters } = flight.leg;
    return {
      id: flight.leg.id,
      from: `${AIRPORTS[from]!.city} (${from})`,
      to: `${AIRPORTS[to]!.city} (${to})`,
      percent: Math.round(flight.t * 100),
      remainingKm: Math.round(((1 - flight.t) * meters) / 1000).toLocaleString('en'),
    };
  }

  /** While a flight is selected, the camera follows it. */
  get followCenter(): LngLat | undefined {
    return this.selected ? wrap(locate(this.selected).at) : undefined;
  }

  select = (event: MapLayerMouseEvent) => {
    const id = event.features?.[0]?.properties.id as string | undefined;
    if (!id) return;
    this.selectedId = id;
    this.zoom = Math.max(event.target.getZoom(), 3.4);
  };

  unfollow = () => {
    this.selectedId = undefined;
  };

  pointer = () => (this.cursor = 'pointer');
  resetCursor = () => (this.cursor = '');

  <template>
    <MaplibreGl
      class="demo-map demo-map--space"
      @initOptions={{hash style="https://tiles.openfreemap.org/styles/dark" center=(array 10 30) zoom=1.5}}
      @projection={{globe}}
      @sky={{sky}}
      @center={{this.followCenter}}
      @zoom={{this.zoom}}
      @cursor={{this.cursor}}
      @mapLoaded={{this.mapLoaded}}
      as |map|
    >
      {{map.on "click" this.select layerId="planes"}}
      {{map.on "mouseenter" this.pointer layerId="planes"}}
      {{map.on "mouseleave" this.resetCursor layerId="planes"}}
      {{map.on "dragstart" this.unfollow}}

      <map.source @options={{this.routes}} as |source|>
        <source.layer @layer={{routeLayer}} />
      </map.source>
      <map.source @options={{this.trails}} as |source|>
        <source.layer @layer={{trailLayer}} />
      </map.source>
      <map.image @imageId="pulsing-dot" @image={{this.dot}} @options={{hash pixelRatio=2}}>
        <map.source @options={{airports}} as |source|>
          <source.layer @layer={{airportLayer}} />
        </map.source>
      </map.image>
      {{! the planes layer renders once both of its images are on the map }}
      <map.image @imageId="plane" @image={{this.plane}} @options={{hash pixelRatio=2}}>
        <map.image @imageId="plane-selected" @image={{this.selectedPlane}} @options={{hash pixelRatio=2}}>
          <map.source @options={{this.planes}} as |source|>
            <source.layer @layer={{this.planeLayer}} />
          </map.source>
        </map.image>
      </map.image>

      <div class="demo-panel demo-panel--bottom demo-panel--wide">
        {{#if this.selectedInfo}}
          <strong>{{this.selectedInfo.id}}</strong>
          {{this.selectedInfo.from}} → {{this.selectedInfo.to}} · {{this.selectedInfo.percent}}% ·
          {{this.selectedInfo.remainingKm}} km to go
          <button type="button" {{on "click" this.unfollow}}>Stop following</button>
        {{else}}
          {{this.flights.length}} flights, time-lapse ×{{TIME_LAPSE}}. Click a plane to follow it.
        {{/if}}
      </div>
    </MaplibreGl>
  </template>
}
