import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { array, hash } from '@ember/helper';

import { MaplibreGl } from '@prysmex-engineering/ember-mapbox-gl/maplibre';

import type { MapLayerMouseEvent } from 'maplibre-gl';

const places = {
  type: 'geojson',
  data: {
    type: 'FeatureCollection',
    features: [
      ['Make it Mount Pleasant', 'Make it Mount Pleasant is a handmade and vintage market and afternoon of live entertainment and kids activities. 12:00-6:00 p.m.', -77.038659, 38.931567],
      ['Mad Men Season Five Finale Watch Party', 'Head to Lounge 201 for a Mad Men Season Five Finale Watch Party, complete with 60s costume contest. 8:00-11:00 p.m.', -77.003168, 38.894651],
      ['Big Backyard Beach Bash and Wine Fest', 'EatBar is throwing a Big Backyard Beach Bash and Wine Fest on Saturday, serving up conch fritters, fish tacos and crab sliders. 12:00-3:00 p.m.', -77.090372, 38.881189],
      ['Ballston Arts & Crafts Market', 'The Ballston Arts & Crafts Market sets up shop next to the Ballston metro this Saturday for the first of five dates this summer. 10:00 a.m.-4:00 p.m.', -77.111561, 38.882342],
      ['Seersucker Bike Ride and Social', 'Feeling dandy? Get fancy, grab your bike, and take part in this year\'s Seersucker Social bike ride from Dandies and Quaintrelles. 10:00 a.m.', -77.052477, 38.943951],
      ['Capital Pride Parade', 'The annual Capital Pride Parade makes its way through Dupont this Saturday. 4:30 p.m. Free.', -77.043444, 38.909664],
      ['Muhsinah', 'Jazz-influenced hip hop artist Muhsinah plays the Black Cat this Saturday with Exit Clov and Gods\'illa. 9:00 p.m. $12.', -77.031706, 38.914581],
      ['A Downton Abbey dinner', 'Chef Nathan Anda of Red Hen invites you to a Downton Abbey-inspired dinner. 6:30 p.m. $150.', -77.020945, 38.878241],
    ].map(([title, description, lng, lat]) => ({
      type: 'Feature',
      properties: { title, description },
      geometry: { type: 'Point', coordinates: [lng, lat] },
    })),
  },
} as const;

const placesLayer = {
  id: 'places',
  type: 'circle',
  paint: {
    'circle-color': '#4264fb',
    'circle-radius': 8,
    'circle-stroke-width': 2,
    'circle-stroke-color': '#ffffff',
  },
} as const;

export default class PopupOnClick extends Component {
  @tracked selected?: { lngLat: [number, number]; title: string; description: string };

  // Show a popup at the clicked place, with its description
  showPopup = (event: MapLayerMouseEvent) => {
    const feature = event.features![0]!;
    const [lng, lat] = (feature.geometry as GeoJSON.Point).coordinates as [number, number];
    this.selected = { lngLat: [lng, lat], ...(feature.properties as { title: string; description: string }) };
  };

  closePopup = () => (this.selected = undefined);

  // Change the cursor to a pointer when the mouse is over the places layer
  pointer = (event: MapLayerMouseEvent) => (event.target.getCanvas().style.cursor = 'pointer');
  resetCursor = (event: MapLayerMouseEvent) => (event.target.getCanvas().style.cursor = '');

  <template>
    <MaplibreGl class="demo-map" @initOptions={{hash center=(array -77.04 38.907) zoom=11.15}} as |map|>
      <map.source @options={{places}} as |source|>
        <source.layer @layer={{placesLayer}} />
      </map.source>

      {{map.on "click" this.showPopup layerId="places"}}
      {{map.on "mouseenter" this.pointer layerId="places"}}
      {{map.on "mouseleave" this.resetCursor layerId="places"}}

      {{#if this.selected}}
        <map.popup @lngLat={{this.selected.lngLat}} @onClose={{this.closePopup}}>
          <strong>{{this.selected.title}}</strong>
          <p>{{this.selected.description}}</p>
        </map.popup>
      {{/if}}
    </MaplibreGl>
  </template>
}
