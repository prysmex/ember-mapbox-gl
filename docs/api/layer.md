---
description: API reference for source.layer and map.layer.
---

# `source.layer` / `map.layer`

Adds a layer; removes it when it goes away (hides it on a cached map). Guide: [Sources and layers](../guide/sources-and-layers).

## Arguments

| Argument | Type | |
| --- | --- | --- |
| `@layer` | `LayerSpecification` | The layer. `id` is optional, `type` defaults to `line`, `source` is filled in by `source.layer`. `layout`, `paint`, `filter`, `minzoom` and `maxzoom` are applied again when they change. |
| `@before` | `string` | Insert under this layer. When it changes (4.1), the layer moves: under the new one, or on top when left out. One that isn't on the map is skipped. |
| `@onDidInsert` | `(layer) => void` | After the layer is added. |
| `@onDidUpdate` | `(layer) => void` | After every update. |

`layout` and `paint` are merged over the config service's `layers[type]`.

## Block

| | |
| --- | --- |
| `id` | The layer id. |
