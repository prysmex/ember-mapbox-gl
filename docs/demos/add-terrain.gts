import { array, hash } from '@ember/helper';

import { MaplibreGl } from '@prysmex-engineering/ember-mapbox-gl/maplibre';

// Elevation tiles from the AWS Terrain Tiles open dataset, in Terrarium encoding.
// With mapbox-gl, `{{map.terrain}}` without a source spec uses Mapbox's DEM instead.
const dem = {
  tiles: ['https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{z}/{x}/{y}.png'],
  encoding: 'terrarium',
  tileSize: 256,
  maxzoom: 14,
  attribution: 'Terrain: <a href="https://registry.opendata.aws/terrain-tiles/">AWS Terrain Tiles</a>',
} as const;

// The same elevation drawn as relief shading, so the slopes read in the light style. MapLibre
// recommends a separate source for hillshade and terrain.
const hillshadeSource = { type: 'raster-dem', ...dem } as const;
const hillshade = {
  id: 'hillshade',
  type: 'hillshade',
  paint: { 'hillshade-shadow-color': '#473b24', 'hillshade-exaggeration': 0.6 },
} as const;

// Exaggerate the height of the terrain
const terrain = { exaggeration: 1.5 } as const;

<template>
  <MaplibreGl
    class="demo-map"
    @initOptions={{hash center=(array 7.6586 45.9763) zoom=12.2 pitch=72 bearing=-20 maxPitch=85}}
    as |map|
  >
    {{map.terrain dem terrain sourceId="terrain-dem"}}
    <map.source @sourceId="hillshade-dem" @options={{hillshadeSource}} as |source|>
      <source.layer @layer={{hillshade}} />
    </map.source>
  </MaplibreGl>
</template>
