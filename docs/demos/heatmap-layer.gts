import { array, hash } from '@ember/helper';

import { MaplibreGl } from '@prysmex-engineering/ember-mapbox-gl/maplibre';

import { dataUrl } from './lib/data.ts';

const earthquakes = { type: 'geojson', data: dataUrl('earthquakes.geojson') } as const;

const heatmap = {
  id: 'earthquakes-heat',
  type: 'heatmap',
  maxzoom: 9,
  paint: {
    // Increase the heatmap weight based on frequency and property magnitude
    'heatmap-weight': ['interpolate', ['linear'], ['get', 'mag'], 0, 0, 6, 1],
    // Increase the heatmap color weight by zoom level; heatmap-intensity is a multiplier on top
    'heatmap-intensity': ['interpolate', ['linear'], ['zoom'], 0, 1, 9, 3],
    // Color ramp for heatmap: domain is 0 (low) to 1 (high)
    'heatmap-color': [
      'interpolate', ['linear'], ['heatmap-density'],
      0, 'rgba(33,102,172,0)',
      0.2, 'rgb(103,169,207)',
      0.4, 'rgb(209,229,240)',
      0.6, 'rgb(253,219,199)',
      0.8, 'rgb(239,138,98)',
      1, 'rgb(178,24,43)',
    ],
    // Adjust the heatmap radius by zoom level
    'heatmap-radius': ['interpolate', ['linear'], ['zoom'], 0, 2, 9, 20],
    // Transition from heatmap to circle layer by zoom level
    'heatmap-opacity': ['interpolate', ['linear'], ['zoom'], 7, 1, 9, 0],
  },
} as const;

const points = {
  id: 'earthquakes-point',
  type: 'circle',
  minzoom: 7,
  paint: {
    // Size circle radius by earthquake magnitude and zoom level
    'circle-radius': ['interpolate', ['linear'], ['zoom'], 7, ['interpolate', ['linear'], ['get', 'mag'], 1, 1, 6, 4], 16, ['interpolate', ['linear'], ['get', 'mag'], 1, 5, 6, 50]],
    // Color circle by earthquake magnitude
    'circle-color': [
      'interpolate', ['linear'], ['get', 'mag'],
      1, 'rgba(33,102,172,0)',
      2, 'rgb(103,169,207)',
      3, 'rgb(209,229,240)',
      4, 'rgb(253,219,199)',
      5, 'rgb(239,138,98)',
      6, 'rgb(178,24,43)',
    ],
    'circle-stroke-color': 'white',
    'circle-stroke-width': 1,
    // Transition from heatmap to circle layer by zoom level
    'circle-opacity': ['interpolate', ['linear'], ['zoom'], 7, 0, 8, 1],
  },
} as const;

<template>
  <MaplibreGl
    class="demo-map"
    @initOptions={{hash style="https://tiles.openfreemap.org/styles/dark" center=(array -120 50) zoom=2}}
    as |map|
  >
    <map.source @options={{earthquakes}} as |source|>
      {{! The heatmap goes under the labels: before the first label layer of the style }}
      <source.layer @layer={{heatmap}} @before="water_name" />
      <source.layer @layer={{points}} @before="water_name" />
    </map.source>
  </MaplibreGl>
</template>
