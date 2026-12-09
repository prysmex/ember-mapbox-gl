---
description: "Ambitious maps built with ember-mapbox-gl: Three.js and deck.gl inside the map, a spinning globe, a terrain flyover, a story map, live flights, synced maps and a drawing tool."
---

# Showcase

Bigger demos than the [examples](../examples/): each one pushes a technique as far as a page allows, in a single Ember component you can read top to bottom. All of them run on MapLibre GL JS with free data (OpenFreeMap tiles, AWS Terrain Tiles), so none needs a token.

<div class="examples-grid">
  <a class="examples-card" href="./threejs-drones"><img src="/showcase/threejs-drones.webp" alt="Three.js drones flying over Manhattan's 3D buildings" loading="lazy"><strong>Three.js drone fleet</strong><span>A Three.js scene as a map layer, sharing the depth buffer with 3D buildings. Click a drone to pick it with a raycast.</span></a>
  <a class="examples-card" href="./deckgl-hexagons"><img src="/showcase/deckgl-hexagons.webp" alt="Earthquakes aggregated into 3D hexagon columns over Alaska" loading="lazy"><strong>deck.gl hexagons</strong><span>6,000 earthquakes aggregated into 3D hexagons on the GPU, interleaved with the map's labels.</span></a>
  <a class="examples-card" href="./globe-spin"><img src="/showcase/globe-spin.webp" alt="A dark globe with glowing earthquakes and an atmosphere" loading="lazy"><strong>Spinning globe</strong><span>Globe projection and atmosphere as arguments. The spin pauses while you drag.</span></a>
  <a class="examples-card" href="./terrain-flyover"><img src="/showcase/terrain-flyover.webp" alt="A camera following a route through Alpine valleys in 3D" loading="lazy"><strong>Terrain flyover</strong><span>A cinematic camera along 117 km of the Haute Route, over 3D terrain.</span></a>
  <a class="examples-card" href="./story-map"><img src="/showcase/story-map.webp" alt="Popocatépetl volcano in 3D with a story chapter card" loading="lazy"><strong>Story map</strong><span>Scroll through six volcanoes in 3D. The camera is a function of the active chapter.</span></a>
  <a class="examples-card" href="./live-flights"><img src="/showcase/live-flights.webp" alt="Planes on great-circle routes over a dark globe" loading="lazy"><strong>Live flights</strong><span>70 flights at 60 frames a second, on a globe. Click a plane to follow it.</span></a>
  <a class="examples-card" href="./swipe-compare"><img src="/showcase/swipe-compare.webp" alt="Two styles of Lower Manhattan split by a divider" loading="lazy"><strong>Swipe compare</strong><span>Two maps sharing one tracked camera, with a draggable divider.</span></a>
  <a class="examples-card" href="./draw-measure"><img src="/showcase/draw-measure.webp" alt="A polygon drawn over Central Park with its area" loading="lazy"><strong>Draw and measure</strong><span>A drawing tool with no plugin: drag vertices, insert midpoints, measure on the sphere.</span></a>
</div>

## What each one shows

| Showcase | Techniques | Guide |
| --- | --- | --- |
| [Three.js drone fleet](./threejs-drones) | Custom layer, Three.js, shared depth buffer, raycast picking, Ember state read per frame | [Custom layers and Three.js](../guide/custom-layers) |
| [deck.gl hexagons](./deckgl-hexagons) | `MapboxOverlay` through `map.control`, interleaved rendering, layers from a getter, tooltips | [deck.gl](../guide/deck-gl) |
| [Spinning globe](./globe-spin) | `@projection`, `@sky`, an imperative animation paused by `map.on` | [Globe and atmosphere](../guide/globe-and-atmosphere) |
| [Terrain flyover](./terrain-flyover) | `map.terrain`, a hillshade, `line-gradient` from state, `calculateCameraOptionsFromTo`, a moving marker | [Camera choreography](../guide/camera-choreography) |
| [Story map](./story-map) | Camera arguments with `@cameraTransition="fly"`, a globe with terrain, paint from state | [Camera choreography](../guide/camera-choreography) |
| [Live flights](./live-flights) | GeoJSON from tracked state each frame, canvas images, an animated image, a follow cam | [Animation and real-time data](../guide/animation) |
| [Swipe compare](./swipe-compare) | Two maps bound to one camera, no feedback loop | [Camera choreography](../guide/camera-choreography#synchronised-maps) |
| [Draw and measure](./draw-measure) | `queryRenderedFeatures`, `preventDefault` on drag, listeners inside `{{#if}}`, spherical measurements | [Drawing and editing](../guide/drawing) |

The components are the same with `<MapboxGl>`; [Mapbox or MapLibre](../guide/mapbox-or-maplibre) lists what to change. Where a showcase calls a library-specific API (the camera matrix in a custom layer, `calculateCameraOptionsFromTo`, `@sky`), its guide gives the Mapbox GL JS equivalent.
