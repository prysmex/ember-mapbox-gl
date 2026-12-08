---
description: Add sources and layers to the map, update them from arguments, and remove them with their blocks.
---

# Sources and layers

A source is a component; its layers are components in its block. They are added when they render, updated when their arguments change, and removed when they leave the template.

```gjs
<map.source @sourceId="route" @options={{this.routeSource}} as |source|>
  <source.layer @layer={{this.routeLine}} />
  <source.layer @layer={{this.routeArrows}} @before="road-label" />
</map.source>
```

## Sources

`@options` is the [source specification](https://docs.mapbox.com/style-spec/reference/sources/) (`type`, `data`, `url`, `tiles`, …). `@sourceId` is optional: without it, an id is generated. The block gets `source.id` and `source.layer`.

When `@options` changes, the source is updated in place, depending on its type:

| Type | What updates |
| --- | --- |
| `geojson` | `data`, with `setData`. This is how you animate or refresh data: see [Animate a point](../examples/animate-point-along-line). |
| `image` | `coordinates`, with `setCoordinates`. |
| `vector` | `tiles`, with `setTiles`. |

Other changes, and other types, need a new source: render it under a new `@sourceId`.

A `geojson` source with no `data` yet starts as an empty FeatureCollection, so you can render it before the data has loaded.

When a source leaves the template, it is removed from the map once no layer uses it anymore.

## Layers

`@layer` is the [layer specification](https://docs.mapbox.com/style-spec/reference/layers/) without `source`, which `source.layer` fills in. `id` is optional (one is generated) and `type` defaults to `line`.

| Argument | |
| --- | --- |
| `@layer` | The layer. `layout`, `paint`, `filter`, `minzoom` and `maxzoom` are applied again when they change. |
| `@before` | Id of an existing layer to insert this one under. Without it, the layer goes on top. Read once. |
| `@onDidInsert` | Called with the layer after it is added. |
| `@onDidUpdate` | Called with the layer after an update. |

The block gets the layer's `id`.

Default `layout` and `paint` per layer type can be set in the config service's `layers` key; the layer's own values win:

```js
'mapbox-gl': {
  layers: { circle: { paint: { 'circle-color': '#007cbf' } } },
}
```

## Layers on other sources

`map.layer` adds a layer to a source added some other way: a source of the style, or one added in `@mapLoaded`. Name it with `source` in the layer:

```gjs
<map.layer @layer={{hash id="3d-buildings" source="composite" source-layer="building" type="fill-extrusion"}} />
```

## Examples

[GeoJSON line](../examples/geojson-line) · [GeoJSON polygon](../examples/geojson-polygon) · [Clusters](../examples/cluster) · [Heatmap](../examples/heatmap-layer)
