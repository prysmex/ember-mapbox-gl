import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { array, fn, hash } from '@ember/helper';
import { on } from '@ember/modifier';

import { HexagonLayer } from '@deck.gl/aggregation-layers';
import { ScatterplotLayer } from '@deck.gl/layers';
import { MapboxOverlay } from '@deck.gl/mapbox';
import { MaplibreGl } from '@prysmex-engineering/ember-mapbox-gl/maplibre';

import { dataUrl } from './lib/data.ts';

import type { PickingInfo } from '@deck.gl/core';
import type Owner from '@ember/owner';
import type { Map } from 'maplibre-gl';

interface Quake {
  position: [number, number];
  mag: number;
}

// Cool to hot: few and weak earthquakes in blue, many and strong ones in orange.
const COLORS: [number, number, number][] = [
  [40, 70, 160],
  [58, 110, 232],
  [120, 150, 245],
  [250, 220, 150],
  [245, 150, 70],
  [224, 78, 57],
];

type Mode = 'hexagons' | 'points';

/**
 * deck.gl on the map, through `MapboxOverlay`, which is a map control: `{{map.control}}` adds it
 * and removes it with its block. `interleaved: true` draws deck.gl's layers in the map's own
 * WebGL context, between the map's layers (`beforeId`): the labels stay on top of the hexagons.
 *
 * The deck.gl layers are a getter over tracked state, and `setLayers` hands them to the overlay
 * whenever they change: the template calls it with the getter, so Ember tracks what it read.
 */
export default class DeckglHexagons extends Component {
  overlay = new MapboxOverlay({
    interleaved: true,
    layers: [],
    getTooltip: ({ object }: PickingInfo) => {
      if (!object) return null;
      if ('mag' in object) return `Magnitude ${(object as Quake).mag}`;
      const cell = object as { count?: number; points?: unknown[]; colorValue: number };
      return `${cell.count ?? cell.points?.length} earthquakes\nstrongest: M${cell.colorValue.toFixed(1)}`;
    },
  });

  @tracked quakes: Quake[] = [];
  @tracked mode: Mode = 'hexagons';
  @tracked radiusKm = 60;
  @tracked elevationScale = 70;
  @tracked labelLayerId?: string;

  constructor(owner: Owner, args: object) {
    super(owner, args);
    void this.load();
  }

  async load() {
    const response = await fetch(dataUrl('earthquakes.geojson'));
    const geojson = (await response.json()) as {
      features: { geometry: { coordinates: [number, number] }; properties: { mag: number } }[];
    };
    this.quakes = geojson.features.map((f) => ({ position: f.geometry.coordinates, mag: f.properties.mag }));
  }

  get layers() {
    const beforeId = this.labelLayerId;
    if (this.mode === 'points') {
      return [
        new ScatterplotLayer<Quake>({
          id: 'quakes',
          beforeId,
          data: this.quakes,
          getPosition: (d) => d.position,
          getRadius: (d) => Math.pow(2, d.mag) * 900,
          radiusMinPixels: 1.5,
          getFillColor: (d) => COLORS[Math.min(5, Math.max(0, Math.floor(d.mag)))]!,
          opacity: 0.75,
          stroked: false,
          pickable: true,
        }),
      ];
    }
    return [
      new HexagonLayer<Quake>({
        id: 'quake-hexagons',
        beforeId,
        data: this.quakes,
        getPosition: (d) => d.position,
        radius: this.radiusKm * 1000,
        extruded: true,
        elevationScale: this.quakes.length ? this.elevationScale : 0,
        // The tallest cell, before `elevationScale`, in meters: continental-scale columns.
        elevationRange: [0, 25000],
        coverage: 0.88,
        upperPercentile: 99,
        // Colour by the strongest earthquake in the cell, height by how many there are.
        getColorWeight: (d) => d.mag,
        colorAggregation: 'MAX',
        colorDomain: [1, 6],
        colorRange: COLORS,
        getElevationWeight: () => 1,
        elevationAggregation: 'SUM',
        material: { ambient: 0.6, diffuse: 0.6, shininess: 40 },
        pickable: true,
        autoHighlight: true,
        highlightColor: [255, 255, 255, 120],
        // Grow from the ground when the data arrives or the scale changes.
        transitions: { elevationScale: 1200 },
      }),
    ];
  }

  /** Called from the template with `this.layers`: runs again when anything they read changes. */
  setLayers = (layers: unknown[]) => {
    this.overlay.setProps({ layers: layers as never });
  };

  mapLoaded = (map: Map) => {
    this.labelLayerId = map.getStyle().layers.find((l) => l.type === 'symbol')?.id;
  };

  setMode = (mode: Mode) => (this.mode = mode);
  setRadius = (event: Event) => (this.radiusKm = Number((event.target as HTMLInputElement).value));
  setElevation = (event: Event) => (this.elevationScale = Number((event.target as HTMLInputElement).value));

  <template>
    <MaplibreGl
      class="demo-map"
      @initOptions={{hash
        style="https://tiles.openfreemap.org/styles/dark"
        center=(array -150 52)
        zoom=2.6
        pitch=50
        bearing=12
      }}
      @mapLoaded={{this.mapLoaded}}
      as |map|
    >
      {{map.control this.overlay "top-right"}}
      {{this.setLayers this.layers}}

      <div class="demo-panel">
        <button type="button" class="demo-toggle {{if (eq this.mode 'hexagons') 'active'}}" {{on "click" (fn this.setMode "hexagons")}}>3D hexagons</button>
        <button type="button" class="demo-toggle {{if (eq this.mode 'points') 'active'}}" {{on "click" (fn this.setMode "points")}}>Points</button>
        {{#if (eq this.mode "hexagons")}}
          <label>Radius <input type="range" min="20" max="250" step="10" value={{this.radiusKm}} {{on "input" this.setRadius}} /> {{this.radiusKm}} km</label>
          <label>Height <input type="range" min="0" max="120" step="5" value={{this.elevationScale}} {{on "input" this.setElevation}} /></label>
        {{/if}}
      </div>
      <div class="demo-panel demo-panel--bottom">
        {{this.quakes.length}} earthquakes, aggregated on the GPU by deck.gl — hover a cell
      </div>
    </MaplibreGl>
  </template>
}

function eq(a: unknown, b: unknown) {
  return a === b;
}
