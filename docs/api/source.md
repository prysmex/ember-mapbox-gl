---
description: API reference for map.source.
---

# `map.source`

Adds a source; removes it when the block goes away and no layer uses it. Guide: [Sources and layers](../guide/sources-and-layers).

## Arguments

| Argument | Type | |
| --- | --- | --- |
| `@options` | `SourceSpecification` | The source. `data` (geojson), `coordinates` (image) and `tiles` (vector) are updated when they change; so are, when their value changes, `url` (image, vector, raster) and `tiles` (raster), new in 4.1. Added back after a new `@mapStyle`. |
| `@sourceId` | `string` | Optional; generated when missing. Read once. |

## Block

| | |
| --- | --- |
| `id` | The source id. |
| `layer` | [`source.layer`](./layer), with the source filled in. |
