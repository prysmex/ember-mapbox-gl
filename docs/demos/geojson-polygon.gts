import { array, hash } from '@ember/helper';

import { MaplibreGl } from '@prysmex-engineering/ember-mapbox-gl/maplibre';

const maine = {
  type: 'geojson',
  data: {
    type: 'Feature',
    properties: {},
    geometry: {
      type: 'Polygon',
      coordinates: [
        [
          [-67.13734, 45.13745], [-66.96466, 44.8097], [-68.03252, 44.3252], [-69.06, 43.98],
          [-70.11617, 43.68405], [-70.64573, 43.09008], [-70.75102, 43.08003], [-70.79761, 43.21973],
          [-70.98176, 43.36789], [-70.94416, 43.46633], [-71.08482, 45.30524], [-70.66002, 45.46022],
          [-70.30495, 45.91479], [-70.00014, 46.69317], [-69.23708, 47.44777], [-68.90478, 47.18479],
          [-68.2343, 47.35462], [-67.79035, 47.06624], [-67.79141, 45.70258], [-67.13734, 45.13745],
        ],
      ],
    },
  },
} as const;

// A new layer to visualize the polygon, and an outline around it
const fill = { id: 'maine', type: 'fill', paint: { 'fill-color': '#0080ff', 'fill-opacity': 0.5 } } as const;
const outline = { id: 'outline', type: 'line', paint: { 'line-color': '#000', 'line-width': 3 } } as const;

<template>
  <MaplibreGl class="demo-map" @initOptions={{hash center=(array -68.137343 45.137451) zoom=5}} as |map|>
    <map.source @options={{maine}} as |source|>
      <source.layer @layer={{fill}} />
      <source.layer @layer={{outline}} />
    </map.source>
  </MaplibreGl>
</template>
