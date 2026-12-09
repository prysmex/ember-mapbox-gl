---
description: API reference for map.image.
---

# `map.image`

Adds an image to the map's style, for `icon-image`, `fill-pattern` and `line-pattern`. New in 4.1. Guide: [Images](../guide/sources-and-layers#images).

## Arguments

| Argument | Type | |
| --- | --- | --- |
| `@imageId` | `string` | The name layers refer to. Read once. |
| `@url` | `string` | Loaded with `map.loadImage()`. A change loads and swaps the image. |
| `@image` | `HTMLImageElement \| ImageBitmap \| ImageData \| { width, height, data }` | The image itself, instead of `@url`. A change swaps it. |
| `@options` | `{ pixelRatio?, sdf?, stretchX?, stretchY?, content? }` | `map.addImage()` options, read when the image is added. |
| `@onLoad` | `() => void` | Each time the image has been added. |
| `@onError` | `(error) => void` | When `@url` fails to load. |

## Block

Rendered once the image is on the map: put the layers that use it inside.

The image is removed with the component, except on a map with `@cacheKey`, and added back after a new `@mapStyle`. Image loads are tracked by Ember's test waiters, so `await settled()` waits for them.
