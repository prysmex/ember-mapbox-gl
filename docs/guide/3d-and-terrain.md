---
description: Extruded 3D buildings, and 3D terrain from a raster-dem source.
---

# 3D and terrain

## 3D buildings

A `fill-extrusion` layer extrudes polygons to a height read from their properties. Tilt the map with `pitch` to see it:

```gjs
<MapboxGl @initOptions={{hash pitch=45 bearing=-17.6 zoom=15.5 center=(array -74.0066 40.7135)}} as |map|>
  <map.layer @layer={{this.buildings}} @before={{this.labelLayerId}} />
</MapboxGl>
```

With Mapbox styles the buildings are in the `composite` source's `building` layer (`height`, `min_height`); with OpenMapTiles-based styles in `openmaptiles`' `building` layer (`render_height`, `render_min_height`). Mapbox Standard draws 3D buildings itself. See [Display buildings in 3D](../examples/3d-buildings).

## Terrain

`map.terrain` adds a `raster-dem` source and makes it the map's terrain; both go away with the helper.

```gjs
{{! mapbox-gl: Mapbox's DEM }}
{{map.terrain}}

{{! any library: your own DEM, and terrain options }}
{{map.terrain this.demSource (hash exaggeration=1.5) sourceId="dem"}}
```

Positional arguments: the source specification (optional) and the [terrain options](https://docs.mapbox.com/style-spec/reference/terrain/) (optional). `sourceId=` names the source.

Without a source specification, the source is `mapbox://mapbox.mapbox-terrain-dem-v1` with 512 px tiles, which only Mapbox GL JS can load. With MapLibre, pass a source with `url` or `tiles`; see [Add 3D terrain to a map](../examples/add-terrain), which uses the free AWS Terrain Tiles.

::: info Changed in 4.1
Before 4.1 the default `url` and `tileSize` overrode the ones you passed. Now yours win, and passing `tiles` drops the default `url`. Calls without a source specification are unchanged.
:::

## Going further

- [Custom layers and Three.js](./custom-layers): your own 3D models in the map, sharing its depth buffer with buildings and terrain ([drone fleet](../showcase/threejs-drones)).
- [Camera choreography](./camera-choreography): flying a camera over terrain ([terrain flyover](../showcase/terrain-flyover)) and story maps ([volcanoes](../showcase/story-map)).
- [Globe and atmosphere](./globe-and-atmosphere): the sky and horizon over a tilted map.
