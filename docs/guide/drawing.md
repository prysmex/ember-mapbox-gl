---
description: Let users draw, edit and measure shapes on the map, with tracked state and layers, or with a drawing library as a control.
---

# Drawing and editing

## With state and layers

A drawing tool is a small state machine: the vertices, whether the shape is closed, and which vertex is being dragged. Everything on the map is derived from that state. [Draw and measure](../showcase/draw-measure) does it in about 150 lines:

- **The shape and its handles are getters.** The polygon (or line), the vertex handles and the midpoint handles are GeoJSON getters over `vertices`, each shown by a source and its layers. Change `vertices` and all three redraw.
- **Measurements are getters too.** Area and length on the sphere take a few lines of math (`area` and `length` in the showcase's `lib/geo.ts`), or one call to [Turf](https://turfjs.org).
- **Clicks are told apart with `queryRenderedFeatures`.** A click on the map asks whether a handle is under the pointer: a midpoint inserts a vertex, the first vertex closes the polygon, and empty map adds a vertex.

### Dragging

`mousedown` on the vertex layer starts a drag. `preventDefault()` on that event stops the map from panning for this gesture:

```js
startDrag = (event) => {
  event.preventDefault();
  this.dragging = event.features[0].properties.index;
};
```

The listeners that move the vertex only exist while dragging:

```gjs
{{map.on "mousedown" this.startDrag layerId="draw-vertices"}}

{{#if this.isDragging}}
  {{map.on "mousemove" this.drag}}
  {{map.on "mouseup" this.drop}}
{{/if}}
```

`map.on` adds its listener when it renders and removes it when it goes away, so a listener inside `{{#if}}` lives exactly as long as the condition is true. No flag checks in the handlers, and nothing to remove in `mouseup`.

Two details:

- A `click` event follows the `mouseup` that ends a drag. Ignore that one click, or each drag adds a vertex.
- Turn off `doubleClickZoom` in `@initOptions` if double-clicks are part of your tool.

## With a library

For snapping, many shape types, undo or touch editing, use a drawing library. Libraries that work as map controls go in with `map.control`, and come and go with their block:

```gjs
{{#if this.editing}}
  {{map.control this.draw "top-left"}}
  {{map.on "draw.update" this.saved}}
{{/if}}
```

- [Mapbox GL Draw](https://github.com/mapbox/mapbox-gl-draw) is an `IControl`, and its events (`draw.create`, `draw.update`, `draw.delete`) fire on the map, so `map.on` listens to them. With MapLibre, it needs its CSS class names adapted.
- [Terra Draw](https://github.com/JamesLMilner/terra-draw) supports MapLibre and Mapbox GL JS through adapters, and has more modes (circles, freehand, rectangles, selection). It isn't a control: create it in `@mapLoaded` with the map, and stop it when your component is destroyed.

Keep the drawn features in your state either way (from the library's events), and the rest of your app reads them like any other data.
