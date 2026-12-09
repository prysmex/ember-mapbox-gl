import Component from '@glimmer/component';
import { hash } from '@ember/helper';
import { guidFor } from '@ember/object/internals';
import { scheduleOnce } from '@ember/runloop';
import { service } from '@ember/service';

import { resource, use } from 'ember-resources';

import { consumeStyleEpoch, styleState } from '../../-private/style-state.ts';
import MapboxGlLayer from './layer.gts';

import type MapCacheService from '../../services/map-cache.ts';
import type Owner from '@ember/owner';
import type { WithBoundArgs } from '@glint/template';
import type {
  GeoJSONSource,
  ImageSource,
  Map as MapboxMap,
  SourceSpecification,
  VectorTileSource,
} from 'mapbox-gl';

/**
 * Adds a data source to the map. The API matches the mapbox [source docs](https://www.mapbox.com/mapbox-gl-js/api/#sources).
 *
 * Example:
 * ```hbs
 *  <MapboxGl as |Map|>
 *    <Map.source @options={{hash
 *      type='geojson'
 *      data=(hash
 *        type='FeatureCollection'
 *        features=(array
 *          (hash
 *            type='Feature'
 *            geometry=(hash
 *              type='Point'
 *              coordinates=(array -96.7969879 32.7766642)
 *            )
 *          )
 *        )
 *      )
 *    }}
 *    as |Source|>
 *
 *    </Map.source>
 *  </MapboxGl>
 * ```
 *
 * @class MapboxGLSource
 *
 * An options hash to set as the source.
 * - #### `options.type`
 *   - A string detailing the map source type. Typically `geojson`.
 *
 * - #### `options.data`
 *   - A data hash for the map, following the source.data API detailed by mapbox docs.
 * @argument {Object} options
 *
 * The ID of the source to add. Must not conflict with existing sources.
 * {@link https://www.mapbox.com/mapbox-gl-js/api/#map#addsource Mapbox}
 * @argument {string} sourceId
 */

export interface MapboxGlSourceArgs {
  map: MapboxMap;
  options: SourceSpecification;
  sourceId?: string;
  cacheKey?: string;
  cache?: boolean;
}

export interface MapboxGlSourceYield {
  layer: WithBoundArgs<
    typeof MapboxGlLayer,
    'map' | '_sourceId' | 'cacheKey' | 'cache'
  >;
  id: string;
}

export interface MapboxGlSourceSignature {
  Args: MapboxGlSourceArgs;
  Blocks: {
    default: [MapboxGlSourceYield];
  };
}

/**
 * How many source components currently render each source id, per map. A source is removed only
 * when none does: another component may have taken the id over in the same render.
 */
const liveSources = new WeakMap<MapboxMap, Map<string, number>>();

function countLive(map: MapboxMap, sourceId: string, delta: number): number {
  let counts = liveSources.get(map);
  if (!counts) liveSources.set(map, (counts = new Map<string, number>()));
  const count = (counts.get(sourceId) ?? 0) + delta;
  counts.set(sourceId, count);
  return count;
}

/** The map's layer ids. maplibre-gl has `getLayersOrder()`; `getStyle()` serialises the style. */
function layerIds(map: MapboxMap): string[] {
  const withOrder = map as MapboxMap & { getLayersOrder?: () => string[] };
  if (typeof withOrder.getLayersOrder === 'function') {
    return withOrder.getLayersOrder();
  }
  return map.getStyle()?.layers?.map((layer) => layer.id) ?? [];
}

export default class MapboxGlSourceComponent extends Component<MapboxGlSourceSignature> {
  @service declare mapCache: MapCacheService;
  cacheKey: string | undefined;
  cache = false;

  get sourceId() {
    return this.args.sourceId ?? guidFor(this);
  }

  constructor(owner: Owner, args: MapboxGlSourceArgs) {
    super(owner, args);
    this.cacheKey = args.cacheKey;
    this.cache = args.cache ?? false;
    // The parent map component may clear `@map` before this one is destroyed: keep it.
    this._map = args.map;
    this._liveSourceId = this.sourceId;
    countLive(args.map, this._liveSourceId, 1);
  }

  _map: MapboxMap;
  _liveSourceId: string;
  _styleEpoch = 0;
  /** The `url`/`tiles` last given to the map: they are set again only when they change. */
  _applied: { url?: string; tiles?: string[] } = {};

