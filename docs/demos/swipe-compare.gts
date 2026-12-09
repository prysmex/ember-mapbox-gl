import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { fn, hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { htmlSafe } from '@ember/template';

import { MaplibreGl } from '@prysmex-engineering/ember-mapbox-gl/maplibre';

import type { Map, MapLibreEvent } from 'maplibre-gl';

type Side = 'day' | 'night';

/**
 * Where to insert 3D buildings: above every road and area (the last non-symbol layer) and under
 * the labels. Some styles put a few labels early in the stack, so the first label layer isn't it.
 */
function aboveRoads(map: Map): string | undefined {
  const layers = map.getStyle().layers;
  const last = layers.findLastIndex((layer) => layer.type !== 'symbol');
  return layers[last + 1]?.id;
}

const nightBuildings = {
  id: 'night-buildings',
  source: 'openmaptiles',
  'source-layer': 'building',
  type: 'fill-extrusion',
  minzoom: 13,
  paint: {
    'fill-extrusion-color': ['interpolate', ['linear'], ['get', 'render_height'], 0, '#1b2a5a', 100, '#3a6ee8', 250, '#ffb35c'],
    'fill-extrusion-height': ['get', 'render_height'],
    'fill-extrusion-base': ['get', 'render_min_height'],
    'fill-extrusion-opacity': 0.9,
  },
} as const;

const dayBuildings = {
  ...nightBuildings,
  id: 'day-buildings',
  paint: { ...nightBuildings.paint, 'fill-extrusion-color': '#e7e1d6' },
} as const;

/**
 * Two maps, one camera. The camera is tracked state that both maps read (`@center`, `@zoom`,
 * `@bearing`, `@pitch`), and the map under your pointer writes it back on every `move`. A map
 * already showing the camera it's given doesn't move again, so there is no feedback loop.
 *
 * The night map sits on top, clipped to the right of the divider: the part you see is the part
 * you touch.
 */
export default class SwipeCompare extends Component {
  @tracked center: [number, number] = [-74.0105, 40.7075];
  @tracked zoom = 15.3;
  @tracked bearing = -42;
  @tracked pitch = 58;
  @tracked divider = 50;
  @tracked labels: Partial<Record<Side, string>> = {};
  active: Side = 'day';

  get clip() {
    return htmlSafe(`clip-path: inset(0 0 0 ${this.divider}%)`);
  }

  get dividerStyle() {
    return htmlSafe(`left: ${this.divider}%`);
  }

  activate = (side: Side) => (this.active = side);

  moved = (side: Side, event: MapLibreEvent) => {
    if (side !== this.active) return; // the other map following: not a new camera
    const map = event.target as Map;
    const { lng, lat } = map.getCenter();
    this.center = [lng, lat];
    this.zoom = map.getZoom();
    this.bearing = map.getBearing();
    this.pitch = map.getPitch();
  };

  mapLoaded = (side: Side, map: Map) => {
    for (const id of ['building-3d', 'building']) {
      if (map.getLayer(id)) map.setLayoutProperty(id, 'visibility', 'none');
    }
    this.labels = { ...this.labels, [side]: aboveRoads(map) };
  };

  grab = (event: PointerEvent) => {
    (event.currentTarget as HTMLElement).setPointerCapture(event.pointerId);
  };

  slide = (event: PointerEvent) => {
    const handle = event.currentTarget as HTMLElement;
    if (!handle.hasPointerCapture(event.pointerId)) return;
    const box = handle.parentElement!.getBoundingClientRect();
    this.divider = Math.min(98, Math.max(2, ((event.clientX - box.left) / box.width) * 100));
  };

  <template>
    <div class="demo-compare">
      <MaplibreGl
        class="demo-map demo-compare__map"
        @initOptions={{hash style="https://tiles.openfreemap.org/styles/liberty"}}
        @center={{this.center}}
        @zoom={{this.zoom}}
        @bearing={{this.bearing}}
        @pitch={{this.pitch}}
        @mapLoaded={{fn this.mapLoaded "day"}}
        {{on "pointerenter" (fn this.activate "day")}}
        {{on "pointerdown" (fn this.activate "day")}}
        as |map|
      >
        {{map.on "move" (fn this.moved "day")}}
        {{#if this.labels.day}}
          <map.layer @layer={{dayBuildings}} @before={{this.labels.day}} />
        {{/if}}
      </MaplibreGl>

      <MaplibreGl
        class="demo-map demo-compare__map"
        style={{this.clip}}
        @initOptions={{hash style="https://tiles.openfreemap.org/styles/dark"}}
        @center={{this.center}}
        @zoom={{this.zoom}}
        @bearing={{this.bearing}}
        @pitch={{this.pitch}}
        @mapLoaded={{fn this.mapLoaded "night"}}
        {{on "pointerenter" (fn this.activate "night")}}
        {{on "pointerdown" (fn this.activate "night")}}
        as |map|
      >
        {{map.on "move" (fn this.moved "night")}}
        {{#if this.labels.night}}
          <map.layer @layer={{nightBuildings}} @before={{this.labels.night}} />
        {{/if}}
      </MaplibreGl>

      <div
        class="demo-compare__divider"
        style={{this.dividerStyle}}
        role="slider"
        aria-label="Divider"
        aria-valuenow={{this.divider}}
        {{on "pointerdown" this.grab}}
        {{on "pointermove" this.slide}}
      ><span></span></div>
      <span class="demo-compare__tag demo-compare__tag--left">Liberty</span>
      <span class="demo-compare__tag demo-compare__tag--right">Dark</span>
    </div>
  </template>
}
