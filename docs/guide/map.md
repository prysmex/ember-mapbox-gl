---
description: The map component, its arguments, what it yields, errors, and sizing.
---

# The map

`<MapboxGl>` and `<MaplibreGl>` create the map and yield everything that adds to it. They take the same arguments; see [Mapbox or MapLibre](./mapbox-or-maplibre) for which to use.

```gjs
<MapboxGl
  class="my-map"
  @initOptions={{hash center=(array -74.5 40) zoom=9}}
  @mapLoaded={{this.mapLoaded}}
  as |map|
>
  <map.source …/>
  {{map.on "click" this.clicked}}
</MapboxGl>
```

## Options

`@initOptions` are the [map options](https://docs.mapbox.com/mapbox-gl-js/api/map/#map-parameters) (`center`, `zoom`, `style`, `pitch`, `bounds`, …). They are merged over the `map` defaults of the config service and **read once**, when the map is created: changing them later does nothing. To have the camera, the style or the zoom limits follow your state, use the [camera, style and settings arguments](./camera-and-style) (`@center`, `@zoom`, `@mapStyle`, …), or call the map's methods on `map.instance` (see [Fly to a location](../examples/flyto)).

```js
// config/environment.js: defaults for every map
'mapbox-gl': {
  accessToken: 'pk.…',
  map: { style: 'mapbox://styles/mapbox/streets-v12', zoom: 3 },
}
```

## Loaded

The block renders once the map has fired `load`. `@mapLoaded` is called with the map at the same moment, once: it is the place to read the map or call methods on it before anything else renders. (The `load` event itself has already fired by then, so `map.on "load"` never runs.)

## What it yields

| | |
| --- | --- |
| `map.instance` | The map (`mapboxgl.Map` or `maplibregl.Map`). |
| `map.source` | [A source](./sources-and-layers), with its layers inside. |
| `map.layer` | A layer on a source added elsewhere (one of the style's, for example). |
| `map.marker` | [A marker](./markers-and-popups). |
| `map.popup` | [A popup](./markers-and-popups). |
| `map.on` | [An event listener](./events). |
| `map.control` | [A control](./controls). |
| `map.terrain` | [3D terrain](./3d-and-terrain). |
| `map.image` | [An image](./sources-and-layers#images), for icons and patterns. |
| `map.cache` | Whether the map is cached (`@cacheKey` given). |

## From elsewhere {#elsewhere}

Inside the block, `map.instance` is the map. To reach it from outside (another component, a service), give the map an `@id`: while it is rendered and loaded, the `mapbox-gl-maps` service returns it.

```gjs
<MapboxGl @id="main" as |map|>…</MapboxGl>
```

```js
import { service } from '@ember/service';

export default class Toolbar extends Component {
  @service mapboxGlMaps;

  zoomIn = () => this.mapboxGlMaps.get('main')?.zoomIn();
}
```

`get(id)` is autotracked: a getter that reads it updates when the map loads or goes away. Apps on the strict resolver [register the service](./getting-started#register-the-services).

## Errors {#errors}

If the map can't load (the style 404s, the token is missing or wrong, WebGL is not available), the `else` block gets the error. Without an `else` block, the error is logged with `{{log}}`.

```gjs
<MapboxGl>
  <:default as |map|>
    …
  </:default>
  <:else as |error|>
    <p>The map couldn't load: {{error.message}}</p>
  </:else>
</MapboxGl>
```

## Size

The component renders a `div.map-wrapper` with your attributes, and the map library adds its own container inside it (`.mapboxgl-map` or `.maplibregl-map`). A map takes the size of its container, so give both a height:

```css
.my-map,
.my-map > .mapboxgl-map {
  height: 400px;
}
```

The map library resizes the map when its container changes size (`trackResize`, on by default).

## Teardown

When the component is destroyed, the map is removed (on the next tick, so other code holding the map, like Mapbox Draw, can clean up first) and everything inside the block is removed with it. With `@cacheKey`, the map is kept instead: see [Caching maps](./caching).
