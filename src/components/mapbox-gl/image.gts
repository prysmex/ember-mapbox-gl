import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { waitForPromise } from '@ember/test-waiters';

import { consumeStyleEpoch, styleState } from '../../-private/style-state.ts';

import type { Map as MapboxMap } from 'mapbox-gl';

/** What `map.addImage()` takes: an image element, `ImageData`, an `ImageBitmap` or raw pixels. */
export type MapImageData =
  | HTMLImageElement
  | ImageBitmap
  | ImageData
  | { width: number; height: number; data: Uint8Array | Uint8ClampedArray };

export interface MapboxGlImageArgs {
  map: MapboxMap;
  cache?: boolean;
  /** The image's name in the style: what a layer's `icon-image` (or `fill-pattern`…) refers to. */
  imageId: string;
  /** Loaded with `map.loadImage()`. A change loads and swaps the image. */
  url?: string;
  /** The image itself, instead of `@url`. A change swaps it. */
  image?: MapImageData;
  /** `map.addImage()` options: `pixelRatio`, `sdf`, `stretchX`… Read when the image is added. */
  options?: Parameters<MapboxMap['addImage']>[2];
  /** Called each time the image has been added to the map. */
  onLoad?: () => void;
  /** Called when `@url` fails to load. */
  onError?: (error: unknown) => void;
}

export interface MapboxGlImageSignature {
  Args: MapboxGlImageArgs;
  Blocks: {
    /** Rendered once the image is on the map: put the layers that use it here. */
    default: [];
  };
}

type Loadable = {
  loadImage(
    url: string,
    callback?: (error?: unknown, image?: unknown) => void,
  ): unknown;
};

/**
 * `map.loadImage()` takes a callback in mapbox-gl and returns a promise of `{ data }` in
 * maplibre-gl 4+: support both.
 */
function loadImage(map: MapboxMap, url: string): Promise<MapImageData> {
  return new Promise((resolve, reject) => {
    const returned = (map as unknown as Loadable).loadImage(
      url,
      (error, image) => {
        if (error) {
          reject(
            error instanceof Error
              ? error
              : new Error(`could not load ${url}`, { cause: error }),
          );
        } else resolve(image as MapImageData);
      },
    );
    if (returned && typeof (returned as Promise<unknown>).then === 'function') {
      (returned as Promise<{ data: MapImageData }>).then(
        (response) => resolve(response.data),
        reject,
      );
    }
  });
}

/**
 * Adds an image to the map's style, for icons and patterns:
 *
 * ```gjs
 * <map.image @imageId="cat" @url="/cat.png">
 *   <map.source @options={{this.points}} as |source|>
 *     <source.layer @layer={{hash type="symbol" layout=(hash icon-image="cat")}} />
 *   </map.source>
 * </map.image>
 * ```
 *
 * The block renders once the image is on the map. The image is removed with the component
 * (kept on a map with `@cacheKey`), and added back after a new `@mapStyle`.
 */
export default class MapboxGlImageComponent extends Component<MapboxGlImageSignature> {
  @tracked isAdded = false;

  _map = this.args.map;
  _imageId = this.args.imageId;
  /** The `@url` or `@image` last asked for, and the image data it gave. */
  _requested: string | MapImageData | undefined;
  _data: MapImageData | undefined;
  _styleEpoch = 0;
  _destroyed = false;

  /** Runs in the template: when `@url`, `@image` or the style epoch change. */
  update = (url: string | undefined, image: MapImageData | undefined): void => {
    const map = this.args.map;
    const epoch = consumeStyleEpoch(map);
    if (styleState(map).loading) return;
    const newStyle = epoch !== this._styleEpoch;
    this._styleEpoch = epoch;

    const requested = image ?? url;
    if (requested === this._requested) {
      // Same image: after a new style, put the data we have back.
      if (newStyle && this._data) void waitForPromise(this.add(this._data));
      return;
    }
    this._requested = requested;
    if (requested === undefined) return;

    void waitForPromise(this.load(requested));
  };

  async load(requested: string | MapImageData): Promise<void> {
    let data: MapImageData;

    try {
      data =
        typeof requested === 'string'
          ? await loadImage(this.args.map, requested)
          : await Promise.resolve(requested); // after render: `isAdded` is set outside it
    } catch (error) {
      if (!this._destroyed && this._requested === requested) {
        this.args.onError?.(error);
      }
      return;
    }

    // Removed meanwhile, or another image was asked for.
    if (this._destroyed || this._requested !== requested) return;

    await this.add(data);
  }

  async add(data: MapImageData): Promise<void> {
    // Never during render: `isAdded` is read by the template.
    await Promise.resolve();
    if (this._destroyed) return;

    const map = this.args.map;
    this._data = data;
    if (map.hasImage(this._imageId)) map.removeImage(this._imageId);
    map.addImage(this._imageId, data, this.args.options);
    this.isAdded = true;
    this.args.onLoad?.();
  }

  willDestroy() {
    super.willDestroy();
    this._destroyed = true;

    if (this.args.cache) return;

    try {
      if (this._map.hasImage(this._imageId))
        this._map.removeImage(this._imageId);
    } catch {
      // the map was removed meanwhile
    }
  }

  <template>
    {{this.update @url @image}}
    {{#if this.isAdded}}
      {{yield}}
    {{/if}}
  </template>
}
