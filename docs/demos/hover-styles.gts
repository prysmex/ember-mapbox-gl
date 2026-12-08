import Component from '@glimmer/component';
import { array, hash } from '@ember/helper';

import { MaplibreGl } from '@prysmex-engineering/ember-mapbox-gl/maplibre';

import { dataUrl } from './lib/data.ts';

import type { MapLayerMouseEvent } from 'maplibre-gl';

// `generateId` gives every feature an id, which feature state needs
const states = { type: 'geojson', data: dataUrl('us_states.geojson'), generateId: true } as const;

// The feature-state dependent fill-opacity expression renders the hover effect when a feature's
// hover state is set to true.
const fills = {
  id: 'state-fills',
  type: 'fill',
  paint: {
    'fill-color': '#627BC1',
    'fill-opacity': ['case', ['boolean', ['feature-state', 'hover'], false], 1, 0.5],
  },
} as const;

const borders = { id: 'state-borders', type: 'line', paint: { 'line-color': '#627BC1', 'line-width': 2 } } as const;

export default class HoverStyles extends Component {
  hoveredStateId: string | number | undefined;

  // When the user moves their mouse over the state-fill layer, update the feature state for the
  // feature under the mouse.
  hover = (event: MapLayerMouseEvent) => {
    const feature = event.features?.[0];
    if (!feature) return;
    this.unhover(event);
    this.hoveredStateId = feature.id;
    event.target.setFeatureState({ source: 'states', id: feature.id! }, { hover: true });
  };

  // When the mouse leaves the state-fill layer, update the feature state of the previously
  // hovered feature.
  unhover = (event: MapLayerMouseEvent) => {
    if (this.hoveredStateId !== undefined) {
      event.target.setFeatureState({ source: 'states', id: this.hoveredStateId }, { hover: false });
    }
    this.hoveredStateId = undefined;
  };

  <template>
    <MaplibreGl class="demo-map" @initOptions={{hash center=(array -100.486052 37.830348) zoom=2}} as |map|>
      <map.source @sourceId="states" @options={{states}} as |source|>
        <source.layer @layer={{fills}} />
        <source.layer @layer={{borders}} />
      </map.source>

      {{map.on "mousemove" this.hover layerId="state-fills"}}
      {{map.on "mouseleave" this.unhover layerId="state-fills"}}
    </MaplibreGl>
  </template>
}
