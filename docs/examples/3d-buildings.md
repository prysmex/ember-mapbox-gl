---
description: "Display buildings in 3D: the Mapbox GL JS example ported to ember-mapbox-gl, live."
---

# Display buildings in 3D

Port of Mapbox GL JS's [Display buildings in 3D](https://docs.mapbox.com/mapbox-gl-js/example/3d-buildings/) example. It runs here on MapLibre GL JS with free OpenFreeMap tiles; with `<MapboxGl>` and a Mapbox style the code is the same.

<EmberDemo name="3d-buildings" />

Upstream extrudes the buildings of Mapbox Streets; here they come from OpenFreeMap's OpenMapTiles `building` layer, which has the same `render_height` and `render_min_height` properties. The layer waits for `@mapLoaded` to find the first label layer, so it can go under the labels with `@before`.

<<< @/demos/3d-buildings.gts
