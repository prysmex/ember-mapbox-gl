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
| `image` | `coordinates`, with `setCoordinates`; a new `url` (4.1), with `updateImage`. |
| `vector` | `tiles`, with `setTiles`; a new `url` (4.1), with `setUrl`. |
| `raster` | A new `tiles` or `url` (4.1), with `setTiles` or `setUrl`. |

The 4.1 updates compare the new value with the last one given, so a new `@options` object with the same `url` or `tiles` doesn't reload tiles. Other changes, and other types, need a new source: render it under a new `@sourceId` (`@sourceId` itself is read once).

After a new [`@mapStyle`](./camera-and-style#style), the source is added back with its current `@options`.

A `geojson` source with no `data` yet starts as an empty FeatureCollection, so you can render it before the data has loaded.

When a source leaves the template, it is removed from the map once no layer uses it anymore.

## Layers

`@layer` is the [layer specification](https://docs.mapbox.com/style-spec/reference/layers/) without `source`, which `source.layer` fills in. `id` is optional (one is generated) and `type` defaults to `line`.

| Argument | |
| --- | --- |
| `@layer` | The layer. `layout`, `paint`, `filter`, `minzoom` and `maxzoom` are applied again when they change. |
| `@before` | Id of an existing layer to insert this one under. Without it, the layer goes on top. When it changes (4.1), the layer moves there; a `@before` that isn't on the map is skipped. |
| `@onDidInsert` | Called with the layer after it is added. |
| `@onDidUpdate` | Called with the layer after an update. |

The block gets the layer's `id`.

Default `layout` and `paint` per layer type can be set in the config service's `layers` key; the layer's own values win:

```js
'mapbox-gl': {
  layers: { circle: { paint: { 'circle-color': '#007cbf' } } },
}
```

## Images {#images}

Icons (`icon-image`) and patterns (`fill-pattern`, `line-pattern`) refer to images by name. `map.image` adds one: from a URL with `@url`, or the image itself with `@image` (an `<img>`, `ImageData`, an `ImageBitmap` or `{ width, height, data }`). Its block renders once the image is on the map, so the layers that use it go inside:

```gjs
<map.image @imageId="pin" @url="/images/pin.png" @options={{hash pixelRatio=2}}>
  <map.source @options={{this.places}} as |source|>
    <source.layer @layer={{hash type="symbol" layout=(hash icon-image="pin")}} />
  </map.source>
</map.image>
```

| Argument | |
| --- | --- |
| `@imageId` | The name layers use. |
| `@url` | Loaded with `map.loadImage()`. A change loads and swaps the image. |
| `@image` | The image itself, instead of `@url`. A change swaps it. |
| `@options` | `pixelRatio`, `sdf`, `stretchX`, …: `map.addImage()` options. |
| `@onLoad` / `@onError` | When the image has been added / when `@url` fails. |

The image is removed with the component (kept on a [cached map](./caching)) and added back after a new `@mapStyle`. New in 4.1. Example: [Add an icon](../examples/add-an-icon).

## Layers on other sources

`map.layer` adds a layer to a source added some other way: a source of the style, or one added in `@mapLoaded`. Name it with `source` in the layer:

```gjs
<map.layer @layer={{hash id="3d-buildings" source="composite" source-layer="building" type="fill-extrusion"}} />
```

## Examples

[GeoJSON line](../examples/geojson-line) · [GeoJSON polygon](../examples/geojson-polygon) · [Clusters](../examples/cluster) · [Heatmap](../examples/heatmap-layer) · [Add an icon](../examples/add-an-icon)

## Going further

- [Animation and real-time data](./animation): sources and paints that change on every frame.
- [Custom layers and Three.js](./custom-layers): a layer that draws with your own WebGL.
- [deck.gl](./deck-gl): deck.gl's layers in the same stack as the map's.
