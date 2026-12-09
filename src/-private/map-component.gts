import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { hash } from '@ember/helper';
import { guidFor } from '@ember/object/internals';
// didInsert runs untracked; an autotracking modifier would re-create the map
// whenever loader or config state it reads changes.
// eslint-disable-next-line ember/no-at-ember-render-modifiers
import didInsert from '@ember/render-modifiers/modifiers/did-insert';
import { service } from '@ember/service';

import MapboxGlImage from '../components/mapbox-gl/image.gts';
import MapboxGlLayer from '../components/mapbox-gl/layer.gts';
import MapboxGlMarker from '../components/mapbox-gl/marker.gts';
import MapboxGlPopup from '../components/mapbox-gl/popup.gts';
import MapboxGlSource from '../components/mapbox-gl/source.gts';
import MapboxGlControl from '../helpers/mapbox-gl-control.ts';
import MapboxGlOn from '../helpers/mapbox-gl-on.ts';
import MapboxGlTerrain from '../helpers/mapbox-gl-terrain.ts';
import MapboxLoader from './mapbox-loader.ts';
import { consumeStyleEpoch, styleState, swapStyle } from './style-state.ts';

import type MapCacheService from '../services/map-cache.ts';
import type MapboxGlConfigService from '../services/mapbox-gl-config.ts';
import type MapboxGlMapsService from '../services/mapbox-gl-maps.ts';
import type { MapLibLoader } from './mapbox-loader.ts';
import type { WithBoundArgs } from '@glint/template';
import type {
  FogSpecification,
  LightSpecification,
  LngLatBoundsLike,
  LngLatLike,
  Map as MapboxMap,
  MapOptions,
  ProjectionSpecification,
} from 'mapbox-gl';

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
 * @yield {Component} map.image
 */

/**
 * The types are generic over the library's map class: `MapboxGlArgs` (no parameter) is the
 * mapbox-gl one, as before; `<MaplibreGl>` uses `MapboxGlArgs<maplibregl.Map>`.
 */
export interface MapboxGlArgs<TMap = MapboxMap> {
  initOptions?: Partial<MapOptions>;
  mapLoaded?: (map: TMap) => void;
  mapReloaded?: (map: TMap, metadata: object) => void;
  cacheKey?: string | false;
  cacheMetadata?: object;
  /**
   * Loads the map library. Defaults to `mapbox-gl` for `<MapboxGl>` and to `maplibre-gl` for
   * `<MaplibreGl>`. Pass your own to load a different build, e.g.
   * `() => import('mapbox-gl/dist/mapbox-gl-csp')`. Read once, when the map is created.
   */
  mapLib?: MapLibLoader;

  /**
   * Registers the map on the `mapbox-gl-maps` service under this id while it is rendered, so code
   * outside the block (another component, a service) can reach it: `mapboxGlMaps.get(id)`.
   */
  id?: string;

  // Camera. Each one, when given, wins over `@initOptions` when the map is created; a later change
  // moves the map (see `@cameraTransition`). Moving the map by hand doesn't change them back: they
  // move the map only when they change, and not when the map already shows the new value.
  center?: LngLatLike;
  zoom?: number;
  bearing?: number;
  pitch?: number;
  /** How a camera change moves the map: `'jump'` (default), `'ease'` or `'fly'`. */
  cameraTransition?: 'jump' | 'ease' | 'fly';

  /**
   * The map style (URL or object). A change swaps the style: the sources, layers, images and
   * terrain of this map's components are added back once it has loaded. Pass a stable value
   * (a constant or a string), not an object built on every render.
   */
  mapStyle?: MapOptions['style'];

  // Map settings, applied when given and again when they change.
  minZoom?: number;
  maxZoom?: number;
  maxBounds?: LngLatBoundsLike;
  /** The library's projection value, e.g. `'globe'` (mapbox-gl) or `{ type: 'globe' }` (maplibre-gl 5). */
  projection?: ProjectionSpecification | { type: string } | string;
  light?: LightSpecification;
  /** mapbox-gl only (`map.setFog`). */
  fog?: FogSpecification;
  /** maplibre-gl only (`map.setSky`). */
  sky?: object;
  /** CSS cursor of the map canvas, e.g. `'pointer'`. */
  cursor?: string;
}

type Camera = Pick<MapboxGlArgs, 'center' | 'zoom' | 'bearing' | 'pitch'>;
type Settings = Pick<
  MapboxGlArgs,
  | 'minZoom'
  | 'maxZoom'
  | 'maxBounds'
  | 'projection'
  | 'light'
  | 'fog'
  | 'sky'
  | 'cursor'
>;

const CAMERA_KEYS = ['center', 'zoom', 'bearing', 'pitch'] as const;
/** Settings that belong to the style: a new `@mapStyle` resets them, so they are set again. */
const STYLE_SETTINGS = ['projection', 'light', 'fog', 'sky'] as const;
const SETTING_KEYS = [
  'minZoom',
  'maxZoom',
  'maxBounds',
  'cursor',
  ...STYLE_SETTINGS,
] as const;

