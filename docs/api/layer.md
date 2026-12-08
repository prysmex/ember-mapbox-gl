---
description: API reference for source.layer and map.layer.
---

# `source.layer` / `map.layer`

Adds a layer; removes it when it goes away (hides it on a cached map). Guide: [Sources and layers](../guide/sources-and-layers).

## Arguments

| Argument | Type | |
| --- | --- | --- |
| `@layer` | `LayerSpecification` | The layer. `id` is optional, `type` defaults to `line`, `source` is filled in by `source.layer`. `layout`, `paint`, `filter`, `minzoom` and `maxzoom` are applied again when they change. |
| `@before` | `string` | Insert under this layer. Read once. |
| `@onDidInsert` | `(layer) => void` | After the layer is added. |
| `@onDidUpdate` | `(layer) => void` | After every update. |

`layout` and `paint` are merged over the config service's `layers[type]`.

## Block

| | |
| --- | --- |
| `id` | The layer id. |
