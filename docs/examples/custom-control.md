---
description: "Add a custom control: the Mapbox GL JS example ported to ember-mapbox-gl, live."
---

# Add a custom control

Port of Mapbox GL JS's [Display map navigation controls · IControl](https://docs.mapbox.com/mapbox-gl-js/example/navigation/) example. It runs here on MapLibre GL JS with free OpenFreeMap tiles; with `<MapboxGl>` and a Mapbox style the code is the same.

<EmberDemo name="custom-control" />

`map.control` takes any object with `onAdd(map)` and `onRemove()`: here the library's `NavigationControl` and a small control of our own, which goes away with its block.

<<< @/demos/custom-control.gts
