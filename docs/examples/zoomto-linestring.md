---
description: "Fit to the bounds of a LineString: the Mapbox GL JS example ported to ember-mapbox-gl, live."
---

# Fit to the bounds of a LineString

Port of Mapbox GL JS's [Fit to the bounds of a LineString](https://docs.mapbox.com/mapbox-gl-js/example/zoomto-linestring/) example. It runs here on MapLibre GL JS with free OpenFreeMap tiles; with `<MapboxGl>` and a Mapbox style the code is the same.

<EmberDemo name="zoomto-linestring" />

The bounds are the LineString's minimum and maximum coordinates; `fitBounds` takes them as two corners, so no `LngLatBounds` import is needed.

<<< @/demos/zoomto-linestring.gts
