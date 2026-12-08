import 'mapbox-gl/dist/mapbox-gl.css';

import loadMapboxGl from '../../-private/load-mapbox-gl.ts';
import BaseMapComponent from '../../-private/map-component.gts';

export type {
  MapboxGlArgs,
  MapboxGlSignature,
  MapboxGlYield,
} from '../../-private/map-component.gts';

/**
 * Creates a [Mapbox GL JS map](https://docs.mapbox.com/mapbox-gl-js/api/map/) and yields the
 * components and helpers that add sources, layers, markers, popups, controls and events to it:
 *
 * ```gjs
 * <MapboxGl @initOptions={{hash zoom=9}} @mapLoaded={{this.mapLoaded}} as |map|>
 *   <map.source @options={{this.source}} as |source|>
 *     <source.layer @layer={{this.layer}} />
 *   </map.source>
 * </MapboxGl>
 * ```
 *
 * Loads `mapbox-gl` lazily (a dynamic import) and its stylesheet. For MapLibre GL JS use
 * `<MaplibreGl>` from `@prysmex-engineering/ember-mapbox-gl/maplibre`: same arguments, same yield.
 *
 * Arguments: `@initOptions` (map options, read once), `@mapLoaded(map)`, `@mapReloaded(map,
 * metadata)`, `@cacheKey`, `@cacheMetadata`, `@mapLib`. See the API reference in the docs.
 */
export default class MapboxGlComponent extends BaseMapComponent {
  defaultMapLib = loadMapboxGl;
}
