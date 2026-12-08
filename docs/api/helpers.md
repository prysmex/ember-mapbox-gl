---
description: API reference for map.on, map.control and map.terrain.
---

# Helpers

The map yields these with the map already bound. They do their work while rendered and undo it when they go away.

## `map.on` {#on}

```gjs
{{map.on event action layerId=…}}
```

| | | |
| --- | --- | --- |
| `event` | positional | Event name. |
| `action` | positional | Handler; always the latest one passed. |
| `layerId` | named | Only events on this layer's features. |

Guide: [Events](../guide/events).

## `map.control` {#control}

```gjs
{{map.control control position idName=…}}
```

| | | |
| --- | --- | --- |
| `control` | positional | An `IControl`. A different one replaces the previous one. |
| `position` | positional | `top-left`, `top-right`, `bottom-left`, `bottom-right`. |
| `idName` | named | Required on a cached map: the control is hidden and reused instead of removed. |

Guide: [Controls](../guide/controls).

## `map.terrain` {#terrain}

```gjs
{{map.terrain sourceSpec terrainSpec sourceId=…}}
```

| | | |
| --- | --- | --- |
| `sourceSpec` | positional, optional | A `raster-dem` source. Default: Mapbox's DEM, 512 px tiles. Your `url`, `tiles` and `tileSize` win. |
| `terrainSpec` | positional, optional | Terrain options (`exaggeration`, …). |
| `sourceId` | named | The source's id. |

Guide: [3D and terrain](../guide/3d-and-terrain).

## Standalone use

The helpers are also exported (`mapboxGlOn`, `mapboxGlControl`, `mapboxGlTerrain`) for use with a map you hold yourself: pass `eventSource=` to `mapboxGlOn` and `map=` to the others.
