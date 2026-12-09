---
description: API reference for MapboxGl and MaplibreGl, the map components.
---

# `<MapboxGl>` / `<MaplibreGl>`

```js
import { MapboxGl } from '@prysmex-engineering/ember-mapbox-gl';
import { MaplibreGl } from '@prysmex-engineering/ember-mapbox-gl/maplibre';
```

Both take the same arguments and yield the same things. `<MapboxGl>` loads `mapbox-gl` and its CSS; `<MaplibreGl>` loads `maplibre-gl` and its CSS. Guide: [The map](../guide/map).

## Arguments

| Argument | Type | |
| --- | --- | --- |
| `@initOptions` | `MapOptions` | Map options, over the config service's `map`. Read once. |
| `@mapLoaded` | `(map) => void` | Called once, when the map has loaded and before the block renders. |
| `@cacheKey` | `string` | Keep the map in the `map-cache` service under this key. See [Caching](../guide/caching). |
| `@cacheMetadata` | `object` | Stored with a cached map. |
| `@mapReloaded` | `(map, metadata) => void` | Called when a cached map is reused, with the previous `@cacheMetadata`. |
| `@mapLib` | `() => Promise<module>` | Loads the map library instead of the default one. New in 4.1. |
| `@id` | `string` | Registers the map on the [`mapbox-gl-maps`](./services#mapbox-gl-maps) service. New in 4.1. |

### Following your state (new in 4.1)

Read when the map is created (over `@initOptions`) and applied again when they change. Guide: [Camera, style and settings](../guide/camera-and-style).

| Argument | Type | |
| --- | --- | --- |
| `@center` | `LngLatLike` | Camera. |
| `@zoom`, `@bearing`, `@pitch` | `number` | Camera. |
| `@cameraTransition` | `'jump' \| 'ease' \| 'fly'` | How a camera change moves the map. Default `'jump'`. |
| `@mapStyle` | `string \| StyleSpecification` | The style. A change swaps it; sources, layers, images and terrain come back. |
| `@minZoom`, `@maxZoom` | `number` | Zoom limits. |
| `@maxBounds` | `LngLatBoundsLike` | |
| `@projection` | the library's | `'globe'` (mapbox-gl), `{ type: 'globe' }` (maplibre-gl 5). |
| `@light` | `LightSpecification` | |
| `@fog` | `FogSpecification` | mapbox-gl only. |
| `@sky` | `SkySpecification` | maplibre-gl only. |
| `@cursor` | `string` | CSS cursor of the canvas. |

Attributes go on the wrapper `div.map-wrapper`.

## Blocks

`default`, once the map has loaded, with `map`:

| | |
| --- | --- |
| `instance` | The map. |
| `cache` | `true` when `@cacheKey` is set. |
| `source` | [`map.source`](./source) |
| `layer` | [`source.layer`](./layer), for a source added elsewhere. |
| `marker` | [`map.marker`](./marker) |
| `popup` | [`map.popup`](./popup) |
| `image` | [`map.image`](./image). New in 4.1. |
| `on`, `control`, `terrain` | [Helpers](./helpers) |

`else`, with the `Error` when the map can't load.

## Types

`MapboxGlArgs`, `MapboxGlSignature` and `MapboxGlYield` (from `components/mapbox-gl`) are mapbox-gl's, as before. They take the map class as a parameter (new in 4.1): `/maplibre` exports `MaplibreGlArgs`, `MaplibreGlSignature` and `MaplibreGlYield`, where `@mapLoaded`, `@mapReloaded` and `map.instance` have `maplibregl.Map`.
