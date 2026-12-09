import { tracked } from '@glimmer/tracking';
import Service from '@ember/service';

import type { Map as MapboxMap } from 'mapbox-gl';

/**
 * The maps rendered with an `@id`, by id, for code outside the map's block:
 *
 * ```js
 * @service mapboxGlMaps;
 *
 * get map() {
 *   return this.mapboxGlMaps.get('main'); // undefined until <MapboxGl @id="main"> has loaded
 * }
 * ```
 *
 * `get()` is autotracked: a getter that reads it updates when the map loads or goes away.
 */
export default class MapboxGlMapsService extends Service {
  @tracked _maps: ReadonlyMap<string, MapboxMap> = new Map();

  /** The map rendered with this `@id`, once it has loaded. */
  get(id: string): MapboxMap | undefined {
    return this._maps.get(id);
  }

  register(id: string, map: MapboxMap): void {
    if (this._maps.get(id) === map) return;
    const maps = new Map(this._maps);
    maps.set(id, map);
    this._maps = maps;
  }

  /** Removes the id only if it still points to this map (another one may have taken it over). */
  unregister(id: string, map: MapboxMap): void {
    if (this._maps.get(id) !== map) return;
    const maps = new Map(this._maps);
    maps.delete(id);
    this._maps = maps;
  }
}
