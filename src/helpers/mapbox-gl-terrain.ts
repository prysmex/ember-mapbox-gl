import Helper from '@ember/component/helper';
import { guidFor } from '@ember/object/internals';

import { consumeStyleEpoch, styleState } from '../-private/style-state.ts';

import type { Map as MapboxMap } from 'mapbox-gl';
import type {
  RasterDEMSourceSpecification,
  TerrainSpecification,
} from 'mapbox-gl';

export interface MapboxGlTerrainSignature {
  Args: {
    Positional: [
      Partial<RasterDEMSourceSpecification>?,
      Partial<TerrainSpecification>?,
    ];
    Named: { map: MapboxMap; sourceId?: string };
  };
  Return: void;
}

/**
 * Helper to add and manage terrain on a Mapbox map instance.
 *
 * This helper allows the addition of a raster DEM source and configuration
 * of terrain settings on a provided MapboxMap instance. It ensures proper
 * cleanup of resources when the helper is destroyed.
 *
 * @class MapboxGlTerrainHelper
 *
 * Positional arguments:
 * @argument {Partial<RasterDEMSourceSpecification>} [sourceSpec] - The source specification for the raster DEM. Optional.
 * @argument {Partial<TerrainSpecification>} [terrainSpec] - The terrain specification. Optional.
 *
 * Named arguments:
 * @argument {MapboxMap} map - The MapboxMap instance where terrain is added.
 * @argument {string} [sourceId] - Optional identifier for the terrain source. Defaults to a unique identifier.
 */
const MAPBOX_TERRAIN_DEM_URL = 'mapbox://mapbox.mapbox-terrain-dem-v1';

export default class MapboxGlTerrain extends Helper<MapboxGlTerrainSignature> {
  private sourceId: string = guidFor(this);
  private map?: MapboxMap;

  compute(
    [
      sourceSpec,
      terrainSpec,
    ]: MapboxGlTerrainSignature['Args']['Positional'] = [],
    { map, sourceId }: MapboxGlTerrainSignature['Args']['Named'],
  ) {
    // Runs again after a new `@mapStyle` loads, which drops the terrain and its source.
    consumeStyleEpoch(map);
    if (styleState(map).loading) return;

    // Use provided sourceId or default to a unique identifier
    this.sourceId = sourceId ?? this.sourceId;
    this.map = map;

    // Defaults first, so a given `url`, `tiles` or `tileSize` wins (MapLibre has no mapbox://
    // URLs, so it needs its own DEM source). Before 4.1 the defaults overrode them.
    const sourceSpecification: RasterDEMSourceSpecification = {
      ...(sourceSpec?.tiles ? {} : { url: MAPBOX_TERRAIN_DEM_URL }),
      tileSize: 512,
      ...sourceSpec,
      type: 'raster-dem',
    };

    const terrainSpecification: TerrainSpecification = {
      ...terrainSpec,
      source: this.sourceId,
    };

    this.addTerrain(sourceSpecification, terrainSpecification);
  }

  private addTerrain(
    sourceSpecification: RasterDEMSourceSpecification,
    terrainSpecification: TerrainSpecification,
  ) {
    if (!this.map) {
      return;
    }

    // Add source to the map if it doesn't already exist
    if (!this.map.getSource(this.sourceId)) {
      this.map.addSource(this.sourceId, sourceSpecification);
    }

    // Set terrain on the map
    this.map.setTerrain(terrainSpecification);
  }

  willDestroy() {
    super.willDestroy();

    // Clean up source and terrain when the helper is destroyed
    if (this.map) {
      if (this.map.getTerrain()) {
        this.map.setTerrain(null);
      }

      this.map.removeSource(this.sourceId);
    }
  }
}
