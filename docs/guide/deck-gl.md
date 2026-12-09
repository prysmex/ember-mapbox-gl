---
description: Add deck.gl's layers to a map with MapboxOverlay as a control, interleaved with the map's layers and driven by tracked state.
---

# deck.gl

[deck.gl](https://deck.gl) adds layers that map styles can't express: GPU aggregation (hexagons, grids, heatmaps), arcs, trips, point clouds, 3D tiles, and millions of points. Its `MapboxOverlay` runs it inside a Mapbox GL JS or MapLibre map, and an overlay is a map control, so `map.control` adds it.

[deck.gl: earthquakes in 3D hexagons](../showcase/deckgl-hexagons) is the complete example.

```sh
pnpm add @deck.gl/core @deck.gl/layers @deck.gl/mapbox
# and the layer packages you use, e.g. @deck.gl/aggregation-layers, @deck.gl/geo-layers
```

## Adding the overlay

```gjs
import { MapboxOverlay } from '@deck.gl/mapbox';

export default class Quakes extends Component {
  overlay = new MapboxOverlay({ interleaved: true, layers: [] });

  <template>
    <MaplibreGl as |map|>
      {{map.control this.overlay "top-right"}}
    </MaplibreGl>
  </template>
}
```

Inside `{{#if}}`, the overlay and all its layers go away with the block, like any control. The position doesn't matter for an overlay: it has no buttons.

### Interleaved or overlaid

- **`interleaved: true`**: deck.gl draws in the map's WebGL context, as part of the map's layer stack. Each deck.gl layer takes a `beforeId` to go under a map layer (labels, usually), and deck.gl's 3D layers share the depth buffer with the map's buildings and terrain.
- **`interleaved: false`** (the default): deck.gl draws on its own canvas over the map. Use it when deck.gl's layers should always be on top, or to keep deck.gl's rendering apart from the map's.

## Layers from state

deck.gl layers are cheap descriptions: deck.gl compares new ones with the old ones by `id` and only updates what changed. So build them from tracked state in a getter, and hand them to the overlay from the template:

```gjs
export default class Quakes extends Component {
  overlay = new MapboxOverlay({ interleaved: true, layers: [] });
  @tracked radius = 60_000;
  @tracked quakes = [];

  get layers() {
    return [
      new HexagonLayer({
        id: 'hexagons',
        beforeId: this.labelLayerId,
        data: this.quakes,
        getPosition: (d) => d.position,
        radius: this.radius,
        extruded: true,
        transitions: { elevationScale: 1000 },
      }),
    ];
  }

  setLayers = (layers) => this.overlay.setProps({ layers });

  <template>
    <MaplibreGl as |map|>
      {{map.control this.overlay "top-right"}}
      {{this.setLayers this.layers}}
    </MaplibreGl>
  </template>
}
```

`{{this.setLayers this.layers}}` returns nothing and renders nothing. Ember runs it again whenever something `layers` reads changes, which makes `setProps` follow your state.

- **Keep `data` stable.** deck.gl compares `data` by reference: pass the same array until the data really changes, or it recomputes everything (aggregations included). Accessors such as `getPosition` are only called again when `data` changes, or when you list them in `updateTriggers`.
- **`transitions`** animate a prop's changes, e.g. columns growing when `elevationScale` changes.

## Picking and tooltips

`pickable: true` on a layer, then either a tooltip on the overlay:

```js
new MapboxOverlay({
  interleaved: true,
  getTooltip: ({ object }) => object && `${object.count} earthquakes`,
});
```

or `onClick` / `onHover` on the layer, to set tracked state your template shows:

```js
new ScatterplotLayer({ pickable: true, onClick: ({ object }) => (this.selected = object) });
```

## deck.gl or the map's own layers?

The map's layers (`source.layer`) style data the map has already tiled, they respond to `@mapStyle`, and they need nothing more. Reach for deck.gl when you need:

- aggregation on the GPU (`HexagonLayer`, `GridLayer`, `HeatmapLayer`, `ScreenGridLayer`);
- geometry the style spec can't draw: arcs, animated trips, 3D models, point clouds, 3D tiles;
- more points than GeoJSON sources handle comfortably, in binary attributes.

The two mix: one map can have `source.layer` layers and deck.gl layers, ordered with `beforeId`.
