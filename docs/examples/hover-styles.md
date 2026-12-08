---
description: "Create a hover effect: the Mapbox GL JS example ported to ember-mapbox-gl, live."
---

# Create a hover effect

Port of Mapbox GL JS's [Create a hover effect](https://docs.mapbox.com/mapbox-gl-js/example/hover-styles/) example. It runs here on MapLibre GL JS with free OpenFreeMap tiles; with `<MapboxGl>` and a Mapbox style the code is the same.

<EmberDemo name="hover-styles" />

Hover the states. `generateId: true` gives every feature an id; `mousemove` on the layer sets `hover` in its feature state, and the `fill-opacity` expression reads it.

<<< @/demos/hover-styles.gts