  @use updateSource = resource(() => {
    // After a new `@mapStyle` loads the source is gone: add it again (the epoch never changes
    // on a map whose style doesn't).
    const epoch = consumeStyleEpoch(this.args.map);
    if (styleState(this.args.map).loading) return;
    const newStyle = epoch !== this._styleEpoch;
    this._styleEpoch = epoch;

    const source = this.args.map.getSource(this.sourceId);
    const { url, tiles } = this.args.options as {
      url?: string;
      tiles?: string[];
    };

    if (!source) {
      this._applied = { url, tiles };

      const options = { ...this.args.options };
      if (options?.type === 'geojson' && !options.data) {
        /*
          This allows you to send data as null without causing an error in first render.
          Subsecuent renders only unhide the layer, so if data is required by an
          if helper in the template, the layer won't be unhidden until the data has been loaded
        */
        options.data = { type: 'FeatureCollection', features: [] };
      }

      try {
        this.args.map.addSource(this.sourceId, options);
      } catch (e) {
        console.error('Error adding source', this.sourceId, e);
      }
    } else if (newStyle) {
      // The new style has a source with this id: leave it.
      return;
    } else {
      const options = this.args.options;
      const changedUrl = url !== undefined && url !== this._applied.url;
      const changedTiles =
        tiles !== undefined &&
        JSON.stringify(tiles) !== JSON.stringify(this._applied.tiles);
      this._applied = { url, tiles };

      if (options.type === 'geojson' && options?.data) {
        (source as GeoJSONSource).setData(options.data);
      } else if (
        options.type === 'image' &&
        changedUrl &&
        options.coordinates
      ) {
        // A new image: `updateImage` takes the url and the coordinates together.
        (source as ImageSource).updateImage({
          url: url,
          coordinates: options.coordinates,
        });
      } else if (options.type === 'image' && options?.coordinates) {
        (source as ImageSource).setCoordinates(options.coordinates);
      } else if (options.type === 'vector' && options.tiles) {
        // For vector source type
        (source as VectorTileSource).setTiles(options.tiles);
      } else if (
        (options.type === 'vector' || options.type === 'raster') &&
        changedUrl
      ) {
        (source as VectorTileSource).setUrl(url);
      } else if (options.type === 'raster' && changedTiles) {
        (source as VectorTileSource).setTiles(tiles);
      }
    }
  });

  willDestroy() {
    super.willDestroy();

    countLive(this._map, this._liveSourceId, -1);

    // If the source is not intended for resuing, remove the source
    if (!this.cache) {
      // Get the map instance from the cache
      if (this.cacheKey && this.mapCache.hasMap(this.cacheKey)) {
        // Decide after render: layers are removed in their own willDestroy, which may run after
        // this one. Before 4.1 the check ran here and a source with layers was never removed.
        // eslint-disable-next-line ember/no-runloop
        scheduleOnce('afterRender', this.removeSource, this._map);
      }
    }
  }

  removeSource = (map: MapboxMap) => {
    const sourceId = this.sourceId;

    // Another source component renders this id now (it took it over in the same render).
    if ((liveSources.get(map)?.get(sourceId) ?? 0) > 0) return;

    const cachedLayers = this.cacheKey
      ? this.mapCache.getMap(this.cacheKey)?.layers
      : undefined;
    const isRendered = [...(cachedLayers?.values() ?? [])].some(
      (layer) => layer.sourceId === sourceId && layer.currentRenders > 0,
    );

    if (isRendered) return;

    try {
      // Never remove a source a layer on the map still uses (mapbox-gl and maplibre-gl both
      // refuse with an error event), or one that is already gone.
      const inUse = layerIds(map).some(
        (layerId) =>
          (map.getLayer(layerId) as { source?: unknown } | undefined)
            ?.source === sourceId,
      );

      if (map.getSource(sourceId) && !inUse) {
        map.removeSource(sourceId);
      }
    } catch {
      // the map was removed meanwhile: nothing to clean up
    }
  };

  <template>
    {{this.updateSource}}

    {{yield
      (hash
        layer=(component
          MapboxGlLayer
          map=@map
          _sourceId=this.sourceId
          cacheKey=@cacheKey
          cache=@cache
        )
        id=this.sourceId
      )
    }}
  </template>
}
