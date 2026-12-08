---
description: API reference for map.marker.
---

# `map.marker`

A marker whose element is the block. Guide: [Markers and popups](../guide/markers-and-popups).

## Arguments

| Argument | Type | |
| --- | --- | --- |
| `@lngLat` | `LngLatLike` | Position. Required; followed when it changes. |
| `@initOptions` | `MarkerOptions` | Over the config service's `marker`. Read once. |
| `@classes` | `string` | One class name, added to the marker element. |

## Block

| | |
| --- | --- |
| `popup` | [`map.popup`](./popup) attached to the marker. |
