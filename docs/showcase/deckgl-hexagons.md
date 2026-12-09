---
description: "deck.gl inside the map: 6,000 earthquakes aggregated into 3D hexagons on the GPU, interleaved with MapLibre's labels and driven by Ember state."
---

# deck.gl: earthquakes in 3D hexagons

A month of earthquakes (6,107 of them), binned into hexagons by deck.gl's `HexagonLayer`. A column's height is how many earthquakes it holds, and its colour is the strongest one. deck.gl draws in the map's WebGL context, between the map's own layers, so the place names stay on top of the columns. Hover a column for its numbers, or move the sliders: the layer animates to the new values.

<EmberDemo name="deckgl-hexagons" height="560px" />

## How it works

- **deck.gl comes in as a control.** `MapboxOverlay` (from `@deck.gl/mapbox`) implements the map's control interface, so `{{map.control this.overlay "top-right"}}` adds it and removes it with its block. It works with MapLibre and with Mapbox GL JS.
- **`interleaved: true`** puts deck.gl's layers into the map's layer stack. Each deck.gl layer's `beforeId` sets its place in that stack. Here, that's under the first label layer.
- **The layers come from state.** `layers` is a getter that builds deck.gl layers from tracked fields. The template calls `{{this.setLayers this.layers}}`, which hands them to `overlay.setProps()`. Ember re-runs that call whenever something the getter reads changes. deck.gl compares the new layers with the old ones and only updates what changed, so building them again is cheap.

The full pattern, and when to use deck.gl instead of the map's own layers: [deck.gl](../guide/deck-gl).

## Source

<<< @/demos/deckgl-hexagons.gts
