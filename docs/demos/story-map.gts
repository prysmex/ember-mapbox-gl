import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { fn, hash } from '@ember/helper';
import { on } from '@ember/modifier';

import { MaplibreGl } from '@prysmex-engineering/ember-mapbox-gl/maplibre';

interface Chapter {
  title: string;
  text: string;
  center: [number, number];
  zoom: number;
  pitch: number;
  bearing: number;
}

const CHAPTERS: Chapter[] = [
  {
    title: 'Volcanoes of the world',
    text: 'Scroll this panel. Each chapter is a camera: the map flies to it, in 3D, over open elevation data.',
    center: [-30, 25],
    zoom: 1.9,
    pitch: 0,
    bearing: 0,
  },
  {
    title: 'Mount Fuji, Japan',
    text: "3,776 m. Japan's highest peak is a stratovolcano that last erupted in 1707.",
    center: [138.7274, 35.3606],
    zoom: 10.6,
    pitch: 64,
    bearing: -20,
  },
  {
    title: 'Popocatépetl, Mexico',
    text: 'About 5,400 m, some 70 km from Mexico City, and one of the most active volcanoes in the country.',
    center: [-98.6224, 19.0225],
    zoom: 10.5,
    pitch: 62,
    bearing: 40,
  },
  {
    title: 'Mount Etna, Italy',
    text: 'One of the most active volcanoes on Earth. Its height, about 3,300 m, changes with its eruptions.',
    center: [14.9934, 37.751],
    zoom: 10.5,
    pitch: 60,
    bearing: 160,
  },
  {
    title: 'Kilimanjaro, Tanzania',
    text: "5,895 m. Africa's highest mountain is a dormant volcano with three cones.",
    center: [37.3556, -3.0674],
    zoom: 10.3,
    pitch: 63,
    bearing: -60,
  },
  {
    title: 'Mount St. Helens, USA',
    text: 'The 1980 eruption took about 400 m off its summit; the crater opens to the north, toward the camera.',
    center: [-122.1944, 46.1914],
    zoom: 11.4,
    pitch: 58,
    bearing: 180,
  },
  {
    title: 'Teide, Spain',
    text: '3,715 m on Tenerife, in the Canary Islands: the highest point in Spain.',
    center: [-16.6425, 28.2724],
    zoom: 10.6,
    pitch: 60,
    bearing: 30,
  },
];

const volcanoes = {
  type: 'geojson',
  data: {
    type: 'FeatureCollection',
    features: CHAPTERS.slice(1).map((c) => ({
      type: 'Feature',
      properties: { title: c.title.split(',')[0] },
      geometry: { type: 'Point', coordinates: c.center },
    })),
  },
} as const;

const dem = {
  tiles: ['https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{z}/{x}/{y}.png'],
  encoding: 'terrarium',
  tileSize: 256,
  maxzoom: 14,
  attribution: 'Terrain: <a href="https://registry.opendata.aws/terrain-tiles/">AWS Terrain Tiles</a>',
} as const;
const hillshadeSource = { type: 'raster-dem', ...dem } as const;
const hillshade = {
  id: 'story-hillshade',
  type: 'hillshade',
  paint: { 'hillshade-shadow-color': '#3d2f22', 'hillshade-exaggeration': 0.5 },
} as const;
const terrain = { exaggeration: 1.3 } as const;
const sky = {
  'sky-color': '#88b6ff',
  'horizon-color': '#f0f4ff',
  'fog-color': '#e4ecf8',
  'horizon-fog-blend': 0.8,
  'fog-ground-blend': 0.2,
  'atmosphere-blend': ['interpolate', ['linear'], ['zoom'], 0, 1, 5, 1, 7, 0],
};
const globe = { type: 'globe' } as const;

/**
 * A story map with no map code: the active chapter is tracked state, and the camera arguments
 * read it. `@cameraTransition="fly"` turns every change into a flight. Scrolling the panel picks
 * the chapter whose card crosses the upper third of the panel.
 */
export default class StoryMap extends Component {
  chapters = CHAPTERS;
  @tracked active = 0;

  get chapter() {
    return CHAPTERS[this.active]!;
  }

  // The active volcano grows and turns orange: a paint that reads the active chapter.
  get volcanoLayer() {
    return {
      id: 'story-volcanoes',
      type: 'circle',
      paint: {
        'circle-radius': ['case', ['==', ['get', 'title'], this.chapter.title.split(',')[0]!], 9, 5],
        'circle-color': ['case', ['==', ['get', 'title'], this.chapter.title.split(',')[0]!], '#e04e39', '#3a6ee8'],
        'circle-stroke-color': '#fff',
        'circle-stroke-width': 2,
      },
    } as const;
  }

  scrolled = (event: Event) => {
    const panel = event.currentTarget as HTMLElement;
    const line = panel.scrollTop + panel.clientHeight / 3;
    const cards = [...panel.querySelectorAll<HTMLElement>('[data-chapter]')];
    let active = 0;
    for (const card of cards) if (card.offsetTop <= line) active = Number(card.dataset.chapter);
    if (active !== this.active) this.active = active;
  };

  goTo = (index: number, event: Event) => {
    (event.currentTarget as HTMLElement).scrollIntoView({ behavior: 'smooth', block: 'start' });
    this.active = index;
  };

  <template>
    <MaplibreGl
      class="demo-map"
      @initOptions={{hash style="https://tiles.openfreemap.org/styles/liberty" maxPitch=85}}
      @center={{this.chapter.center}}
      @zoom={{this.chapter.zoom}}
      @pitch={{this.chapter.pitch}}
      @bearing={{this.chapter.bearing}}
      @cameraTransition="fly"
      @projection={{globe}}
      @sky={{sky}}
      as |map|
    >
      {{map.terrain dem terrain sourceId="story-dem"}}
      <map.source @sourceId="story-hillshade-dem" @options={{hillshadeSource}} as |source|>
        <source.layer @layer={{hillshade}} />
      </map.source>
      <map.source @options={{volcanoes}} as |source|>
        <source.layer @layer={{this.volcanoLayer}} />
      </map.source>

      <div class="demo-story" {{on "scroll" this.scrolled}}>
        {{#each this.chapters as |chapter index|}}
          {{! template-lint-disable no-invalid-interactive }}
          <section
            class="demo-story__chapter {{if (eq index this.active) 'is-active'}}"
            data-chapter={{index}}
            {{on "click" (fn this.goTo index)}}
          >
            <h3>{{chapter.title}}</h3>
            <p>{{chapter.text}}</p>
          </section>
        {{/each}}
        <div class="demo-story__end"></div>
      </div>
    </MaplibreGl>
  </template>
}

function eq(a: unknown, b: unknown) {
  return a === b;
}
