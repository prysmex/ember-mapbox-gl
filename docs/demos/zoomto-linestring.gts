import { array, fn, hash } from '@ember/helper';
import { on } from '@ember/modifier';

import { MaplibreGl } from '@prysmex-engineering/ember-mapbox-gl/maplibre';

import type { Map } from 'maplibre-gl';

const coordinates: [number, number][] = [
  [-77.0366048812866, 38.89873175227713], [-77.03364372253417, 38.89876515143842],
  [-77.03364372253417, 38.89549195896866], [-77.02982425689697, 38.89549195896866],
  [-77.02400922775269, 38.89387200688839], [-77.01519012451172, 38.891416957534204],
  [-77.01521158218382, 38.892068305429156], [-77.00813055038452, 38.892051604275686],
  [-77.00832366943358, 38.89143365883688], [-77.00818419456482, 38.89082405874451],
  [-77.00815200805664, 38.88989712255097],
];

const line = {
  type: 'geojson',
  data: { type: 'Feature', properties: {}, geometry: { type: 'LineString', coordinates } },
} as const;

const lineLayer = {
  id: 'LineString',
  type: 'line',
  layout: { 'line-join': 'round', 'line-cap': 'round' },
  paint: { 'line-color': '#BF93E4', 'line-width': 5 },
} as const;

// The bounds of the LineString: its south-west and north-east corners
function zoomToBounds(map: Map) {
  const lngs = coordinates.map(([lng]) => lng);
  const lats = coordinates.map(([, lat]) => lat);
  map.fitBounds(
    [
      [Math.min(...lngs), Math.min(...lats)],
      [Math.max(...lngs), Math.max(...lats)],
    ],
    { padding: 20 },
  );
}

<template>
  <MaplibreGl class="demo-map" @initOptions={{hash center=(array -77.0214 38.897) zoom=12}} as |map|>
    <map.source @options={{line}} as |source|>
      <source.layer @layer={{lineLayer}} />
    </map.source>
    <div class="demo-panel">
      <button type="button" {{on "click" (fn zoomToBounds map.instance)}}>Zoom to bounds</button>
    </div>
  </MaplibreGl>
</template>
