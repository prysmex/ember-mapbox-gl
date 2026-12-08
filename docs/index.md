---
layout: home
title: ember-mapbox-gl
titleTemplate: Maps for Ember, on Mapbox GL JS or MapLibre

hero:
  name: ember-mapbox-gl
  text: Maps for Ember
  tagline: "Sources, layers, markers, popups, controls and events, declared in your templates. On Mapbox GL JS or MapLibre GL JS, loaded lazily."
  image:
    src: /hero.webp
    alt: Manhattan at dusk, buildings extruded in 3D and coloured by height, rendered by ember-mapbox-gl on MapLibre GL JS
  actions:
    - theme: brand
      text: Get started
      link: /guide/getting-started
    - theme: alt
      text: Examples
      link: /examples/
    - theme: alt
      text: API reference
      link: /api/map

features:
  - title: Templates, not imperative setup
    details: A source is a component; its layers are components inside it. Change an argument and the map updates; remove a block and its sources, layers, markers and listeners go with it.
  - title: Mapbox GL JS or MapLibre
    details: "<code>&lt;MapboxGl&gt;</code> for Mapbox GL JS, <code>&lt;MaplibreGl&gt;</code> for MapLibre GL JS: the same arguments and the same yielded components. Pick one per map."
  - title: Out of your main bundle
    details: The map library is loaded with a dynamic import when the first map renders, so the ~800 KB of WebGL code never weighs on pages without a map.
---

<div class="vp-doc" style="margin-top: 48px">

## Live

This is a real Ember component on MapLibre GL JS, rendered into the page: drag to pan, right-drag to rotate and tilt.

<EmberDemo name="showcase" height="460px" />

```gjs
import { MaplibreGl } from '@prysmex-engineering/ember-mapbox-gl/maplibre';

<template>
  <MaplibreGl @initOptions={{hash center=(array -73.99 40.75) zoom=14.6 pitch=62}} as |map|>
    <map.layer @layer={{buildings}} />
  </MaplibreGl>
</template>
```

## Examples

Mapbox GL JS's official examples, ported one by one. [See all 13](./examples/).

<div class="examples-grid">
  <a class="examples-card" href="./examples/cluster"><strong>Clusters</strong><span>6,000 earthquakes, clustered and clickable.</span></a>
  <a class="examples-card" href="./examples/heatmap-layer"><strong>Heatmap</strong><span>The same data, as a heatmap.</span></a>
  <a class="examples-card" href="./examples/hover-styles"><strong>Hover with feature state</strong><span>Highlight what's under the mouse.</span></a>
  <a class="examples-card" href="./examples/add-terrain"><strong>3D terrain</strong><span>Elevation from open data.</span></a>
</div>

</div>
