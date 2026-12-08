import { module, test } from 'qunit';

import MapboxGl from '#src/components/mapbox-gl/index.gts';
import MaplibreGl from '#src/maplibre.gts';

import { ACCESS_TOKEN, LOCAL_STYLE, MAP_STYLE } from './config.ts';

/**
 * Every component test runs once per map library: the same API must behave the same on both.
 *
 * - `mapbox-gl` needs a token (Mapbox GL JS v3 draws nothing without one) and the network. Without
 *   `VITE_MAPBOX_ACCESS_TOKEN` its modules are skipped, visibly.
 * - `maplibre-gl` uses an inline style: no token, no network. It always runs.
 */
export const LIBRARIES = [
  {
    name: 'mapbox-gl',
    /** CSS class prefix of the library's DOM (`.mapboxgl-marker`, `.maplibregl-marker`). */
    prefix: 'mapboxgl',
    /** The map event on which an open popup closes (`closeOnClick`). */
    popupCloseEvent: 'preclick',
    Component: MapboxGl,
    load: () => import('mapbox-gl'),
    style: MAP_STYLE,
    enabled: Boolean(ACCESS_TOKEN),
  },
  {
    name: 'maplibre-gl',
    prefix: 'maplibregl',
    popupCloseEvent: 'click',
    Component: MaplibreGl,
    load: () => import('maplibre-gl'),
    style: LOCAL_STYLE,
    enabled: true,
  },
];

export function forEachLibrary(name, callback) {
  for (const lib of LIBRARIES) {
    const moduleName = `${name} (${lib.name})`;

    if (lib.enabled) {
      module(moduleName, (hooks) => callback(hooks, lib));
    } else {
      module(moduleName, () => {
        test.skip('needs VITE_MAPBOX_ACCESS_TOKEN (see CONTRIBUTING.md)', () => {});
      });
    }
  }
}

/**
 * Points the `mapbox-gl-config` service at the library's test style, so `<MapboxGl>` and
 * `<MaplibreGl>` both load a style they can draw. Call after `setupRenderingTest(hooks)`.
 */
export function setupLibrary(hooks, lib) {
  hooks.beforeEach(function () {
    this.owner
      .lookup('service:mapbox-gl-config')
      .configure({ map: { style: lib.style } });
  });
}
