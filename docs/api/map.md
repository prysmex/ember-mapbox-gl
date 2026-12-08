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
| `on`, `control`, `terrain` | [Helpers](./helpers) |

`else`, with the `Error` when the map can't load.
