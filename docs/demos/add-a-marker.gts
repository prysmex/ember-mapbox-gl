import { array, hash } from '@ember/helper';

import { MaplibreGl } from '@prysmex-engineering/ember-mapbox-gl/maplibre';

<template>
  <MaplibreGl
    class="demo-map"
    @initOptions={{hash center=(array 12.55 55.665) zoom=8}}
    as |map|
  >
    <map.marker
      @lngLat={{array 12.554729 55.70651}}
      @initOptions={{hash anchor="bottom"}}
    >
      <svg viewBox="0 0 27 41" width="27" height="41" aria-label="Marker">
        <path
          fill="#3fb1ce"
          d="M27 13.5C27 19.07 20.25 27 14.75 34.5c-.65.88-1.85.88-2.5 0C6.75 27 0 19.07 0 13.5 0 6.04 6.04 0 13.5 0S27 6.04 27 13.5z"
        />
        <circle cx="13.5" cy="13.5" r="5.5" fill="#fff" />
      </svg>
    </map.marker>
  </MaplibreGl>
</template>
