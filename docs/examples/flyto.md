---
description: "Fly to a location: the Mapbox GL JS example ported to ember-mapbox-gl, live."
---

# Fly to a location

Port of Mapbox GL JS's [Fly to a location](https://docs.mapbox.com/mapbox-gl-js/example/flyto/) example. It runs here on MapLibre GL JS with free OpenFreeMap tiles; with `<MapboxGl>` and a Mapbox style the code is the same.

<EmberDemo name="flyto" />

`map.instance` is the map: pass it to an action to call `flyTo`, `easeTo` or any other map method.

<<< @/demos/flyto.gts
