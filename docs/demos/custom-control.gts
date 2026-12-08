import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { array, hash } from '@ember/helper';
import { on } from '@ember/modifier';

import { MaplibreGl } from '@prysmex-engineering/ember-mapbox-gl/maplibre';
import { NavigationControl } from 'maplibre-gl';

import type { IControl, Map } from 'maplibre-gl';

/**
 * A control is any object with `onAdd(map)` returning its element, and `onRemove()`. This one
 * shows the zoom level and resets the view when clicked.
 */
class ZoomControl implements IControl {
  map?: Map;
  container = document.createElement('div');

  onAdd(map: Map) {
    this.map = map;
    this.container.className = 'maplibregl-ctrl maplibregl-ctrl-group zoom-control';
    this.container.innerHTML = '<button type="button" title="Reset view"></button>';
    this.container.onclick = () => map.easeTo({ center: [-74.5, 40], zoom: 9, bearing: 0, pitch: 0 });
    map.on('zoom', this.update);
    this.update();
    return this.container;
  }

  onRemove() {
    this.map?.off('zoom', this.update);
    this.container.remove();
    this.map = undefined;
  }

  update = () => {
    this.container.querySelector('button')!.textContent = `z${this.map!.getZoom().toFixed(1)}`;
  };
}

export default class CustomControl extends Component {
  navigation = new NavigationControl({ visualizePitch: true });
  zoom = new ZoomControl();

  @tracked showZoom = true;

  toggle = () => (this.showZoom = !this.showZoom);

  <template>
    <MaplibreGl class="demo-map" @initOptions={{hash center=(array -74.5 40) zoom=9}} as |map|>
      {{map.control this.navigation "top-right"}}
      {{#if this.showZoom}}
        {{! removed from the map when this block goes away }}
        {{map.control this.zoom "top-left"}}
      {{/if}}
      <div class="demo-panel demo-panel--bottom">
        <label><input type="checkbox" checked={{this.showZoom}} {{on "change" this.toggle}} /> zoom control</label>
      </div>
    </MaplibreGl>
  </template>
}
