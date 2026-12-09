---
description: Mapbox GL JS's official examples, ported one by one to ember-mapbox-gl, each live with its full source.
---

# Examples

Each example ports one of [Mapbox GL JS's official examples](https://docs.mapbox.com/mapbox-gl-js/example/), with the same name and behaviour, as one `.gts` file. Every page shows the live map, then its source.

The demos run on **MapLibre GL JS** with [OpenFreeMap](https://openfreemap.org)'s free tiles, so the docs need no Mapbox token and cost nothing to serve. The components and their arguments are the same with `<MapboxGl>`: swap the import, use a Mapbox style, and set your token (see [Mapbox or MapLibre](../guide/mapbox-or-maplibre)).

<div class="examples-grid">
  <a class="examples-card" href="./add-a-marker"><strong>Add a marker</strong><span>A pin at a point.</span></a>
  <a class="examples-card" href="./popup-on-click"><strong>Display a popup on click</strong><span>Click a place for its description.</span></a>
  <a class="examples-card" href="./geojson-line"><strong>Add a GeoJSON line</strong><span>A route as a line layer.</span></a>
  <a class="examples-card" href="./geojson-polygon"><strong>Add a GeoJSON polygon</strong><span>A fill and its outline.</span></a>
  <a class="examples-card" href="./cluster"><strong>Create and style clusters</strong><span>6,000 earthquakes, clustered.</span></a>
  <a class="examples-card" href="./heatmap-layer"><strong>Create a heatmap layer</strong><span>The same earthquakes as a heatmap.</span></a>
  <a class="examples-card" href="./3d-buildings"><strong>Display buildings in 3D</strong><span>Extruded buildings in Manhattan.</span></a>
  <a class="examples-card" href="./flyto"><strong>Fly to a location</strong><span>Animate the camera.</span></a>
  <a class="examples-card" href="./zoomto-linestring"><strong>Fit to the bounds of a LineString</strong><span>Frame a line.</span></a>
  <a class="examples-card" href="./hover-styles"><strong>Create a hover effect</strong><span>Feature state on hover.</span></a>
  <a class="examples-card" href="./custom-control"><strong>Add a custom control</strong><span>Navigation and your own control.</span></a>
  <a class="examples-card" href="./add-terrain"><strong>Add 3D terrain to a map</strong><span>The Alps, in relief.</span></a>
  <a class="examples-card" href="./animate-point-along-line"><strong>Animate a point</strong><span>Tracked state drives the source.</span></a>
  <a class="examples-card" href="./camera-and-style"><strong>Camera and style from state</strong><span>@center, @zoom and @mapStyle.</span></a>
  <a class="examples-card" href="./add-an-icon"><strong>Add an icon</strong><span>map.image in a symbol layer.</span></a>
</div>

The last two are not upstream ports: they show the arguments added in 4.1.

For bigger maps (Three.js, deck.gl, a globe, flyovers, story maps, live data, drawing tools), see the [Showcase](../showcase/).

## Parity with the upstream examples

| Upstream example | Ember example | Status | Differences |
| --- | --- | --- | --- |
| [Add a default marker](https://docs.mapbox.com/mapbox-gl-js/example/add-a-marker/) | [Add a marker](./add-a-marker) | Ported | `map.marker` always uses its block as the element: the default pin is an SVG in the block. |
| [Display a popup on click](https://docs.mapbox.com/mapbox-gl-js/example/popup-on-click/) | [Display a popup on click](./popup-on-click) | Ported | Circles instead of Maki icons (sprite-independent). Popup content is a template. |
| [Add a GeoJSON line](https://docs.mapbox.com/mapbox-gl-js/example/geojson-line/) | [Add a GeoJSON line](./geojson-line) | Ported | None. |
| [Add a GeoJSON polygon](https://docs.mapbox.com/mapbox-gl-js/example/geojson-polygon/) | [Add a GeoJSON polygon](./geojson-polygon) | Ported | None. |
| [Create and style clusters](https://docs.mapbox.com/mapbox-gl-js/example/cluster/) | [Create and style clusters](./cluster) | Ported | `getClusterExpansionZoom` returns a promise in MapLibre 5 (a callback in mapbox-gl). |
| [Create a heatmap layer](https://docs.mapbox.com/mapbox-gl-js/example/heatmap-layer/) | [Create a heatmap layer](./heatmap-layer) | Ported | None. |
| [Display buildings in 3D](https://docs.mapbox.com/mapbox-gl-js/example/3d-buildings/) | [Display buildings in 3D](./3d-buildings) | Ported, free data | Buildings from OpenMapTiles instead of Mapbox Streets. |
| [Fly to a location](https://docs.mapbox.com/mapbox-gl-js/example/flyto/) | [Fly to a location](./flyto) | Ported | None. |
| [Fit to the bounds of a LineString](https://docs.mapbox.com/mapbox-gl-js/example/zoomto-linestring/) | [Fit to the bounds of a LineString](./zoomto-linestring) | Ported | Bounds from min/max instead of `LngLatBounds`. |
| [Create a hover effect](https://docs.mapbox.com/mapbox-gl-js/example/hover-styles/) | [Create a hover effect](./hover-styles) | Ported | None. |
| [Display map navigation controls](https://docs.mapbox.com/mapbox-gl-js/example/navigation/) | [Add a custom control](./custom-control) | Ported, extended | Adds a custom `IControl` that comes and goes with its block. |
| [Add 3D terrain to a map](https://docs.mapbox.com/mapbox-gl-js/example/add-terrain/) | [Add 3D terrain to a map](./add-terrain) | Ported, free data | AWS Terrain Tiles instead of Mapbox's DEM; no satellite imagery or sky. |
| [Animate a point](https://docs.mapbox.com/mapbox-gl-js/example/animate-point-along-line/) | [Animate a point](./animate-point-along-line) | Ported | Tracked state instead of calling `setData` by hand. |

13 of 13 ported; 2 use free data in place of Mapbox-hosted data. None needs a Mapbox token.
