---
description: "Animate a point: the Mapbox GL JS example ported to ember-mapbox-gl, live."
---

# Animate a point

Port of Mapbox GL JS's [Animate a point](https://docs.mapbox.com/mapbox-gl-js/example/animate-point-along-line/) example. It runs here on MapLibre GL JS with free OpenFreeMap tiles; with `<MapboxGl>` and a Mapbox style the code is the same.

<EmberDemo name="animate-point-along-line" />

The point is a tracked property updated every animation frame. The source gets new `data` and calls `setData`: the component never touches the map.

<<< @/demos/animate-point-along-line.gts
