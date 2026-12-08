---
description: "Create and style clusters: the Mapbox GL JS example ported to ember-mapbox-gl, live."
---

# Create and style clusters

Port of Mapbox GL JS's [Create and style clusters](https://docs.mapbox.com/mapbox-gl-js/example/cluster/) example. It runs here on MapLibre GL JS with free OpenFreeMap tiles; with `<MapboxGl>` and a Mapbox style the code is the same.

<EmberDemo name="cluster" />

Click a cluster to zoom into it, a single point for its details. The data is the same USGS earthquake set the upstream example uses, served from this site.

<<< @/demos/cluster.gts
