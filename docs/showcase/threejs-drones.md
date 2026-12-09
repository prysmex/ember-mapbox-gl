---
description: "A Three.js scene as a map layer: a fleet of 3D drones over Manhattan's extruded buildings, picked with a raycast and driven by Ember state."
---

# Three.js: a drone fleet over Manhattan

Up to eighty Three.js drones fly over Manhattan's 3D buildings. They're drawn by a Three.js scene that runs inside the map as a custom layer, in the map's own WebGL context. It shares the map's depth buffer, so buildings hide the drones flying behind them. Click a drone to select it: a raycast through the map's camera finds which one you clicked.

<EmberDemo name="threejs-drones" height="560px" />

## How it works

- **The scene is a layer.** `droneLayer()` returns a plain object with `type: 'custom'`, `onAdd` and `render`, and `<map.layer @layer={{this.drones}} />` adds it like any other layer. When the `{{#if}}` block around it goes away, the layer and its Three.js renderer go too.
- **Three.js draws with the map's camera.** Each frame, `render` multiplies the map's camera matrix by a model matrix that anchors the scene's meters at one point on the map (`MercatorCoordinate`). Three.js then renders into the map's canvas with `autoClear` off.
- **The layer reads Ember state; it isn't re-created.** The layer holds a reference to the component and reads `count`, `speed` and `selected` on every frame. Moving a slider changes the scene without adding the layer again.
- **Picking is a raycast.** The inverse of the camera matrix turns the clicked pixel into a ray in the scene's own meters, and Three.js's `Raycaster` finds the drone it hits.

The whole pattern, step by step: [Custom layers and Three.js](../guide/custom-layers).

## Source

<<< @/demos/threejs-drones.gts
