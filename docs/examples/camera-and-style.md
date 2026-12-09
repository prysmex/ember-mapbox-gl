---
description: "Drive the camera and the style from tracked state with @center, @zoom and @mapStyle, live."
---

# Camera and style from state

`@center` and `@zoom` follow tracked state and fly the map when it changes; `@mapStyle` swaps the style, and the city layer comes back on the new one. Moving the map by hand copies the camera back into the state on `moveend`. New in 4.1; see [Camera, style and settings](../guide/camera-and-style).

<EmberDemo name="camera-and-style" />

<<< @/demos/camera-and-style.gts
