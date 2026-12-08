import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { array, hash } from '@ember/helper';

import { MaplibreGl } from '@prysmex-engineering/ember-mapbox-gl/maplibre';

import { dataUrl } from './lib/data.ts';

import type { GeoJSONSource, MapLayerMouseEvent } from 'maplibre-gl';

// Earthquakes from 12/22/15 to 1/21/16, from USGS' Earthquake hazards program.
// `cluster: true` makes the source group nearby points.
const earthquakes = {
  type: 'geojson',
  data: dataUrl('earthquakes.geojson'),
  cluster: true,
  clusterMaxZoom: 14, // Max zoom to cluster points on
  clusterRadius: 50, // Radius of each cluster when clustering points (defaults to 50)
} as const;

// Circles for clusters, coloured by step: blue under 100 points, yellow 100–750, pink over 750
const clusters = {
  id: 'clusters',
  type: 'circle',
  filter: ['has', 'point_count'],
  paint: {
    'circle-color': ['step', ['get', 'point_count'], '#51bbd6', 100, '#f1f075', 750, '#f28cb1'],
    'circle-radius': ['step', ['get', 'point_count'], 20, 100, 30, 750, 40],
  },
} as const;

const clusterCount = {
  id: 'cluster-count',
  type: 'symbol',
  filter: ['has', 'point_count'],
  layout: {
    'text-field': ['get', 'point_count_abbreviated'],
    'text-font': ['Noto Sans Bold'],
    'text-size': 12,
  },
} as const;

const unclusteredPoint = {
  id: 'unclustered-point',
  type: 'circle',
  filter: ['!', ['has', 'point_count']],
  paint: {
    'circle-color': '#11b4da',
    'circle-radius': 4,
    'circle-stroke-width': 1,
    'circle-stroke-color': '#fff',
  },
} as const;

export default class Cluster extends Component {
  @tracked quake?: { lngLat: [number, number]; mag: number; tsunami: string };

  // Zoom into a cluster on click
  zoomToCluster = async (event: MapLayerMouseEvent) => {
    const map = event.target;
    const [feature] = map.queryRenderedFeatures(event.point, { layers: ['clusters'] });
    const source = map.getSource<GeoJSONSource>(feature!.source)!;
    const zoom = await source.getClusterExpansionZoom(feature!.properties.cluster_id as number);
    map.easeTo({ center: (feature!.geometry as GeoJSON.Point).coordinates as [number, number], zoom });
  };

  // Show the magnitude and tsunami flag of an unclustered point
  showQuake = (event: MapLayerMouseEvent) => {
    const feature = event.features![0]!;
    const coordinates = (feature.geometry as GeoJSON.Point).coordinates.slice() as [number, number];
    // Ensure that if the map is zoomed out such that multiple copies of the feature are visible,
    // the popup appears over the copy being pointed to.
    while (Math.abs(event.lngLat.lng - coordinates[0]) > 180) {
      coordinates[0] += event.lngLat.lng > coordinates[0] ? 360 : -360;
    }
    this.quake = {
      lngLat: coordinates,
      mag: feature.properties.mag as number,
      tsunami: feature.properties.tsunami === 1 ? 'yes' : 'no',
    };
  };

  closePopup = () => (this.quake = undefined);
  pointer = (event: MapLayerMouseEvent) => (event.target.getCanvas().style.cursor = 'pointer');
  resetCursor = (event: MapLayerMouseEvent) => (event.target.getCanvas().style.cursor = '');

  <template>
    <MaplibreGl
      class="demo-map"
      @initOptions={{hash style="https://tiles.openfreemap.org/styles/dark" center=(array -103.5917 40.6699) zoom=3}}
      as |map|
    >
      <map.source @sourceId="earthquakes" @options={{earthquakes}} as |source|>
        <source.layer @layer={{clusters}} />
        <source.layer @layer={{clusterCount}} />
        <source.layer @layer={{unclusteredPoint}} />
      </map.source>

      {{map.on "click" this.zoomToCluster layerId="clusters"}}
      {{map.on "click" this.showQuake layerId="unclustered-point"}}
      {{map.on "mouseenter" this.pointer layerId="clusters"}}
      {{map.on "mouseleave" this.resetCursor layerId="clusters"}}

      {{#if this.quake}}
        <map.popup @lngLat={{this.quake.lngLat}} @onClose={{this.closePopup}}>
          magnitude: {{this.quake.mag}}<br />Was there a tsunami?: {{this.quake.tsunami}}
        </map.popup>
      {{/if}}
    </MaplibreGl>
  </template>
}
