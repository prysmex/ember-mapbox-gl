---
description: API reference for map.popup and marker.popup.
---

# `map.popup` / `marker.popup`

A popup whose content is the block. Guide: [Markers and popups](../guide/markers-and-popups).

## Arguments

| Argument | Type | |
| --- | --- | --- |
| `@lngLat` | `LngLatLike` | Position. Changing it moves the popup and reopens it if closed. Not used by `marker.popup`. |
| `@initOptions` | `PopupOptions` | Over the config service's `popup`. Read once. |
| `@onClose` | `() => void` | Called when the popup closes. |

## Block

| | |
| --- | --- |
| `on` | [`on`](./helpers#on) for the popup's events. |
