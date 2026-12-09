import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { array, fn, hash } from '@ember/helper';
import { on } from '@ember/modifier';

import { MaplibreGl } from '@prysmex-engineering/ember-mapbox-gl/maplibre';

import { area, length } from './lib/geo.ts';

import type { LngLat } from './lib/geo.ts';
import type { MapLayerMouseEvent, MapMouseEvent } from 'maplibre-gl';

type Mode = 'polygon' | 'line';

// Central Park's four corners, to start with (the park itself is 3.41 km²).
const CENTRAL_PARK: LngLat[] = [
  [-73.9819, 40.7681],
  [-73.958, 40.8006],
  [-73.9493, 40.7968],
  [-73.9731, 40.7644],
];

const HANDLES = ['draw-vertices', 'draw-midpoints'];

const fill = {
  id: 'draw-fill',
  type: 'fill',
  filter: ['==', ['geometry-type'], 'Polygon'],
  paint: { 'fill-color': '#3a6ee8', 'fill-opacity': 0.18 },
} as const;

const outline = {
  id: 'draw-outline',
  type: 'line',
  layout: { 'line-join': 'round', 'line-cap': 'round' },
  paint: { 'line-color': '#2f5fd0', 'line-width': 3 },
} as const;

const midpointLayer = {
  id: 'draw-midpoints',
  type: 'circle',
  paint: {
    'circle-radius': 4.5,
    'circle-color': '#ffffff',
    'circle-stroke-color': '#2f5fd0',
    'circle-stroke-width': 1.5,
    'circle-opacity': 0.9,
  },
} as const;

const vertexLayer = {
  id: 'draw-vertices',
  type: 'circle',
  paint: {
    'circle-radius': ['case', ['boolean', ['get', 'first'], false], 8, 6.5],
    'circle-color': ['case', ['boolean', ['get', 'first'], false], '#e04e39', '#ffffff'],
    'circle-stroke-color': '#2f5fd0',
    'circle-stroke-width': 2.5,
  },
} as const;

function point(coordinates: LngLat, properties: object = {}) {
  return { type: 'Feature', properties, geometry: { type: 'Point', coordinates } } as const;
}

function formatArea(m2: number) {
  if (m2 >= 1e6) return `${(m2 / 1e6).toFixed(2)} km²`;
  if (m2 >= 1e4) return `${(m2 / 1e4).toFixed(2)} ha`;
  return `${Math.round(m2)} m²`;
}

function formatLength(m: number) {
  return m >= 1000 ? `${(m / 1000).toFixed(2)} km` : `${Math.round(m)} m`;
}

/**
 * A drawing tool in about 150 lines, with no plugin: the vertices are tracked state, the shape,
 * its handles and the measurements are getters over them, and the layers draw the getters.
 *
 * The listeners that move a vertex exist only while you drag one: `map.on` inside an `{{#if}}`
 * comes and goes with it.
 */
export default class DrawMeasure extends Component {
  @tracked mode: Mode = 'polygon';
  @tracked vertices: LngLat[] = CENTRAL_PARK;
  @tracked closed = true;
  @tracked dragging?: number;
  @tracked cursor = 'crosshair';
  justDragged = false;

  get ring(): LngLat[] {
    return this.mode === 'polygon' && this.closed ? [...this.vertices, this.vertices[0]!] : this.vertices;
  }

  get shape() {
    const v = this.vertices;
    const polygon = this.mode === 'polygon' && this.closed && v.length >= 3;
    return {
      type: 'geojson',
      data: polygon
        ? { type: 'Feature', properties: {}, geometry: { type: 'Polygon', coordinates: [this.ring] } }
        : { type: 'Feature', properties: {}, geometry: { type: 'LineString', coordinates: v } },
    } as const;
  }

  get handles() {
    const v = this.vertices;
    const ring = this.ring;
    const midpoints = ring.slice(1).map((b, i) => {
      const a = ring[i]!;
      return point([(a[0] + b[0]) / 2, (a[1] + b[1]) / 2], { insertAt: i + 1 });
    });
    const open = this.mode === 'polygon' && !this.closed;
    return {
      vertices: {
        type: 'geojson',
        data: { type: 'FeatureCollection', features: v.map((c, index) => point(c, { index, first: open && index === 0 && v.length >= 3 })) },
      },
      midpoints: { type: 'geojson', data: { type: 'FeatureCollection', features: midpoints } },
    } as const;
  }

  get measurements() {
    const perimeter = length(this.ring);
    if (this.mode === 'line') return [['Length', formatLength(perimeter)]];
    if (!this.closed) return [['Drawn so far', formatLength(perimeter)]];
    return [
      ['Area', formatArea(area(this.vertices))],
      ['Perimeter', formatLength(perimeter)],
    ];
  }

