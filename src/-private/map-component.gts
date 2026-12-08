import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { hash } from '@ember/helper';
import { guidFor } from '@ember/object/internals';
// didInsert runs untracked; an autotracking modifier would re-create the map
// whenever loader or config state it reads changes.
// eslint-disable-next-line ember/no-at-ember-render-modifiers
import didInsert from '@ember/render-modifiers/modifiers/did-insert';
import { service } from '@ember/service';

import MapboxGlLayer from '../components/mapbox-gl/layer.gts';
import MapboxGlMarker from '../components/mapbox-gl/marker.gts';
import MapboxGlPopup from '../components/mapbox-gl/popup.gts';
import MapboxGlSource from '../components/mapbox-gl/source.gts';
import MapboxGlControl from '../helpers/mapbox-gl-control.ts';
import MapboxGlOn from '../helpers/mapbox-gl-on.ts';
import MapboxGlTerrain from '../helpers/mapbox-gl-terrain.ts';
import MapboxLoader from './mapbox-loader.ts';

import type MapCacheService from '../services/map-cache.ts';
import type MapboxGlConfigService from '../services/mapbox-gl-config.ts';
import type { MapLibLoader } from './mapbox-loader.ts';
import type { WithBoundArgs } from '@glint/template';
import type { Map as MapboxMap, MapOptions } from 'mapbox-gl';

/**
 * Component that creates a new [mapbox-gl-js instance](https://www.mapbox.com/mapbox-gl-js/api/#map):
 *
 * ```hbs
 *  <MapboxGl @initOptions={{this.initOptions}} @mapLoaded={{this.mapLoaded}} as |Map|>
 *
 *  </MapboxGl>
 * ```
 *
 * @class MapboxGL
 *
 * An options hash to pass on to the [mapbox-gl-js instance](https://www.mapbox.com/mapbox-gl-js/api/).
 * This is only used during map construction, and updates will have no effect.
 * @argument {Object} initOptions
 *
 * An action function to call when the map has finished loading. Note that the component does not yield until the map has loaded,
 * so this is the only way to listen for the mapbox load event.
 * @argument {function} mapLoaded
 *
 * Key use to identify the map on the map cache
 * Only when specified, the map instance and its HTML element is cached on the map-cache service
 * When map is cached, the next time the same map is rendered it will load instantly the exact way it was left
 * Useful when rerending a map with large amounts of data, like layers with big geojsons
 * Note: Not recommended when rendering multiple times the same map at the same time
 * @argument {string} cacheKey
 *
 * @yield {Hash} map
 * @yield {Component} map.control
 * @yield {Component} map.layer
 * @yield {Component} map.marker
 * @yield {Component} map.on
 * @yield {Component} map.popup
 * @yield {Component} map.source
 */

export interface MapboxGlArgs {
  initOptions?: Partial<MapOptions>;
  mapLoaded?: (map: MapboxMap) => void;
  mapReloaded?: (map: MapboxMap, metadata: object) => void;
  cacheKey?: string | false;
  cacheMetadata?: object;
  /**
   * Loads the map library. Defaults to `mapbox-gl` for `<MapboxGl>` and to `maplibre-gl` for
   * `<MaplibreGl>`. Pass your own to load a different build, e.g.
   * `() => import('mapbox-gl/dist/mapbox-gl-csp')`. Read once, when the map is created.
   */
  mapLib?: MapLibLoader;
}

export interface MapboxGlYield {
  instance: MapboxMap | undefined;
  cache: boolean;
  on: WithBoundArgs<typeof MapboxGlOn, 'eventSource'>;
  terrain: WithBoundArgs<typeof MapboxGlTerrain, 'map'>;
  control: WithBoundArgs<typeof MapboxGlControl, 'map' | 'cache'>;
  source: WithBoundArgs<typeof MapboxGlSource, 'map' | 'cacheKey' | 'cache'>;
  layer: WithBoundArgs<typeof MapboxGlLayer, 'map' | 'cacheKey' | 'cache'>;
  marker: WithBoundArgs<typeof MapboxGlMarker, 'map' | 'MapboxGl'>;
  popup: WithBoundArgs<typeof MapboxGlPopup, 'map' | 'MapboxGl'>;
}

export interface MapboxGlSignature {
  Args: MapboxGlArgs;
  Element: HTMLDivElement;
  Blocks: {
    default: [MapboxGlYield];
    else: [Error];
  };
}

