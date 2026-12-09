import 'maplibre-gl/dist/maplibre-gl.css';

import BaseMapComponent from './-private/map-component.gts';

import type {
  MapboxGlArgs,
  MapboxGlSignature,
  MapboxGlYield,
} from './-private/map-component.gts';
import type { MapLibModule } from './-private/mapbox-loader.ts';
import type { Map as MaplibreMap } from 'maplibre-gl';

// Typed with maplibre-gl's map: `@mapLoaded`, `@mapReloaded` and `map.instance` get a
// `maplibregl.Map`. Sources and layers keep mapbox-gl's style-spec types (the two specs match
// for what they share).
export type MaplibreGlArgs = MapboxGlArgs<MaplibreMap>;
export type MaplibreGlSignature = MapboxGlSignature<MaplibreMap>;
export type MaplibreGlYield = MapboxGlYield<MaplibreMap>;

function loadMaplibreGl(): Promise<MapLibModule> {
  return import('maplibre-gl');
}

/**
 * `<MapboxGl>` for [MapLibre GL JS](https://maplibre.org/maplibre-gl-js/docs/): same arguments,
 * same yielded components and helpers, but it loads `maplibre-gl` (lazily) and its stylesheet.
 * It never imports `mapbox-gl`, so an app can use it without mapbox-gl installed.
 *
 * ```gjs
 * import { MaplibreGl } from '@prysmex-engineering/ember-mapbox-gl/maplibre';
 *
 * <MaplibreGl @initOptions={{hash style="https://tiles.openfreemap.org/styles/liberty"}} as |map|>
 *   …
 * </MaplibreGl>
 * ```
 *
 * MapLibre needs no access token. The `accessToken` of the `mapbox-gl-config` service is ignored;
 * its default `map`, `marker`, `popup` and `layers` options apply as they do for `<MapboxGl>`.
 */
export default class MaplibreGlComponent extends BaseMapComponent<MaplibreMap> {
  defaultMapLib = loadMaplibreGl;
}

export { MaplibreGlComponent as MaplibreGl };
