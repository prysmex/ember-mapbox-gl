---
description: "A drawing and measuring tool without a plugin: vertices as tracked state, handles as layers, and drag listeners that exist only while you drag."
---

# Draw and measure

Measure an area or a distance by drawing on the map. Drag a vertex to move it, click a midpoint to add a vertex there, right-click a vertex to remove it. Area and perimeter are computed on the sphere, the way Turf does. The shape starts at the four corners of Central Park.

<EmberDemo name="draw-measure" height="560px" />

## How it works

- **The vertices are the state.** Everything else is a getter over them: the shape (a polygon or a line), the vertex and midpoint handles, the measurements and the hint. Each source re-renders from its getter.
- **Handles are layers.** Vertices and midpoints are circle layers. `queryRenderedFeatures` tells a click on empty map (add a vertex) from a click on a handle (close the shape or insert a vertex).
- **Drag listeners come and go.** `mousedown` on the vertex layer calls `preventDefault()`, which stops the map from panning, and sets `dragging`. The `mousemove` and `mouseup` listeners are inside `{{#if}}`, so they exist only while you drag.

The pattern, and when to use a drawing library instead: [Drawing and editing](../guide/drawing).

## Source

<<< @/demos/draw-measure.gts

::: details lib/geo.ts: the spherical-geometry helpers
<<< @/demos/lib/geo.ts
:::
