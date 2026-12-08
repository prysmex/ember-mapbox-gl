import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { array, hash } from '@ember/helper';

import { MaplibreGl } from '@prysmex-engineering/ember-mapbox-gl/maplibre';

import type { Map } from 'maplibre-gl';

// Manhattan at dusk: buildings extruded to their height, coloured from blue to Ember orange.
const buildings = {
  id: 'showcase-buildings',
  source: 'openmaptiles',
  'source-layer': 'building',
  type: 'fill-extrusion',
  minzoom: 14,
  paint: {
    'fill-extrusion-color': ['interpolate', ['linear'], ['get', 'render_height'], 0, '#1d2b5c', 40, '#3a6ee8', 120, '#9b7bf0', 250, '#e04e39'],
    'fill-extrusion-height': ['get', 'render_height'],
    'fill-extrusion-base': ['get', 'render_min_height'],
    'fill-extrusion-opacity': 0.92,
  },
} as const;

export default class Showcase extends Component {
  @tracked labelLayerId?: string;

  mapLoaded = (map: Map) => {
    if (map.getLayer('building-3d')) map.setLayoutProperty('building-3d', 'visibility', 'none');
    this.labelLayerId = map.getStyle().layers.find((layer) => layer.type === 'symbol' && layer.layout?.['text-field'])?.id;
  };

  <template>
    <MaplibreGl
      class="demo-map"
      @initOptions={{hash
        style="https://tiles.openfreemap.org/styles/dark"
        center=(array -73.9925 40.7465)
        zoom=14.6
        pitch=62
        bearing=28
      }}
      @mapLoaded={{this.mapLoaded}}
      as |map|
    >
      {{#if this.labelLayerId}}
        <map.layer @layer={{buildings}} @before={{this.labelLayerId}} />
      {{/if}}
    </MaplibreGl>
  </template>
}
