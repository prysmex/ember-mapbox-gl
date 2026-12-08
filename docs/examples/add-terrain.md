---
description: "Add 3D terrain to a map: the Mapbox GL JS example ported to ember-mapbox-gl, live."
---

# Add 3D terrain to a map

Port of Mapbox GL JS's [Add 3D terrain to a map](https://docs.mapbox.com/mapbox-gl-js/example/add-terrain/) example. It runs here on MapLibre GL JS with free OpenFreeMap tiles; with `<MapboxGl>` and a Mapbox style the code is the same.

<EmberDemo name="add-terrain" />

`map.terrain` adds a `raster-dem` source and sets it as the terrain. MapLibre has no Mapbox DEM, so the source spec points at the free AWS Terrain Tiles; with mapbox-gl and no source spec it uses `mapbox://mapbox.mapbox-terrain-dem-v1`. A `hillshade` layer on a second source of the same tiles shades the slopes, as the satellite imagery does upstream. Drag with the right mouse button (or Ctrl) to tilt.

<<< @/demos/add-terrain.gts
