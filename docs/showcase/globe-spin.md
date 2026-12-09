---
description: "A spinning globe with an atmosphere: @projection and @sky as arguments, earthquakes as glowing circles, and a spin that pauses while you drag."
---

# A spinning globe

MapLibre 5's globe projection, with a sky and an atmosphere that fades out as you zoom in. A month of earthquakes glows on the surface. The globe turns on its own and stops while you hold it. Switch to Mercator and back: the projection is just an argument.

<EmberDemo name="globe-spin" height="560px" />

## How it works

- **`@projection` and `@sky` follow state.** `@projection={{this.projectionSpec}}` switches between `{ type: 'globe' }` and `{ type: 'mercator' }`. `@sky` sets the atmosphere once, and it's set again if the style changes.
- **The spin is a chain of eases.** Each `easeTo` turns the globe for one second with linear easing, and its `moveend` starts the next one. `{{map.on}}` listeners for `mousedown` and `mouseup` pause and resume the chain.
- **Glow is two circle layers.** A large, blurred, translucent circle under a small solid one, both coloured by magnitude with the same expression.

More on projections and the sky (and `@fog` on Mapbox GL JS): [Globe and atmosphere](../guide/globe-and-atmosphere).

## Source

<<< @/demos/globe-spin.gts