function sameValue(a: unknown, b: unknown): boolean {
  if (a === b) return true;
  if (typeof a !== 'object' || typeof b !== 'object' || !a || !b) return false;
  return JSON.stringify(a) === JSON.stringify(b);
}

/** Only the given keys, so an argument left out never overrides `@initOptions`. */
function defined<T extends object>(values: T): Partial<T> {
  return Object.fromEntries(
    Object.entries(values).filter(([, value]) => value !== undefined),
  ) as Partial<T>;
}

const warned = new Set<string>();
function warnOnce(message: string) {
  if (warned.has(message)) return;
  warned.add(message);
  console.warn(message);
}

export interface MapboxGlYield<TMap = MapboxMap> {
  instance: TMap | undefined;
  cache: boolean;
  on: WithBoundArgs<typeof MapboxGlOn, 'eventSource'>;
  terrain: WithBoundArgs<typeof MapboxGlTerrain, 'map'>;
  control: WithBoundArgs<typeof MapboxGlControl, 'map' | 'cache'>;
  source: WithBoundArgs<typeof MapboxGlSource, 'map' | 'cacheKey' | 'cache'>;
  layer: WithBoundArgs<typeof MapboxGlLayer, 'map' | 'cacheKey' | 'cache'>;
  marker: WithBoundArgs<typeof MapboxGlMarker, 'map' | 'MapboxGl'>;
  popup: WithBoundArgs<typeof MapboxGlPopup, 'map' | 'MapboxGl'>;
  image: WithBoundArgs<typeof MapboxGlImage, 'map' | 'cache'>;
}

export interface MapboxGlSignature<TMap = MapboxMap> {
  Args: MapboxGlArgs<TMap>;
  Element: HTMLDivElement;
  Blocks: {
    default: [MapboxGlYield<TMap>];
    else: [Error];
  };
}

/**
 * The map component, independent of the map library. `<MapboxGl>` (components/mapbox-gl) and
 * `<MaplibreGl>` (/maplibre) extend it: each adds its library's stylesheet and default loader.
 * It must not import `mapbox-gl` or `maplibre-gl` itself, so that an app with only one of them
 * installed can build.
 */
export default class BaseMapComponent<TMap = MapboxMap> extends Component<
  MapboxGlSignature<TMap>
