import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { fn } from '@ember/helper';
import { on } from '@ember/modifier';

import { MaplibreGl } from '@prysmex-engineering/ember-mapbox-gl/maplibre';

import type { MapLibreEvent } from 'maplibre-gl';

const STYLES = {
  Liberty: 'https://tiles.openfreemap.org/styles/liberty',
  Positron: 'https://tiles.openfreemap.org/styles/positron',
  Dark: 'https://tiles.openfreemap.org/styles/dark',
};

const PLACES: Record<string, { center: [number, number]; zoom: number }> = {
  'Mexico City': { center: [-99.1332, 19.4326], zoom: 11 },
  Madrid: { center: [-3.7038, 40.4168], zoom: 11 },
  Tokyo: { center: [139.6917, 35.6895], zoom: 10 },
};

const city = {
  type: 'geojson',
  data: {
    type: 'FeatureCollection',
    features: Object.values(PLACES).map(({ center }) => ({
      type: 'Feature',
      properties: {},
      geometry: { type: 'Point', coordinates: center },
    })),
  },
} as const;

const cityLayer = {
  type: 'circle',
  paint: {
    'circle-radius': 10,
    'circle-color': '#e55e5e',
    'circle-stroke-width': 2,
    'circle-stroke-color': '#fff',
  },
} as const;

export default class CameraAndStyle extends Component {
  @tracked center: [number, number] = PLACES['Mexico City']!.center;
  @tracked zoom = 11;
  @tracked style = STYLES.Liberty;

  goTo = (name: string) => {
    this.center = PLACES[name]!.center;
    this.zoom = PLACES[name]!.zoom;
  };

  setStyle = (event: Event) => {
    this.style = (event.target as HTMLSelectElement).value;
  };

  // The user moved the map: keep the state in step (this doesn't move it again).
  moved = (event: MapLibreEvent) => {
    const center = event.target.getCenter();
    this.center = [center.lng, center.lat];
    this.zoom = event.target.getZoom();
  };

  <template>
    <MaplibreGl
      class="demo-map"
      @mapStyle={{this.style}}
      @center={{this.center}}
      @zoom={{this.zoom}}
      @cameraTransition="fly"
      as |map|
    >
      {{map.on "moveend" this.moved}}
      <map.source @options={{city}} as |source|>
        <source.layer @layer={{cityLayer}} />
      </map.source>

      <div class="demo-panel">
        {{#each-in PLACES as |name|}}
          <button type="button" {{on "click" (fn this.goTo name)}}>{{name}}</button>
        {{/each-in}}
        <label>
          Style
          <select {{on "change" this.setStyle}}>
            {{#each-in STYLES as |name url|}}
              <option value={{url}} selected={{if (eq url this.style) true}}>{{name}}</option>
            {{/each-in}}
          </select>
        </label>
      </div>
    </MaplibreGl>
  </template>
}

function eq(a: unknown, b: unknown) {
  return a === b;
}
