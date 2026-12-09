---
description: "A cinematic flight along a 117 km route over 3D Alpine terrain: the camera, the route's colour and the walker marker all follow one tracked number."
---

# A flyover of the Haute Route

From Chamonix to Zermatt over 3D terrain, with the camera following a walker along the route. The part already walked turns orange. Drag the scrubber to jump along the route, or grab the map to look around: the flight pauses, and **Fly** picks it up again.

<EmberDemo name="terrain-flyover" height="560px" />

## How it works

- **One number drives everything.** `progress` (0 to 1) is tracked. The marker's `@lngLat` reads it. So does the route layer's paint, a `line-gradient` with a `step` at `progress` (the source has `lineMetrics: true`). Each animation frame sets `progress`, and Ember updates both.
- **The camera is placed, not eased.** Each frame puts the camera 5.5 km behind the walker, 3.2 km above the walker or the ground under the camera, whichever is higher. `map.queryTerrainElevation()` gives the ground's height, and `map.calculateCameraOptionsFromTo()` turns the camera's position and the point it looks at into a center, zoom, pitch and bearing for `jumpTo`. The heading eases toward the route's direction 1.5 km ahead, so the camera starts turning before the walker does.
- **Your input wins.** `{{map.on "dragstart" this.pause}}` and `{{map.on "wheel" this.pause}}` hand the camera back to you.

The waypoints are the villages and passes of the walker's Haute Route, smoothed into a curve: the line follows the route's general course, not the trail itself. More camera techniques: [Camera choreography](../guide/camera-choreography).

## Source

<<< @/demos/terrain-flyover.gts

::: details lib/geo.ts: the spherical-geometry helpers
<<< @/demos/lib/geo.ts
:::