/**
 * The map component, independent of the map library. `<MapboxGl>` (components/mapbox-gl) and
 * `<MaplibreGl>` (/maplibre) extend it: each adds its library's stylesheet and default loader.
 * It must not import `mapbox-gl` or `maplibre-gl` itself, so that an app with only one of them
 * installed can build.
 */
export default class BaseMapComponent extends Component<MapboxGlSignature> {
  /** The library loader used when no `@mapLib` is given. */
  declare defaultMapLib: MapLibLoader;

  @service declare mapCache: MapCacheService;
  @service declare mapboxGlConfig: MapboxGlConfigService;

  @tracked _loader: MapboxLoader | undefined;
  // Save initial cache key
  _cacheKey: string | false = this.args.cacheKey ?? false;
  _wrapperElement: HTMLDivElement | undefined;

  get shouldCache() {
    return this._cacheKey !== false;
  }

  get cacheKey() {
    return this._cacheKey || guidFor(this);
  }

  loadMap = (element: HTMLDivElement) => {
    this._wrapperElement = element;

    let loader: MapboxLoader | undefined;

    if (this.shouldCache && this.mapCache.hasMap(this.cacheKey)) {
      const { mapLoader, metadata } = this.mapCache.getMap(this.cacheKey)!;
      loader = mapLoader;

      if (mapLoader.map) {
        const mapContainer = mapLoader.map.getContainer();

        // Append the map html element into component
        element.appendChild(mapContainer);
        mapLoader.map.resize();
        this.args.mapReloaded?.(mapLoader.map, metadata);
      }

      // Save new options after sending mapReloaded event
      this.mapCache.setMap(this.cacheKey, mapLoader, this.args.cacheMetadata);
    } else {
      const mapContainer = document.createElement('div');
      const { accessToken, map } = this.mapboxGlConfig;
      const options = {
        ...map,
        ...this.args.initOptions,
        container: mapContainer,
      };

      element.appendChild(mapContainer);

      loader = new MapboxLoader(
        accessToken ?? '',
        options,
        this.mapLoaded,
        this.args.mapLib ?? this.defaultMapLib,
      );
    }

    this._loader = loader;
  };

  mapLoaded = (map: MapboxMap) => {
    // Add map instance and DOM element to cache
    if (this._loader) {
      this.mapCache.setMap(
        this.cacheKey,
        this._loader,
        this.args.cacheMetadata,
      );
    }

    this.args.mapLoaded?.(map);
  };

  willDestroy() {
    super.willDestroy();

    if (this.shouldCache) {
      const mapContainer = this._loader?.map?.getContainer();
      const mapParentElement = mapContainer?.parentElement;

      // Validate if the map parent element is still the same as the wrapper
      if (
        this._wrapperElement &&
        mapContainer &&
        this._wrapperElement === mapParentElement
      ) {
        mapParentElement.removeChild(mapContainer);
      }
    } else {
      // If map is not intended to be cached for later use, cancel the loader
      this._loader?.cancel();
      this.mapCache.deleteMap(this.cacheKey);
    }

    // Clean up
    this._loader = undefined;
    this._wrapperElement = undefined;
  }

  <template>
    <div class="map-wrapper" {{didInsert this.loadMap}} ...attributes>
      {{#if this._loader.isLoaded}}
        {{yield
          (hash
            instance=this._loader.map
            cache=this.shouldCache
            on=(helper MapboxGlOn eventSource=this._loader.map)
            terrain=(helper MapboxGlTerrain map=this._loader.map)
            control=(helper
              MapboxGlControl map=this._loader.map cache=this.shouldCache
            )
            source=(component
              MapboxGlSource
              map=this._loader.map
              cacheKey=this.cacheKey
              cache=this.shouldCache
            )
            layer=(component
              MapboxGlLayer
              map=this._loader.map
              cacheKey=this.cacheKey
              cache=this.shouldCache
            )
            marker=(component
              MapboxGlMarker map=this._loader.map MapboxGl=this._loader.MapboxGl
            )
            popup=(component
              MapboxGlPopup map=this._loader.map MapboxGl=this._loader.MapboxGl
            )
          )
        }}
      {{else if this._loader.error}}
        {{#if (has-block "inverse")}}
          {{yield this._loader.error to="inverse"}}
        {{else}}
          {{! template-lint-disable no-log }}
          {{log "error rendering mapbox-gl" this._loader.error}}
        {{/if}}
      {{/if}}
    </div>
  </template>
}
