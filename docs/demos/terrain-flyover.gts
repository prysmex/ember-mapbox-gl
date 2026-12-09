import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { array, hash } from '@ember/helper';
import { registerDestructor } from '@ember/destroyable';
import { on } from '@ember/modifier';

import { MaplibreGl } from '@prysmex-engineering/ember-mapbox-gl/maplibre';

import { destination, easeAngle, measuredLine, smooth } from './lib/geo.ts';

import type { LngLat } from './lib/geo.ts';
import type Owner from '@ember/owner';
import type { Map } from 'maplibre-gl';

/**
 * The walker's Haute Route, Chamonix to Zermatt: its villages and passes, smoothed into a curve.
 * Waypoints, not the trail itself.
 */
const WAYPOINTS: LngLat[] = [
  [6.8694, 45.9237], // Chamonix
  [6.9258, 45.9817], // Argentière
  [6.9586, 46.0306], // Col de Balme
  [6.9969, 46.0563], // Trient
  [7.1147, 46.0292], // Champex
  [7.2128, 46.0789], // Le Châble
  [7.2797, 46.0832], // Cabane du Mont Fort
  [7.3317, 46.0886], // Col de Prafleuri
  [7.3958, 46.0539], // Lac des Dix
  [7.4836, 46.0247], // Arolla
  [7.5097, 46.0897], // Les Haudères
  [7.5592, 46.1219], // Col de Torrent
  [7.6278, 46.135], // Zinal
  [7.7056, 46.2097], // Gruben
  [7.8053, 46.1772], // St. Niklaus
  [7.7491, 46.0207], // Zermatt
];
const ROUTE = smooth(WAYPOINTS, 40);
const PATH = measuredLine(ROUTE);
const DURATION_S = 70;

const dem = {
  tiles: ['https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{z}/{x}/{y}.png'],
  encoding: 'terrarium',
  tileSize: 256,
  maxzoom: 14,
  attribution: 'Terrain: <a href="https://registry.opendata.aws/terrain-tiles/">AWS Terrain Tiles</a>',
} as const;
const hillshadeSource = { type: 'raster-dem', ...dem } as const;
const hillshade = {
  id: 'flyover-hillshade',
  type: 'hillshade',
  paint: { 'hillshade-shadow-color': '#3d3322', 'hillshade-highlight-color': '#ffffff', 'hillshade-exaggeration': 0.55 },
} as const;
const terrain = { exaggeration: 1.4 } as const;

// `lineMetrics` lets a layer colour the line by `line-progress`, 0 at its start and 1 at its end.
const route = {
  type: 'geojson',
  lineMetrics: true,
  data: { type: 'Feature', properties: {}, geometry: { type: 'LineString', coordinates: ROUTE } },
} as const;

const routeCasing = {
  id: 'route-casing',
  type: 'line',
  layout: { 'line-cap': 'round', 'line-join': 'round' },
  paint: { 'line-color': '#ffffff', 'line-width': 7, 'line-opacity': 0.55 },
} as const;

const sky = {
  'sky-color': '#7fb2ff',
  'horizon-color': '#e9f1ff',
  'fog-color': '#dfe9f7',
  'sky-horizon-blend': 0.6,
  'horizon-fog-blend': 0.8,
  'fog-ground-blend': 0.15,
};

/**
 * A camera that flies along a route over 3D terrain. Each frame sets `progress` (tracked): the
 * line layer's paint follows it (the walked part in orange) and the marker moves with it. The
 * camera itself is placed from an altitude behind the walker, looking at them:
 * `calculateCameraOptionsFromTo` turns that into a center, zoom, pitch and bearing.
 */
export default class TerrainFlyover extends Component {
  @tracked progress = 0;
  @tracked playing = false;
  @tracked elevation = 0;
  map?: Map;
  frame = 0;
  last = 0;
  heading = PATH.at(0).bearing;

  constructor(owner: Owner, args: object) {
    super(owner, args);
    registerDestructor(this, () => cancelAnimationFrame(this.frame));
  }

  get position(): LngLat {
    return PATH.at(this.progress * PATH.total).point;
  }

