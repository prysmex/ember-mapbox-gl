import { array, hash } from '@ember/helper';

import { MaplibreGl } from '@prysmex-engineering/ember-mapbox-gl/maplibre';

/** A pin drawn on a canvas: `map.image` takes the pixels through `@image`. */
function drawPin(size: number): ImageData {
  const canvas = document.createElement('canvas');
  canvas.width = canvas.height = size;
  const context = canvas.getContext('2d')!;
  const r = size / 2;
  context.fillStyle = '#e55e5e';
  context.beginPath();
  context.arc(r, r, r - 2, 0, Math.PI * 2);
  context.fill();
  context.fillStyle = '#fff';
  context.beginPath();
  context.arc(r, r, r / 2.5, 0, Math.PI * 2);
  context.fill();
  return context.getImageData(0, 0, size, size);
}

const pin = drawPin(48);

const places = {
  type: 'geojson',
  data: {
    type: 'FeatureCollection',
    features: [
      ['Zócalo', -99.1332, 19.4326],
      ['Bellas Artes', -99.1413, 19.4352],
      ['Chapultepec', -99.1815, 19.4204],
      ['Coyoacán', -99.1626, 19.3497],
    ].map(([name, lng, lat]) => ({
      type: 'Feature',
      properties: { name },
      geometry: { type: 'Point', coordinates: [lng, lat] },
    })),
  },
} as const;

// `icon-image` refers to the image by the name given to `map.image`.
const icons = {
  type: 'symbol',
  layout: {
    'icon-image': 'pin',
    'icon-allow-overlap': true,
    'text-field': ['get', 'name'],
    'text-font': ['Noto Sans Regular'],
    'text-offset': [0, 1.4],
    'text-anchor': 'top',
    'text-size': 13,
  },
  paint: { 'text-halo-color': '#fff', 'text-halo-width': 1.5 },
} as const;

<template>
  <MaplibreGl
    class="demo-map"
    @initOptions={{hash center=(array -99.155 19.4) zoom=11}}
    as |map|
  >
    {{! The block renders once the image is on the map: the layer that uses it goes inside. }}
    <map.image @imageId="pin" @image={{pin}} @options={{hash pixelRatio=2}}>
      <map.source @options={{places}} as |source|>
        <source.layer @layer={{icons}} />
      </map.source>
    </map.image>
  </MaplibreGl>
</template>