  get hint() {
    if (this.mode === 'polygon' && !this.closed) {
      return this.vertices.length >= 3 ? 'Click the red vertex to close the shape' : 'Click to add vertices';
    }
    return 'Drag a vertex · click a midpoint to add one · right-click a vertex to remove it';
  }

  /** A click on the map adds a vertex; on the first vertex, it closes the polygon. */
  clicked = (event: MapMouseEvent) => {
    if (this.justDragged) return void (this.justDragged = false);
    const [handle] = event.target.queryRenderedFeatures(event.point, { layers: HANDLES });
    if (handle?.layer.id === 'draw-midpoints') {
      const at = handle.properties.insertAt as number;
      this.vertices = [...this.vertices.slice(0, at), event.lngLat.toArray() as LngLat, ...this.vertices.slice(at)];
      return;
    }
    if (handle?.properties.first) return void (this.closed = true);
    if (handle || (this.mode === 'polygon' && this.closed)) return;
    this.vertices = [...this.vertices, event.lngLat.toArray() as LngLat];
  };

  startDrag = (event: MapLayerMouseEvent) => {
    if (event.originalEvent.button !== 0) return;
    // Stops the map from panning while a vertex moves.
    event.preventDefault();
    this.dragging = event.features![0]!.properties.index as number;
    this.cursor = 'grabbing';
  };

  drag = (event: MapMouseEvent) => {
    const i = this.dragging!;
    this.vertices = this.vertices.map((v, index) => (index === i ? (event.lngLat.toArray() as LngLat) : v));
    this.justDragged = true;
  };

  drop = () => {
    this.dragging = undefined;
    this.cursor = 'crosshair';
    // The click that follows a drag is not a new vertex; one without a drag is.
    setTimeout(() => (this.justDragged = false), 0);
  };

  remove = (event: MapLayerMouseEvent) => {
    event.preventDefault();
    const i = event.features![0]!.properties.index as number;
    this.vertices = this.vertices.filter((_, index) => index !== i);
    if (this.vertices.length < 3) this.closed = false;
  };

  hoverHandle = () => (this.cursor = this.dragging === undefined ? 'pointer' : 'grabbing');
  leaveHandle = () => (this.cursor = this.dragging === undefined ? 'crosshair' : 'grabbing');

  setMode = (mode: Mode) => {
    this.mode = mode;
    this.closed = mode === 'polygon' && this.vertices.length >= 3;
  };

  clear = () => {
    this.vertices = [];
    this.closed = false;
  };

  <template>
    <MaplibreGl
      class="demo-map"
      @initOptions={{hash center=(array -73.9655 40.7825) zoom=12.7 doubleClickZoom=false}}
      @cursor={{this.cursor}}
      as |map|
    >
      {{map.on "click" this.clicked}}
      {{map.on "mousedown" this.startDrag layerId="draw-vertices"}}
      {{map.on "contextmenu" this.remove layerId="draw-vertices"}}
      {{map.on "mouseenter" this.hoverHandle layerId="draw-vertices"}}
      {{map.on "mouseleave" this.leaveHandle layerId="draw-vertices"}}
      {{map.on "mouseenter" this.hoverHandle layerId="draw-midpoints"}}
      {{map.on "mouseleave" this.leaveHandle layerId="draw-midpoints"}}
      {{#if (notUndefined this.dragging)}}
        {{! only while dragging }}
        {{map.on "mousemove" this.drag}}
        {{map.on "mouseup" this.drop}}
      {{/if}}

      <map.source @options={{this.shape}} as |source|>
        <source.layer @layer={{fill}} />
        <source.layer @layer={{outline}} />
      </map.source>
      <map.source @options={{this.handles.midpoints}} as |source|>
        <source.layer @layer={{midpointLayer}} />
      </map.source>
      <map.source @options={{this.handles.vertices}} as |source|>
        <source.layer @layer={{vertexLayer}} />
      </map.source>

      <div class="demo-panel">
        <button type="button" class="demo-toggle {{if (eq this.mode 'polygon') 'active'}}" {{on "click" (fn this.setMode "polygon")}}>Area</button>
        <button type="button" class="demo-toggle {{if (eq this.mode 'line') 'active'}}" {{on "click" (fn this.setMode "line")}}>Distance</button>
        <button type="button" class="demo-toggle" {{on "click" this.clear}}>Clear</button>
        {{#each this.measurements as |row|}}
          <span class="demo-stat"><strong>{{at row 0}}</strong> {{at row 1}}</span>
        {{/each}}
      </div>
      <div class="demo-panel demo-panel--bottom">{{this.hint}}</div>
    </MaplibreGl>
  </template>
}

function eq(a: unknown, b: unknown) {
  return a === b;
}

function notUndefined(value: unknown) {
  return value !== undefined;
}

function at(row: string[], index: number) {
  return row[index];
}
