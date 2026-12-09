---
description: Install ember-mapbox-gl, pick Mapbox GL JS or MapLibre GL JS, and render your first map.
---

# Getting started

ember-mapbox-gl renders a [Mapbox GL JS](https://docs.mapbox.com/mapbox-gl-js/) or [MapLibre GL JS](https://maplibre.org/maplibre-gl-js/docs/) map, and yields components and helpers that add sources, layers, markers, popups, controls and event listeners to it. Everything you declare in the map's block is added when it renders, updated when its arguments change, and removed when the block goes away.

## Install

Install the addon and the map library you use. Both libraries are optional peer dependencies: install one, or both.

::: code-group

```sh [Mapbox GL JS]
pnpm add @prysmex-engineering/ember-mapbox-gl mapbox-gl
```

```sh [MapLibre GL JS]
pnpm add @prysmex-engineering/ember-mapbox-gl maplibre-gl
```

:::

Supported: Ember 5.8 and newer, Embroider (Vite) or ember-auto-import v2, Node 20 and newer. The tests run on Ember 5.8 LTS, 6.4 LTS, the latest release and beta.

## Register the services

The components use three services: `mapbox-gl-config` (global options and the Mapbox token), `map-cache` (maps kept between renders, see [Caching maps](./caching)) and `mapbox-gl-maps` (maps rendered with an `@id`, see [The map](./map#elsewhere); only looked up when a map has an `@id`).

Apps built with ember-cli (classic or Embroider compat) get them automatically. Apps on the strict resolver (`ember-strict-application-resolver`, or Ember 7's default) list them in `modules`:

```ts
import {
  MapCacheService,
  MapboxGlConfigService,
  MapboxGlMapsService,
} from '@prysmex-engineering/ember-mapbox-gl';

export default class App extends Application {
  modules = {
    // ...
    './services/map-cache': MapCacheService,
    './services/mapbox-gl-config': MapboxGlConfigService,
    './services/mapbox-gl-maps': MapboxGlMapsService,
  };
}
```

## Access token {#access-token}

Mapbox GL JS draws nothing without a [Mapbox access token](https://docs.mapbox.com/help/getting-started/access-tokens/). MapLibre needs none; skip this step if you use it.

Set the token in `config/environment.js`, which the config service reads when it is created:

```js
module.exports = function (environment) {
  let ENV = {
    'mapbox-gl': {
      accessToken: 'pk.your-public-token',
      map: { style: 'mapbox://styles/mapbox/streets-v12' },
    },
  };
  return ENV;
};
```

or at runtime, for example in the application route. `configure()` only replaces the keys you pass:

```ts
import Route from '@ember/routing/route';
import { service } from '@ember/service';

import type { MapboxGlConfigService } from '@prysmex-engineering/ember-mapbox-gl';

export default class ApplicationRoute extends Route {
  @service declare mapboxGlConfig: MapboxGlConfigService;

  beforeModel() {
    this.mapboxGlConfig.configure({ accessToken: 'pk.your-public-token' });
  }
}
```

Use a public `pk.` token, and restrict it to your app's URLs in your Mapbox account: it ships to every browser.

## Your first map

::: code-group

```gjs [Mapbox GL JS]
import { array, hash } from '@ember/helper';
import { MapboxGl } from '@prysmex-engineering/ember-mapbox-gl';

const point = {
  type: 'geojson',
  data: { type: 'Feature', properties: {}, geometry: { type: 'Point', coordinates: [-96.797, 32.777] } },
};

<template>
  <MapboxGl class="my-map" @initOptions={{hash center=(array -96.797 32.777) zoom=10}} as |map|>
    <map.source @options={{point}} as |source|>
      <source.layer @layer={{hash type="circle" paint=(hash circle-color="#007cbf" circle-radius=10)}} />
    </map.source>
  </MapboxGl>
</template>
```

```gjs [MapLibre GL JS]
import { array, hash } from '@ember/helper';
import { MaplibreGl } from '@prysmex-engineering/ember-mapbox-gl/maplibre';

const point = {
  type: 'geojson',
  data: { type: 'Feature', properties: {}, geometry: { type: 'Point', coordinates: [-96.797, 32.777] } },
};

<template>
  <MaplibreGl
    class="my-map"
    @initOptions={{hash style="https://tiles.openfreemap.org/styles/liberty" center=(array -96.797 32.777) zoom=10}}
    as |map|
  >
    <map.source @options={{point}} as |source|>
      <source.layer @layer={{hash type="circle" paint=(hash circle-color="#007cbf" circle-radius=10)}} />
    </map.source>
  </MaplibreGl>
</template>
```

:::

The map fills the element the component renders (`div.map-wrapper`, which gets your attributes), and the map library's container inside it. Give both a size:

```css
.my-map,
.my-map > .mapboxgl-map,
.my-map > .maplibregl-map {
  height: 400px;
}
```

The component loads the map library with a dynamic `import()` when it first renders, together with the library's stylesheet. Until the map has loaded, the block is not rendered; if it fails to load, the `else` block gets the error (see [The map](./map#errors)).

## Next

- [Mapbox or MapLibre](./mapbox-or-maplibre): what differs between the two.
- [The map](./map), [Sources and layers](./sources-and-layers), [Markers and popups](./markers-and-popups), [Controls](./controls), [Events](./events).
- [Examples](../examples/): Mapbox GL JS's official examples, ported.
