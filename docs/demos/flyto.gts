import { array, fn, hash } from '@ember/helper';
import { on } from '@ember/modifier';

import { MaplibreGl } from '@prysmex-engineering/ember-mapbox-gl/maplibre';

import type { Map } from 'maplibre-gl';

// `map.instance` is the map itself: call any of its methods from an action.
function fly(map: Map) {
  map.flyTo({
    // These options control the ending camera position: centered at the target, at zoom 9
    center: [(Math.random() - 0.5) * 360, (Math.random() - 0.5) * 100],
    zoom: 9,
    essential: true, // this animation is considered essential with respect to prefers-reduced-motion
  });
}

<template>
  <MaplibreGl class="demo-map" @initOptions={{hash center=(array -74.5 40) zoom=9}} as |map|>
    <div class="demo-panel">
      <button type="button" {{on "click" (fn fly map.instance)}}>Fly</button>
    </div>
  </MaplibreGl>
</template>
