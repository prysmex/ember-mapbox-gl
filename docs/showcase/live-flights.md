---
description: "70 simulated flights on great circles at 60 frames a second, on a globe: tracked state to GeoJSON, an animated airport icon, and a camera that follows the plane you click."
---

# Live flights on a globe

Seventy simulated flights between 24 airports, on great-circle routes, in a time-lapse that runs 1,500 times faster than real time. Each plane leaves a trail behind it. When a plane lands, it takes off again for somewhere new. Click a plane to follow it; drag the map to stop.

<EmberDemo name="live-flights" height="560px" />

## How it works

- **Every frame is a state change.** `tick` replaces the tracked `flights` array. The `planes` and `trails` getters turn it into GeoJSON, and each source sees new `data` and calls `setData`. The routes change only when a plane lands, so they're kept in their own tracked field and the map isn't sent the same 70 arcs every frame.
- **The planes are a picture you draw.** `planeImage()` draws an airliner on a canvas and returns its pixels. `<map.image @image={{this.plane}}>` adds it to the map, and the symbol layer turns each plane to its heading with `icon-rotate`.
- **The airports pulse.** `pulsingDot()` is an animated image: an object with `render()`, which the map calls before each frame. `map.image` accepts it like any other image.
- **Following is just `@center`.** While a plane is selected, `@center` reads its position, so the camera moves with it. A `dragstart` listener clears the selection, and the camera is yours again.
- **Great circles cross the antimeridian.** `greatCircle()` keeps longitudes continuous (past ±180), so an arc across the Pacific isn't drawn the long way round the world.

More patterns for animation and data that changes every frame: [Animation and real-time data](../guide/animation).

## Source

<<< @/demos/live-flights.gts

::: details lib/geo.ts: the spherical-geometry helpers
<<< @/demos/lib/geo.ts
:::
