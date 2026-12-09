# ember-mapbox-gl

[![Latest NPM release][npm-badge]][npm-badge-url]
[![GitHub Actions Build Status][github-actions-badge]][github-actions-badge-url]
[![Ember Observer Score][ember-observer-badge]][ember-observer-url]

[npm-badge]: https://img.shields.io/npm/v/@prysmex-engineering/ember-mapbox-gl.svg
[npm-badge-url]: https://www.npmjs.com/package/@prysmex-engineering/ember-mapbox-gl
[github-actions-badge]: https://github.com/prysmex/ember-mapbox-gl/workflows/CI/badge.svg
[github-actions-badge-url]: https://github.com/prysmex/ember-mapbox-gl/actions/workflows/ci.yml?query=branch%3Amaster
[ember-observer-badge]: http://emberobserver.com/badges/@prysmex-engineering/ember-mapbox-gl.svg
[ember-observer-url]: http://emberobserver.com/addons/@prysmex-engineering/ember-mapbox-gl

Ember components for [Mapbox GL JS](https://docs.mapbox.com/mapbox-gl-js/) and [MapLibre GL JS](https://maplibre.org/maplibre-gl-js/docs/): sources, layers, images, markers, popups, controls and events declared in your templates, and a camera and style that follow your state.

**Docs, guides and live examples: https://ember-mapbox-gl.vercel.app/**

The [showcase](https://ember-mapbox-gl.vercel.app/showcase/) pushes further: Three.js and deck.gl inside the map, a spinning globe, a terrain flyover, a story map, live data and a drawing tool, each one a single component.

## Installation

With Mapbox GL JS:

```sh
pnpm add @prysmex-engineering/ember-mapbox-gl mapbox-gl
```

With MapLibre GL JS (no token needed):

```sh
pnpm add @prysmex-engineering/ember-mapbox-gl maplibre-gl
```

Both libraries are optional peer dependencies: install the one you use. Each component imports its
library's stylesheet and loads the library itself with a dynamic import when the first map renders.

## Configuration

Global options (access token and default map, marker, popup and layer
options) live in the `mapbox-gl-config` service.

### Apps built with ember-cli (classic or Embroider compat)

Nothing changes from previous versions: the service reads the `mapbox-gl` key
from `config/environment.js` when it is created.

```javascript
module.exports = function (environment) {
  let ENV = {
    'mapbox-gl': {
      accessToken: 'ACCESS TOKEN HERE',
    },
  };
};
```

### Setting the config at runtime

You can also configure the service from code, for example in the application
route. `configure()` only replaces the keys you pass:

```ts
import Route from '@ember/routing/route';
import { service } from '@ember/service';

import type { MapboxGlConfigService } from '@prysmex-engineering/ember-mapbox-gl';

export default class ApplicationRoute extends Route {
  @service declare mapboxGlConfig: MapboxGlConfigService;

  beforeModel() {
    this.mapboxGlConfig.configure({
      accessToken: 'ACCESS TOKEN HERE',
      map: { style: 'mapbox://styles/mapbox/streets-v12' },
    });
  }
}
```

### Apps using the strict resolver (`ember-strict-application-resolver`, Vite)

Addon services are not registered automatically there, so add them to your
app's `modules`:

```ts
import { MapCacheService, MapboxGlConfigService } from '@prysmex-engineering/ember-mapbox-gl';

export default class App extends EmberApp {
  modules = {
    // ...
    './services/map-cache': MapCacheService,
    './services/mapbox-gl-config': MapboxGlConfigService,
  };
}
```

## Usage

```gjs
import { array, hash } from '@ember/helper';
import { MapboxGl } from '@prysmex-engineering/ember-mapbox-gl';
// or: import { MaplibreGl } from '@prysmex-engineering/ember-mapbox-gl/maplibre';

const point = { type: 'geojson', data: { type: 'Point', coordinates: [-96.797, 32.777] } };
const circle = { type: 'circle', paint: { 'circle-color': '#007cbf', 'circle-radius': 10 } };
const clicked = (event) => console.log(event.lngLat);

<template>
  <MapboxGl class="map" @initOptions={{hash center=(array -96.797 32.777) zoom=12}} as |map|>
    {{map.on "click" clicked}}

    <map.source @options={{point}} as |source|>
      <source.layer @layer={{circle}} />
    </map.source>
  </MapboxGl>
</template>
```

`<MapboxGl>` and `<MaplibreGl>` take the same arguments and yield the same components; see
[Mapbox or MapLibre](https://ember-mapbox-gl.vercel.app/guide/mapbox-or-maplibre).

## Compatibility

* Ember.js v5.8 or above
* Embroider or ember-auto-import v2
* Node.js v20 or above
* mapbox-gl v3.24 or above, or maplibre-gl v4 or v5 (v6 not yet: see DESIGN.md)

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). Releases: [RELEASE.md](RELEASE.md).
