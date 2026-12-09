---
description: Use ember-mapbox-gl with Mapbox GL JS or MapLibre GL JS, and what differs between them.
---

# Mapbox or MapLibre

[MapLibre GL JS](https://maplibre.org/) is the open-source fork of Mapbox GL JS 1.x. The two still share the API this addon uses (`Map`, `Marker`, `Popup`, sources, layers, events, controls), so the addon works with either.

| | `<MapboxGl>` | `<MaplibreGl>` |
| --- | --- | --- |
| Import | `@prysmex-engineering/ember-mapbox-gl` (or `/components/mapbox-gl`) | `@prysmex-engineering/ember-mapbox-gl/maplibre` |
| Loads | `mapbox-gl` and `mapbox-gl/dist/mapbox-gl.css` | `maplibre-gl` and `maplibre-gl/dist/maplibre-gl.css` |
| Token | Required (`accessToken` of the config service) | None; the config's `accessToken` is ignored |
| Styles | `mapbox://styles/…`, Mapbox Standard, any style URL | Any style URL or object; no `mapbox://` URLs |
| `map.terrain` with no source spec | Mapbox's DEM (`mapbox://mapbox.mapbox-terrain-dem-v1`) | Pass a `raster-dem` source (`url` or `tiles`) |
| DOM classes | `.mapboxgl-map`, `.mapboxgl-marker`, `.mapboxgl-popup` … | `.maplibregl-map`, `.maplibregl-marker`, `.maplibregl-popup` … |
| Cost | Billed per map load past Mapbox's free tier | Free; you pick the tile provider |

Everything else, every argument and every yielded component and helper, is the same. Both are tested by the same suite: each component test runs once per library.

## Using MapLibre

```gjs
import { MaplibreGl } from '@prysmex-engineering/ember-mapbox-gl/maplibre';

<template>
  <MaplibreGl @initOptions={{hash style="https://tiles.openfreemap.org/styles/liberty"}} as |map|>
    …
  </MaplibreGl>
</template>
```

Free styles and tiles: [OpenFreeMap](https://openfreemap.org) (used by these docs), [MapTiler](https://www.maptiler.com/), [Stadia Maps](https://stadiamaps.com/), [Protomaps](https://protomaps.com/), or your own.

The `/maplibre` entry never imports `mapbox-gl`, so an app that only uses MapLibre doesn't need `mapbox-gl` installed, with two exceptions:

- **Apps built with ember-cli** (classic or Embroider compat) receive the addon's components in their app tree, `<MapboxGl>` included, which imports `mapbox-gl`. Install `mapbox-gl` too (it is only loaded if a `<MapboxGl>` renders), or move to Vite and the strict resolver.
- **TypeScript**: the component and argument types come from `mapbox-gl`'s type definitions, so type-checking needs `mapbox-gl` installed. `map.instance` is typed as a Mapbox `Map`; MapLibre's has the same shape for what the addon uses.

## Loading a different build

Both components take `@mapLib`, a function that loads the library. Use it for a custom build, such as Mapbox's CSP build:

```gjs
const loadMapboxCsp = () => import('mapbox-gl/dist/mapbox-gl-csp');

<template>
  <MapboxGl @mapLib={{loadMapboxCsp}} as |map|>…</MapboxGl>
</template>
```

The function returns the module (or a promise of it); its default export is used when it has one. It runs once, when the map is created.

## Code that needs the library itself

`map.instance` is the map. For classes such as `NavigationControl` or `LngLatBounds`, import them from the library you use. The import is cheap when a map has already loaded it.

## Types

`<MaplibreGl>` is typed with MapLibre's map (new in 4.1): `@mapLoaded`, `@mapReloaded` and `map.instance` get a `maplibregl.Map`. For your own signatures, `/maplibre` exports `MaplibreGlYield`, `MaplibreGlArgs` and `MaplibreGlSignature`; `components/mapbox-gl` exports the mapbox-gl ones (`MapboxGlYield`, …), unchanged.

```ts
import type { MaplibreGlYield } from '@prysmex-engineering/ember-mapbox-gl/maplibre';

interface Signature {
  Args: { map: MaplibreGlYield }; // map.instance is a maplibregl.Map
}
```

Source and layer arguments keep mapbox-gl's style-spec types: the two specs match for what they share.
