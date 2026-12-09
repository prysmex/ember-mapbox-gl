import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { array, fn, hash } from '@ember/helper';
import { on } from '@ember/modifier';

import { MaplibreGl } from '@prysmex-engineering/ember-mapbox-gl/maplibre';

import { dataUrl } from './lib/data.ts';

import type { Map, MapLibreEvent } from 'maplibre-gl';

const SECONDS_PER_REVOLUTION = 90;
// Above this zoom the globe stops spinning; between the two it slows down.
const MAX_SPIN_ZOOM = 5;
const SLOW_SPIN_ZOOM = 3;

const PROJECTIONS = {
  globe: { type: 'globe' },
  mercator: { type: 'mercator' },
} as const;

/** MapLibre's sky: the atmosphere glows around the globe and fades out as you zoom in. */
const sky = {
  'sky-color': '#0b1a3d',
  'horizon-color': '#3a6ee8',
  'fog-color': '#0b1a3d',
  'sky-horizon-blend': 0.6,
  'horizon-fog-blend': 0.7,
  'fog-ground-blend': 0.6,
  'atmosphere-blend': ['interpolate', ['linear'], ['zoom'], 0, 1, 5, 1, 7, 0],
};

const quakes = { type: 'geojson', data: dataUrl('earthquakes.geojson') } as const;

const magnitudeColor = ['interpolate', ['linear'], ['get', 'mag'], 1, '#5b7fe8', 3, '#ffd479', 5, '#ff7a45', 6.5, '#ff2d55'];

const glow = {
  id: 'quake-glow',
  type: 'circle',
  paint: {
    'circle-color': magnitudeColor,
    'circle-radius': ['interpolate', ['exponential', 2], ['get', 'mag'], 1, 3, 7, 40],
    'circle-blur': 1,
    'circle-opacity': 0.45,
  },
} as const;

const core = {
  id: 'quake-core',
  type: 'circle',
  paint: {
    'circle-color': magnitudeColor,
    'circle-radius': ['interpolate', ['linear'], ['get', 'mag'], 1, 0.8, 7, 5],
    'circle-opacity': 0.95,
  },
} as const;

/**
 * `@projection` and `@sky` are plain arguments: switch them and the map follows. The spin is
 * imperative (one `easeTo` per second, chained on `moveend`), and the `map.on` listeners pause
 * it while you drag, and resume it when you let go.
 */
export default class GlobeSpin extends Component {
  @tracked projection: keyof typeof PROJECTIONS = 'globe';
  @tracked spinning = true;
  interacting = false;
  map?: Map;

  mapLoaded = (map: Map) => {
    this.map = map;
    // Start once the first frame is fully drawn.
    map.once('idle', this.spin);
  };

  spin = () => {
    const map = this.map;
    if (!map || !this.spinning || this.interacting) return;
    const zoom = map.getZoom();
    if (zoom >= MAX_SPIN_ZOOM) return;

    let degreesPerSecond = 360 / SECONDS_PER_REVOLUTION;
    if (zoom > SLOW_SPIN_ZOOM) degreesPerSecond *= (MAX_SPIN_ZOOM - zoom) / (MAX_SPIN_ZOOM - SLOW_SPIN_ZOOM);
    const center = map.getCenter();
    center.lng -= degreesPerSecond;
    // Linear easing, so one second of spin flows into the next.
    map.easeTo({ center, duration: 1000, easing: (n) => n });
  };

  grab = () => (this.interacting = true);
  release = (event: MapLibreEvent) => {
    this.interacting = false;
    // A click without a drag ends no camera move: kick the spin off again.
    if (!event.target.isMoving()) this.spin();
  };

  toggleSpin = () => {
    this.spinning = !this.spinning;
    if (this.spinning) this.spin();
    else this.map?.stop();
  };

  setProjection = (projection: keyof typeof PROJECTIONS) => (this.projection = projection);

  get projectionSpec() {
    return PROJECTIONS[this.projection];
  }

  <template>
    <MaplibreGl
      class="demo-map demo-map--space"
      @initOptions={{hash style="https://tiles.openfreemap.org/styles/dark" center=(array -110 25) zoom=1.6}}
      @projection={{this.projectionSpec}}
      @sky={{sky}}
      @mapLoaded={{this.mapLoaded}}
      as |map|
    >
      {{map.on "moveend" this.spin}}
      {{map.on "mousedown" this.grab}}
      {{map.on "touchstart" this.grab}}
      {{map.on "mouseup" this.release}}
      {{map.on "touchend" this.release}}

      <map.source @options={{quakes}} as |source|>
        <source.layer @layer={{glow}} />
        <source.layer @layer={{core}} />
      </map.source>

      <div class="demo-panel">
        <button type="button" class="demo-toggle {{if (eq this.projection 'globe') 'active'}}" {{on "click" (fn this.setProjection "globe")}}>Globe</button>
        <button type="button" class="demo-toggle {{if (eq this.projection 'mercator') 'active'}}" {{on "click" (fn this.setProjection "mercator")}}>Mercator</button>
        <label><input type="checkbox" checked={{this.spinning}} {{on "change" this.toggleSpin}} /> Spin</label>
      </div>
      <div class="demo-panel demo-panel--bottom">
        A month of earthquakes, coloured by magnitude. Drag to stop the spin; let go to resume.
      </div>
    </MaplibreGl>
  </template>
}

function eq(a: unknown, b: unknown) {
  return a === b;
}
