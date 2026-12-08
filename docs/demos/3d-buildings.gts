import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { array, hash } from '@ember/helper';

import { MaplibreGl } from '@prysmex-engineering/ember-mapbox-gl/maplibre';

import type { Map } from 'maplibre-gl';

// OpenMapTiles' building layer: extrude each building to its height, fading in from zoom 15.
const buildings = {
  id: 'add-3d-buildings',
  source: 'openmaptiles',
  'source-layer': 'building',
  type: 'fill-extrusion',
  minzoom: 15,
  paint: {
    'fill-extrusion-color': ['interpolate', ['linear'], ['get', 'render_height'], 0, '#a6b8f5', 60, '#5b7fe8', 200, '#e04e39'],
    // Use an 'interpolate' expression to add a smooth transition effect to the buildings as the
    // user zooms in.
    'fill-extrusion-height': ['interpolate', ['linear'], ['zoom'], 15, 0, 15.05, ['get', 'render_height']],
    'fill-extrusion-base': ['interpolate', ['linear'], ['zoom'], 15, 0, 15.05, ['get', 'render_min_height']],
    'fill-extrusion-opacity': 0.75,
  },
} as const;

export default class ThreeDBuildings extends Component {
  // Insert the layer beneath any symbol layer, so labels stay on top.
  @tracked labelLayerId?: string;

  mapLoaded = (map: Map) => {
    // Some styles draw their own flat-coloured 3D buildings; hide them for ours.
    if (map.getLayer('building-3d')) map.setLayoutProperty('building-3d', 'visibility', 'none');
    this.labelLayerId = map.getStyle().layers.find((layer) => layer.type === 'symbol' && layer.layout?.['text-field'])?.id;
  };

  <template>
    <MaplibreGl
      class="demo-map"
      @initOptions={{hash
        style="https://tiles.openfreemap.org/styles/positron"
        center=(array -74.0066 40.7135)
        zoom=15.5
        pitch=45
        bearing=-17.6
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