  // The walked part of the route in orange, the rest in white: a paint that follows `progress`.
  get routeLine() {
    const p = Math.min(0.9999, Math.max(0.0001, this.progress));
    return {
      id: 'route-line',
      type: 'line',
      layout: { 'line-cap': 'round', 'line-join': 'round' },
      paint: {
        'line-width': 4,
        'line-gradient': ['step', ['line-progress'], '#e04e39', p, '#3a6ee8'],
      },
    } as const;
  }

  get km() {
    return ((this.progress * PATH.total) / 1000).toFixed(1);
  }

  get totalKm() {
    return (PATH.total / 1000).toFixed(0);
  }

  mapLoaded = (map: Map) => {
    this.map = map;
    // Wait for the terrain's first full frame, then take off.
    map.once('idle', () => this.play());
  };

  play = () => {
    if (this.playing) return;
    if (this.progress >= 1) this.progress = 0;
    this.playing = true;
    this.last = performance.now();
    this.frame = requestAnimationFrame(this.tick);
  };

  pause = () => {
    this.playing = false;
    cancelAnimationFrame(this.frame);
  };

  tick = (now: number) => {
    const dt = Math.min(0.1, (now - this.last) / 1000);
    this.last = now;
    this.progress = Math.min(1, this.progress + dt / DURATION_S);
    this.placeCamera();
    if (this.progress >= 1) this.pause();
    else this.frame = requestAnimationFrame(this.tick);
  };

  placeCamera() {
    const map = this.map;
    if (!map) return;
    const meters = this.progress * PATH.total;
    // Look a little ahead, so the camera turns before the walker does.
    const target = PATH.at(meters).point;
    const ahead = PATH.at(meters + 1500).bearing;
    this.heading = easeAngle(this.heading, ahead, 0.03);

    const ground = map.queryTerrainElevation(target) ?? 2000;
    this.elevation = Math.round(ground / terrain.exaggeration);
    const camera = destination(target, 5500, this.heading + 180);
    // Fly above whichever is higher, the walker or the ground under the camera: a ridge behind
    // the walker must not swallow the camera.
    const below = map.queryTerrainElevation(camera) ?? ground;
    const altitude = Math.max(ground, below) + 3200;
    map.jumpTo(map.calculateCameraOptionsFromTo(camera, altitude, target, ground));
  }

  scrub = (event: Event) => {
    this.pause();
    this.progress = Number((event.target as HTMLInputElement).value);
    this.heading = PATH.at(this.progress * PATH.total + 1500).bearing;
    this.placeCamera();
  };

  <template>
    <MaplibreGl
      class="demo-map"
      @initOptions={{hash center=(array 6.9 45.96) zoom=11.4 pitch=55 bearing=30 maxPitch=85}}
      @sky={{sky}}
      @mapLoaded={{this.mapLoaded}}
      as |map|
    >
      {{map.terrain dem terrain sourceId="flyover-dem"}}
      {{! you move the camera: the flight pauses }}
      {{map.on "dragstart" this.pause}}
      {{map.on "wheel" this.pause}}

      <map.source @sourceId="flyover-hillshade-dem" @options={{hillshadeSource}} as |source|>
        <source.layer @layer={{hillshade}} />
      </map.source>
      <map.source @options={{route}} as |source|>
        <source.layer @layer={{routeCasing}} />
        <source.layer @layer={{this.routeLine}} />
      </map.source>

      <map.marker @lngLat={{this.position}}>
        <div class="demo-walker"></div>
      </map.marker>

      <div class="demo-panel demo-panel--bottom demo-panel--wide">
        {{#if this.playing}}
          <button type="button" {{on "click" this.pause}}>Pause</button>
        {{else}}
          <button type="button" {{on "click" this.play}}>Fly</button>
        {{/if}}
        <input type="range" min="0" max="1" step="0.001" value={{this.progress}} aria-label="Progress" {{on "input" this.scrub}} />
        <span class="demo-stat">{{this.km}} / {{this.totalKm}} km · {{this.elevation}} m</span>
      </div>
    </MaplibreGl>
  </template>
}
