---
description: "Add a marker: the Mapbox GL JS example ported to ember-mapbox-gl, live."
---

# Add a marker

Port of Mapbox GL JS's [Add a default marker to a web map](https://docs.mapbox.com/mapbox-gl-js/example/add-a-marker/) example. It runs here on MapLibre GL JS with free OpenFreeMap tiles; with `<MapboxGl>` and a Mapbox style the code is the same.

<EmberDemo name="add-a-marker" />

`map.marker` always renders its block as the marker element, so the default pin is drawn here as an SVG, anchored at its tip with `anchor: 'bottom'`.

<<< @/demos/add-a-marker.gts
