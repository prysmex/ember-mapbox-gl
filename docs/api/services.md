---
description: API reference for the mapbox-gl-config and map-cache services.
---

# Services

## `mapbox-gl-config`

Defaults for every map. It reads the `mapbox-gl` key of `config/environment.js` when there is one; `configure()` sets or overrides values at runtime.

```js
this.owner.lookup('service:mapbox-gl-config').configure({
  accessToken: 'pk.…',
  map: { style: 'mapbox://styles/mapbox/streets-v12' },
});
```

| Key | |
| --- | --- |
| `accessToken` | Mapbox token. Ignored by MapLibre. |
| `map` | Default map options. |
| `marker` | Default marker options. |
| `popup` | Default popup options. |
| `layers` | Default `layout` and `paint` per layer type. |

## `map-cache`

Holds the maps rendered with `@cacheKey`. See [Caching](../guide/caching).

| Method | |
| --- | --- |
| `hasMap(key)` | Whether a map is cached under `key`. |
| `getMap(key)` | `{ mapLoader, metadata, layers }`; the map is `mapLoader.map`. |
| `deleteMap(key)` | Forget the map (it is not removed). |

## `mapbox-gl-maps` {#mapbox-gl-maps}

The maps rendered with `@id`, while they are rendered and loaded. New in 4.1. See [The map](../guide/map#elsewhere).

| Method | |
| --- | --- |
| `get(id)` | The map, or `undefined`. Autotracked. |
