import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { array, hash } from '@ember/helper';
import { registerDestructor } from '@ember/destroyable';

import { MaplibreGl } from '@prysmex-engineering/ember-mapbox-gl/maplibre';

import type Owner from '@ember/owner';

const radius = 20;

function pointOnCircle(angle: number) {
  return {
    type: 'Point',
    coordinates: [Math.cos(angle) * radius, Math.sin(angle) * radius],
  } as const;
}

const pointLayer = {
  id: 'point',
  type: 'circle',
  paint: { 'circle-radius': 10, 'circle-color': '#007cbf' },
} as const;

/**
 * The point is tracked state. Each animation frame sets it; the source sees new `data` in its
 * options and calls `setData`: no map calls in the component. The animation starts once the map
 * has drawn its first full frame (`idle`).
 */
export default class AnimatePoint extends Component {
  @tracked point = pointOnCircle(0);
  frame = 0;

  constructor(owner: Owner, args: object) {
    super(owner, args);
    registerDestructor(this, () => cancelAnimationFrame(this.frame));
  }

  animate = (timestamp: number) => {
    // Update the data to a new position based on the animation timestamp. The divisor in the
    // expression `timestamp / 1000` controls the animation speed.
    this.point = pointOnCircle(timestamp / 1000);
    this.frame = requestAnimationFrame(this.animate);
  };

  mapLoaded = (map: { once(event: 'idle', listener: () => void): unknown }) => {
    map.once('idle', () => (this.frame = requestAnimationFrame(this.animate)));
  };

  <template>
    <MaplibreGl class="demo-map" @initOptions={{hash center=(array 0 0) zoom=2}} @mapLoaded={{this.mapLoaded}} as |map|>
      <map.source @options={{hash type="geojson" data=this.point}} as |source|>
        <source.layer @layer={{pointLayer}} />
      </map.source>
    </MaplibreGl>
  </template>
}