> {
  /** The library loader used when no `@mapLib` is given. */
  declare defaultMapLib: MapLibLoader;

  @service declare mapCache: MapCacheService;
  @service declare mapboxGlConfig: MapboxGlConfigService;
  @service declare mapboxGlMaps: MapboxGlMapsService;

  @tracked _loader: MapboxLoader | undefined;
  // Save initial cache key
  _cacheKey: string | false = this.args.cacheKey ?? false;
  _wrapperElement: HTMLDivElement | undefined;
  /** What the map was last given (camera, settings, style): changes are compared with these. */
  _camera: Camera = {};
  _settings: Settings = {};
  _style: MapboxGlArgs['mapStyle'];
  _styleEpoch = 0;
  _registeredId: string | undefined;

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
        this.args.mapReloaded?.(mapLoader.map as TMap, metadata);
      }

      // Save new options after sending mapReloaded event
      this.mapCache.setMap(this.cacheKey, mapLoader, this.args.cacheMetadata);

      // A reused map is shown as it was left: the camera, settings and style arguments only act
      // when they change from here on.
      this._camera = this.cameraArgs;
      this._settings = this.settingsArgs;
      this._style = this.args.mapStyle;
      if (mapLoader.map) {
        this._styleEpoch = styleState(mapLoader.map).epoch;
        this.register(mapLoader.map);
      }
    } else {
      const mapContainer = document.createElement('div');
      const { accessToken, map } = this.mapboxGlConfig;
      this._camera = defined(this.cameraArgs);
      const limits = defined({
        minZoom: this.args.minZoom,
        maxZoom: this.args.maxZoom,
        maxBounds: this.args.maxBounds,
      });
      this._settings = limits;
      const options = {
        ...map,
        ...this.args.initOptions,
        ...this._camera,
        ...limits,
        ...defined({ style: this.args.mapStyle }),
        container: mapContainer,
      };
      this._style = options.style;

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

    this.register(map);
    this.args.mapLoaded?.(map as TMap);
  };

  register(map: MapboxMap) {
    const id = this.args.id;
    if (id === undefined) return;
    this._registeredId = id;
    this.mapboxGlMaps.register(id, map);
  }

  /** The map, typed as the library's own map class. */
  get instance(): TMap | undefined {
    return this._loader?.map as TMap | undefined;
  }

  get cameraArgs(): Camera {
    const { center, zoom, bearing, pitch } = this.args;
    return { center, zoom, bearing, pitch };
  }

  get settingsArgs(): Settings {
    const { minZoom, maxZoom, maxBounds, projection, light, fog, sky, cursor } =
      this.args;
    return { minZoom, maxZoom, maxBounds, projection, light, fog, sky, cursor };
  }

  /**
   * Moves the map when a camera argument changes. Runs in the template, so only when one of its
   * arguments changes; with none given it returns at once.
   */
  syncCamera = (
    center: LngLatLike | undefined,
    zoom: number | undefined,
    bearing: number | undefined,
    pitch: number | undefined,
  ): void => {
    const map = this._loader?.map;
    const lib = this._loader?.MapboxGl;
    if (!map || !lib) return;

    const next: Camera = { center, zoom, bearing, pitch };
    const changed: Camera = {};

    for (const key of CAMERA_KEYS) {
      const value = next[key];
      if (value === undefined || sameValue(value, this._camera[key])) continue;
      (changed as Record<string, unknown>)[key] = value;
    }
    this._camera = next;

    // Leave out what the map already shows: an argument bound to the map's own `move` events
    // would otherwise move it again.
    if (changed.center !== undefined) {
      const want = lib.LngLat.convert(changed.center);
      const have = map.getCenter();
      if (
        Math.abs(want.lng - have.lng) < 1e-9 &&
        Math.abs(want.lat - have.lat) < 1e-9
      ) {
        delete changed.center;
      }
    }
    if (
      changed.zoom !== undefined &&
      Math.abs(changed.zoom - map.getZoom()) < 1e-9
    ) {
      delete changed.zoom;
    }
    if (
      changed.bearing !== undefined &&
      Math.abs(changed.bearing - map.getBearing()) < 1e-9
    ) {
      delete changed.bearing;
    }
    if (
      changed.pitch !== undefined &&
      Math.abs(changed.pitch - map.getPitch()) < 1e-9
    ) {
      delete changed.pitch;
    }

    if (Object.keys(changed).length === 0) return;

    const transition = this.args.cameraTransition ?? 'jump';
    if (transition === 'ease') map.easeTo(changed);
    else if (transition === 'fly') map.flyTo(changed);
    else map.jumpTo(changed);
  };

  /** Applies the settings arguments that changed (and the style's own ones after a new style). */
  syncSettings = (...values: unknown[]): void => {
    const map = this._loader?.map;
    if (!map) return;

    const state = styleState(map);
    const epoch = consumeStyleEpoch(map);
    if (state.loading) return;
    const newStyle = epoch !== this._styleEpoch;
    this._styleEpoch = epoch;

    const next = Object.fromEntries(
      SETTING_KEYS.map((key, index) => [key, values[index]]),
    ) as Settings;

    for (const key of SETTING_KEYS) {
      const value = next[key];
      const reapply =
        newStyle &&
        value !== undefined &&
        (STYLE_SETTINGS as readonly string[]).includes(key);
      if (!reapply && sameValue(value, this._settings[key])) continue;
      this.applySetting(map, key, value);
    }
    this._settings = next;
  };

  applySetting(
    map: MapboxMap,
    key: (typeof SETTING_KEYS)[number],
    value: unknown,
  ) {
    // Every library call by name: maplibre-gl and mapbox-gl don't have all of them.
    const target = map as unknown as Record<
      string,
      ((...args: unknown[]) => unknown) | undefined
    >;
    const call = (method: string, ...args: unknown[]) => {
      const fn = target[method];
      if (typeof fn !== 'function') {
        warnOnce(
          `ember-mapbox-gl: @${key} needs map.${method}(), which this map library doesn't have`,
        );
        return;
      }
      fn.apply(map, args);
    };

    switch (key) {
      case 'minZoom':
        return call('setMinZoom', value ?? null);
      case 'maxZoom':
        return call('setMaxZoom', value ?? null);
      case 'maxBounds':
        return call('setMaxBounds', value ?? null);
      case 'cursor':
        map.getCanvas().style.cursor = (value as string | undefined) ?? '';
        return;
      // Left out after being given: the map keeps the last value (the libraries reset these
      // differently).
      case 'projection':
        return value === undefined ? undefined : call('setProjection', value);
      case 'light':
        return value === undefined ? undefined : call('setLight', value);
      case 'fog':
        return value === undefined ? undefined : call('setFog', value);
      case 'sky':
        return value === undefined ? undefined : call('setSky', value);
    }
  }

  /** Swaps the style when `@mapStyle` changes. */
  syncStyle = (style: MapboxGlArgs['mapStyle']): void => {
    const map = this._loader?.map;
    if (!map || style === undefined || sameValue(style, this._style)) return;
    this._style = style;
    swapStyle(map, style);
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

    if (this._registeredId !== undefined && this._loader?.map) {
      this.mapboxGlMaps.unregister(this._registeredId, this._loader.map);
    }

    // Clean up
    this._loader = undefined;
    this._wrapperElement = undefined;
  }

  <template>
    <div class="map-wrapper" {{didInsert this.loadMap}} ...attributes>
      {{#if this._loader.isLoaded}}
        {{this.syncStyle @mapStyle}}
        {{this.syncCamera @center @zoom @bearing @pitch}}
        {{this.syncSettings
          @minZoom
          @maxZoom
          @maxBounds
          @cursor
          @projection
          @light
          @fog
          @sky
        }}
        {{yield
          (hash
            instance=this.instance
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
            image=(component
              MapboxGlImage map=this._loader.map cache=this.shouldCache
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
