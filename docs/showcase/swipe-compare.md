---
description: "Two synchronised maps and a swipe divider: one tracked camera that both maps read and the map under your pointer writes, with no feedback loop."
---

# Swipe between two maps

Two maps of Lower Manhattan, one on top of the other: Liberty on the left, a night style on the right. Drag the divider to compare them, and pan, zoom or tilt either side: the other one follows.

<EmberDemo name="swipe-compare" height="560px" />

## How it works

- **One camera, two maps.** `center`, `zoom`, `bearing` and `pitch` are tracked fields, and both maps read them through their camera arguments.
- **The map you touch writes it back.** Each map's `move` listener copies its camera into those fields. The map that just moved already shows that camera, so it doesn't move again; the other map jumps to it. A pointer listener on each map sets which one is "active", so only the map you're moving writes the camera.
- **The divider is a clip.** The top map has `clip-path: inset(0 0 0 X%)`. A clipped area doesn't receive pointer events, so you always move the map you can see.

## Source

<<< @/demos/swipe-compare.gts
