import { tracked } from '@glimmer/tracking';
import { hash } from '@ember/helper';
import {
  clearRender,
  render,
  settled,
  waitFor,
  waitUntil,
} from '@ember/test-helpers';
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';

import MaplibreGl from '#src/maplibre.gts';
import { setupMapLoadWaiting } from '#src/test-support.ts';

import { forEachLibrary, setupLibrary } from '../../helpers/libraries.js';

// The 4.2 arguments: camera, settings, style, @before, source url/tiles, map.image, @id.
// The first test pins that a map without them does exactly what it did before.

const PNG_1PX =
  'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGP4z8DwHwAFAAH/iZk9HQAAAABJRU5ErkJggg==';
const PNG_2PX =
  'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAIAAAACCAYAAABytg0kAAAAEElEQVR4nGNgYPj/H4KhDAA/0gf5tBJPzQAAAABJRU5ErkJggg==';

/** An inline style both libraries load without network: one background layer. */
const style = (color) => ({
  version: 8,
  sources: {},
  layers: [
    {
      id: 'background',
      type: 'background',
      paint: { 'background-color': color },
    },
  ],
});

const pointsData = (lng) => ({
  type: 'FeatureCollection',
  features: [
    {
      type: 'Feature',
      properties: {},
      geometry: { type: 'Point', coordinates: [lng, 0] },
    },
  ],
});

/** Counts calls to the map's methods (and still calls them). */
function spy(map, names) {
  const calls = Object.fromEntries(names.map((name) => [name, 0]));
  for (const name of names) {
    const original = map[name];
    map[name] = function (...args) {
      calls[name]++;
      return original.apply(this, args);
    };
  }
  return calls;
}

const layerOrder = (map) => map.getStyle().layers.map((layer) => layer.id);

class State {
  @tracked data = pointsData(0);
  @tracked color = '#ff0000';
  @tracked center = [0, 0];
  @tracked zoom = 2;
  @tracked bearing;
  @tracked pitch;
  @tracked transition;
  @tracked minZoom;
  @tracked maxZoom;
  @tracked maxBounds;
  @tracked cursor;
  @tracked mapStyle;
  @tracked before;
  @tracked tiles = ['/tiles-a/{z}/{x}/{y}.png'];
  @tracked tileSize = 256;
  @tracked imageUrl = PNG_1PX;
  @tracked show = true;
}

forEachLibrary(
  'Integration | Component | map arguments',
  function (hooks, lib) {
    setupRenderingTest(hooks);
    setupLibrary(hooks, lib);

    const MapboxGl = lib.Component;

    test('without the new arguments a map does what it did before: no camera, style, move or settings calls', async function (assert) {
      const state = new State();
      let calls;
      const watched = [
        'jumpTo',
        'easeTo',
        'flyTo',
        'setStyle',
        'moveLayer',
        'setMinZoom',
        'setMaxZoom',
        'setMaxBounds',
        'addSource',
        'addLayer',
        'setPaintProperty',
        'setLayoutProperty',
      ];
      // Before the components render, so their first adds are counted too.
      const mapLoaded = (map) => (calls = spy(map, watched));
      const layer = { type: 'circle', paint: { 'circle-radius': 4 } };

      await render(
        <template>
          <MapboxGl @mapLoaded={{mapLoaded}} as |map|>
            <map.source
              @options={{hash type="geojson" data=state.data}}
              as |source|
            >
              <source.layer @layer={{layer}} />
            </map.source>
            <div id="loaded-sigil"></div>
          </MapboxGl>
        </template>,
      );
      await waitFor('#loaded-sigil', { timeout: 30000 });

      const first = { ...calls };
      assert.strictEqual(first.addSource, 1, 'the source is added once');
      assert.strictEqual(first.addLayer, 1, 'the layer is added once');

      state.data = pointsData(10);
      await settled();

      assert.deepEqual(calls, first, 'new data: only setData, nothing else');
      for (const name of [
        'jumpTo',
        'easeTo',
        'flyTo',
        'setStyle',
        'moveLayer',
        'setMinZoom',
        'setMaxZoom',
        'setMaxBounds',
      ]) {
        assert.strictEqual(calls[name], 0, `${name} is never called`);
      }
    });

    test('changing only a camera argument moves the map and touches nothing else', async function (assert) {
      const state = new State();
      let map;
      let calls;
      const mapLoaded = (m) => {
        map = m;
        calls = spy(m, [
          'jumpTo',
          'addSource',
          'addLayer',
          'setPaintProperty',
          'setLayoutProperty',
          'setData',
        ]);
      };
      const layer = { type: 'circle', paint: { 'circle-radius': 4 } };

      await render(
        <template>
          <MapboxGl @zoom={{state.zoom}} @mapLoaded={{mapLoaded}} as |m|>
            <m.source
              @options={{hash type="geojson" data=state.data}}
              as |source|
            >
              <source.layer @layer={{layer}} />
            </m.source>
            <div id="loaded-sigil"></div>
          </MapboxGl>
        </template>,
      );
      await waitFor('#loaded-sigil', { timeout: 30000 });

      const before = { ...calls };
      state.zoom = 5;
      await settled();

      assert.strictEqual(map.getZoom(), 5);
      assert.deepEqual(
        calls,
        { ...before, jumpTo: before.jumpTo + 1 },
        'one jumpTo, no source or layer call',
      );
    });

    test('@center, @zoom, @bearing and @pitch win over @initOptions and move the map when they change', async function (assert) {
      const state = new State();
      state.bearing = 10;
      state.pitch = 20;
      let map;
      const mapLoaded = (m) => (map = m);
      const initOptions = { center: [50, 50], zoom: 9, bearing: 0, pitch: 0 };

      await render(
        <template>
          <MapboxGl
            @initOptions={{initOptions}}
            @center={{state.center}}
            @zoom={{state.zoom}}
            @bearing={{state.bearing}}
            @pitch={{state.pitch}}
            @mapLoaded={{mapLoaded}}
          >
            <div id="loaded-sigil"></div>
          </MapboxGl>
        </template>,
      );
      await waitFor('#loaded-sigil', { timeout: 30000 });

      assert.deepEqual(map.getCenter().toArray(), [0, 0], 'created at @center');
      assert.strictEqual(map.getZoom(), 2, 'created at @zoom');
      assert.strictEqual(map.getBearing(), 10, 'created at @bearing');
      assert.strictEqual(map.getPitch(), 20, 'created at @pitch');

      state.center = { lng: 10, lat: 5 };
      state.zoom = 4;
      state.bearing = 30;
      state.pitch = 40;
      await settled();

      const center = map.getCenter();
      assert.strictEqual(Math.round(center.lng), 10);
      assert.strictEqual(Math.round(center.lat), 5);
      assert.strictEqual(map.getZoom(), 4);
      assert.strictEqual(map.getBearing(), 30);
      assert.strictEqual(map.getPitch(), 40);
    });

    test('a camera argument the map already shows does not move it again', async function (assert) {
      const state = new State();
      let map;
      const mapLoaded = (m) => (map = m);

      await render(
        <template>
          <MapboxGl @zoom={{state.zoom}} @mapLoaded={{mapLoaded}}>
            <div id="loaded-sigil"></div>
          </MapboxGl>
        </template>,
      );
      await waitFor('#loaded-sigil', { timeout: 30000 });

      // The user zooms; the app copies the zoom back into its state (e.g. on `moveend`).
      map.setZoom(6);
      const calls = spy(map, ['jumpTo', 'easeTo', 'flyTo']);
      state.zoom = 6;
      await settled();

      assert.deepEqual(calls, { jumpTo: 0, easeTo: 0, flyTo: 0 }, 'no move');
      assert.strictEqual(map.getZoom(), 6);
    });

    test('@cameraTransition picks easeTo or flyTo', async function (assert) {
      const state = new State();
      state.transition = 'ease';
      let map;
      const mapLoaded = (m) => (map = m);

      await render(
        <template>
          <MapboxGl
            @zoom={{state.zoom}}
            @cameraTransition={{state.transition}}
            @mapLoaded={{mapLoaded}}
          >
            <div id="loaded-sigil"></div>
          </MapboxGl>
        </template>,
      );
      await waitFor('#loaded-sigil', { timeout: 30000 });

      const calls = spy(map, ['easeTo', 'flyTo']);
      state.zoom = 3;
      await settled();
      assert.strictEqual(calls.easeTo, 1, "'ease' uses easeTo");

      map.stop();
      state.transition = 'fly';
      state.zoom = 4;
      await settled();
      assert.strictEqual(calls.flyTo, 1, "'fly' uses flyTo");
      map.stop();
    });

    test('a map reused through @cacheKey keeps the camera it was left with', async function (assert) {
      const state = new State();
      const loaded = [];
      const mapLoaded = (m) => loaded.push(m);
      const mapCache = this.owner.lookup('service:map-cache');

      await render(
        <template>
          {{#if state.show}}
            <MapboxGl
              @cacheKey="camera-cache"
              @zoom={{state.zoom}}
              @mapLoaded={{mapLoaded}}
            >
              <div id="loaded-sigil"></div>
            </MapboxGl>
          {{/if}}
        </template>,
      );
      await waitFor('#loaded-sigil', { timeout: 30000 });

      const map = loaded[0];
      const remove = map.remove.bind(map);
      map.setZoom(7);

      state.show = false;
      await settled();
      state.show = true;
      await settled();
      await waitFor('#loaded-sigil', { timeout: 30000 });

      assert.strictEqual(
        map.getZoom(),
        7,
        'shown as it was left, not at @zoom',
      );

      state.zoom = 3;
      await settled();
      assert.strictEqual(map.getZoom(), 3, 'a later change moves it');

      await clearRender();
      mapCache.deleteMap('camera-cache');
      remove();
    });

    test('@minZoom, @maxZoom, @maxBounds and @cursor are applied and follow changes', async function (assert) {
      const state = new State();
      state.minZoom = 1;
      state.maxZoom = 10;
      state.maxBounds = [
        [-20, -20],
        [20, 20],
      ];
      state.cursor = 'pointer';
      let map;
      const mapLoaded = (m) => (map = m);

      await render(
        <template>
          <MapboxGl
            @minZoom={{state.minZoom}}
            @maxZoom={{state.maxZoom}}
            @maxBounds={{state.maxBounds}}
            @cursor={{state.cursor}}
            @mapLoaded={{mapLoaded}}
          >
            <div id="loaded-sigil"></div>
          </MapboxGl>
        </template>,
      );
      await waitFor('#loaded-sigil', { timeout: 30000 });

      assert.strictEqual(map.getMinZoom(), 1);
      assert.strictEqual(map.getMaxZoom(), 10);
      assert.deepEqual(map.getMaxBounds().toArray(), [
        [-20, -20],
        [20, 20],
      ]);
      assert.strictEqual(map.getCanvas().style.cursor, 'pointer');

      state.minZoom = 2;
      state.maxZoom = 12;
      state.maxBounds = undefined;
      state.cursor = undefined;
      await settled();

      assert.strictEqual(map.getMinZoom(), 2);
      assert.strictEqual(map.getMaxZoom(), 12);
      assert.strictEqual(map.getMaxBounds(), null, 'left out: no bounds');
      assert.strictEqual(
        map.getCanvas().style.cursor,
        '',
        'left out: no cursor',
      );
    });

    test('@light, @projection and the library-only @fog / @sky', async function (assert) {
      let map;
      const mapLoaded = (m) => (map = m);
      const warnings = [];
      const warn = console.warn;
      console.warn = (message) => warnings.push(message);

      const light = { anchor: 'map', intensity: 0.3 };
      const mapbox = lib.name === 'mapbox-gl';
      const projection = mapbox ? 'globe' : { type: 'globe' };
      const fog = { range: [1, 10] };
      const sky = { 'sky-color': '#123456' };

      try {
        await render(
          <template>
            <MapboxGl
              @light={{light}}
              @projection={{projection}}
              @fog={{fog}}
              @sky={{sky}}
              @mapLoaded={{mapLoaded}}
            >
              <div id="loaded-sigil"></div>
            </MapboxGl>
          </template>,
        );
        await waitFor('#loaded-sigil', { timeout: 30000 });
      } finally {
        console.warn = warn;
      }

      assert.strictEqual(map.getLight().intensity, 0.3, '@light');

      if (mapbox) {
        assert.strictEqual(map.getProjection().name, 'globe', '@projection');
        assert.deepEqual(map.getFog().range, [1, 10], '@fog');
        assert.true(
          warnings.some((message) => message.includes('@sky')),
          '@sky: a warning, mapbox-gl has no setSky',
        );
      } else {
        assert.strictEqual(map.getProjection()?.type, 'globe', '@projection');
        assert.strictEqual(map.getSky()['sky-color'], '#123456', '@sky');
        assert.true(
          warnings.some((message) => message.includes('@fog')),
          '@fog: a warning, maplibre-gl has no setFog',
        );
      }
    });

    test('@mapStyle swaps the style; sources, layers, images and terrain are added back', async function (assert) {
      const state = new State();
      const first = style('#111111');
      state.mapStyle = first;
      let map;
      const mapLoaded = (m) => (map = m);
      const layer = {
        id: 'points',
        type: 'circle',
        paint: { 'circle-radius': 4 },
      };
      const pixels = { width: 1, height: 1, data: new Uint8Array(4) };
      // MapLibre needs its own DEM source; mapbox-gl defaults to Mapbox's
      const demSpec =
        lib.name === 'maplibre-gl'
          ? { tiles: ['/dem/{z}/{x}/{y}.png'], encoding: 'terrarium' }
          : undefined;

      await render(
        <template>
          <MapboxGl
            @mapStyle={{state.mapStyle}}
            @mapLoaded={{mapLoaded}}
            as |m|
          >
            <m.image @imageId="dot" @image={{pixels}} />
            {{m.terrain demSpec sourceId="dem"}}
            <m.source
              @sourceId="points"
              @options={{hash type="geojson" data=state.data}}
              as |source|
            >
              <source.layer
                @layer={{hash
                  id=layer.id
                  type=layer.type
                  paint=(hash circle-radius=4 circle-color=state.color)
                }}
              />
            </m.source>
            <div id="loaded-sigil"></div>
          </MapboxGl>
        </template>,
      );
      await waitFor('#loaded-sigil', { timeout: 30000 });
      await waitUntil(() => map.hasImage('dot'));

      assert.strictEqual(
        map.getPaintProperty('background', 'background-color'),
        '#111111',
        'created with @mapStyle',
      );

      state.mapStyle = style('#222222');
      state.color = '#00ff00'; // a change while the new style loads
      await settled();
      await waitUntil(() => map.getLayer('points') && map.hasImage('dot'), {
        timeout: 10000,
      });
      await settled();

      assert.strictEqual(
        map.getPaintProperty('background', 'background-color'),
        '#222222',
        'the new style',
      );
      assert.ok(map.getSource('points'), 'the source is back');
      assert.ok(map.getLayer('points'), 'the layer is back');
      assert.strictEqual(
        map.getPaintProperty('points', 'circle-color'),
        '#00ff00',
        'with its current paint',
      );
      assert.true(map.hasImage('dot'), 'the image is back');
      assert.ok(map.getSource('dem'), 'the terrain source is back');
      assert.ok(map.getTerrain(), 'the terrain is back');
      assert.deepEqual(layerOrder(map), ['background', 'points']);
    });

    test('@before moves a layer only when it changes', async function (assert) {
      const state = new State();
      state.before = 'a';
      let map;
      let calls;
      const mapLoaded = (m) => {
        map = m;
        calls = spy(m, ['moveLayer']);
      };
      const data = pointsData(0);

      await render(
        <template>
          <MapboxGl @mapLoaded={{mapLoaded}} as |m|>
            <m.source @options={{hash type="geojson" data=data}} as |source|>
              <source.layer @layer={{hash id="a" type="circle"}} />
              <source.layer @layer={{hash id="b" type="circle"}} />
              <source.layer
                @layer={{hash
                  id="c"
                  type="circle"
                  paint=(hash circle-color=state.color)
                }}
                @before={{state.before}}
              />
            </m.source>
            <div id="loaded-sigil"></div>
          </MapboxGl>
        </template>,
      );
      await waitFor('#loaded-sigil', { timeout: 30000 });

      const ids = () => layerOrder(map).filter((id) => 'abc'.includes(id));
      assert.deepEqual(ids(), ['c', 'a', 'b'], 'added before a');

      state.color = '#00ff00';
      await settled();
      assert.strictEqual(calls.moveLayer, 0, 'a paint change does not move it');

      state.before = 'b';
      await settled();
      assert.deepEqual(ids(), ['a', 'c', 'b'], 'moved before b');

      state.before = undefined;
      await settled();
      assert.deepEqual(ids(), ['a', 'b', 'c'], 'no @before: on top');

      state.before = 'missing';
      await settled();
      assert.deepEqual(ids(), ['a', 'b', 'c'], 'a missing @before is skipped');
      assert.strictEqual(calls.moveLayer, 2);
    });

    test('raster tiles and image urls update only when they change', async function (assert) {
      const state = new State();
      let map;
      const mapLoaded = (m) => (map = m);
      const coordinates = [
        [-10, 10],
        [10, 10],
        [10, -10],
        [-10, -10],
      ];

      await render(
        <template>
          <MapboxGl @mapLoaded={{mapLoaded}} as |m|>
            <m.source
              @sourceId="raster"
              @options={{hash
                type="raster"
                tiles=state.tiles
                tileSize=state.tileSize
              }}
            />
            <m.source
              @sourceId="picture"
              @options={{hash
                type="image"
                url=state.imageUrl
                coordinates=coordinates
              }}
            />
            <div id="loaded-sigil"></div>
          </MapboxGl>
        </template>,
      );
      await waitFor('#loaded-sigil', { timeout: 30000 });

      const raster = map.getSource('raster');
      const picture = map.getSource('picture');
      const calls = { setTiles: 0, updateImage: 0 };
      for (const [source, name] of [
        [raster, 'setTiles'],
        [picture, 'updateImage'],
      ]) {
        const original = source[name];
        source[name] = function (...args) {
          calls[name]++;
          return original.apply(this, args);
        };
      }

      state.tileSize = 512; // a new options hash, same tiles
      await settled();
      assert.strictEqual(calls.setTiles, 0, 'same tiles: no setTiles');

      state.tiles = ['/tiles-b/{z}/{x}/{y}.png'];
      await settled();
      assert.strictEqual(calls.setTiles, 1, 'new tiles: setTiles');
      assert.deepEqual(raster.serialize().tiles, ['/tiles-b/{z}/{x}/{y}.png']);

      state.imageUrl = PNG_2PX;
      await settled();
      assert.strictEqual(calls.updateImage, 1, 'new url: updateImage');
      assert.strictEqual(picture.serialize().url, PNG_2PX);
    });

    test('map.image adds an image, renders its block once added, swaps and removes it', async function (assert) {
      const state = new State();
      let map;
      const mapLoaded = (m) => (map = m);
      const events = [];
      const onLoad = () => events.push('load');
      const onError = () => events.push('error');

      await render(
        <template>
          <MapboxGl @mapLoaded={{mapLoaded}} as |m|>
            {{#if state.show}}
              <m.image
                @imageId="icon"
                @url={{state.imageUrl}}
                @onLoad={{onLoad}}
                @onError={{onError}}
              >
                <div id="image-block"></div>
              </m.image>
            {{/if}}
            <div id="loaded-sigil"></div>
          </MapboxGl>
        </template>,
      );
      await waitFor('#loaded-sigil', { timeout: 30000 });
      await waitFor('#image-block', { timeout: 10000 });

      assert.true(map.hasImage('icon'), 'added');
      assert.deepEqual(events, ['load']);

      state.imageUrl = PNG_2PX;
      await waitUntil(() => events.length === 2, { timeout: 10000 });
      assert.deepEqual(events, ['load', 'load'], 'swapped');
      assert.true(map.hasImage('icon'));

      state.imageUrl = 'data:image/png;base64,AAAA';
      await waitUntil(() => events.length === 3, { timeout: 10000 });
      assert.deepEqual(
        events,
        ['load', 'load', 'error'],
        'a bad url calls @onError',
      );

      state.show = false;
      await settled();
      assert.false(map.hasImage('icon'), 'removed with the component');
    });

    test('map.image takes the image itself through @image', async function (assert) {
      let map;
      const mapLoaded = (m) => (map = m);
      const pixels = { width: 2, height: 2, data: new Uint8Array(16) };

      await render(
        <template>
          <MapboxGl @mapLoaded={{mapLoaded}} as |m|>
            <m.image
              @imageId="pixels"
              @image={{pixels}}
              @options={{hash sdf=true}}
            >
              <div id="image-block"></div>
            </m.image>
            <div id="loaded-sigil"></div>
          </MapboxGl>
        </template>,
      );
      await waitFor('#image-block', { timeout: 30000 });

      assert.true(map.hasImage('pixels'));
    });

    test('@id registers the map on the mapbox-gl-maps service while it is rendered', async function (assert) {
      const state = new State();
      let map;
      const mapLoaded = (m) => (map = m);
      const maps = this.owner.lookup('service:mapbox-gl-maps');

      assert.strictEqual(maps.get('main'), undefined);

      await render(
        <template>
          {{#if state.show}}
            <MapboxGl @id="main" @mapLoaded={{mapLoaded}}>
              <div id="loaded-sigil"></div>
            </MapboxGl>
          {{/if}}
        </template>,
      );
      await waitFor('#loaded-sigil', { timeout: 30000 });

      assert.strictEqual(maps.get('main'), map, 'registered once loaded');

      state.show = false;
      await settled();
      assert.strictEqual(
        maps.get('main'),
        undefined,
        'gone with the component',
      );
    });
  },
);

forEachLibrary(
  'Integration | test-support | setupMapLoadWaiting',
  function (hooks, lib) {
    setupRenderingTest(hooks);
    setupLibrary(hooks, lib);
    setupMapLoadWaiting(hooks);

    const MapboxGl = lib.Component;

    test('render() waits until the map has loaded', async function (assert) {
      await render(
        <template>
          <MapboxGl>
            <div id="loaded-sigil"></div>
          </MapboxGl>
        </template>,
      );

      assert.dom('#loaded-sigil').exists('no waitFor needed');
    });
  },
);

module(
  'Integration | test-support | without setupMapLoadWaiting',
  function (hooks) {
    setupRenderingTest(hooks);

    test('render() does not wait for maps (the default)', async function (assert) {
      const neverAnswers = () => new Promise(() => {});

      await render(
        <template>
          <MaplibreGl @mapLib={{neverAnswers}}>
            <div id="loaded-sigil"></div>
          </MaplibreGl>
        </template>,
      );

      assert
        .dom('#loaded-sigil')
        .doesNotExist('render() returned without the map');
    });
  },
);
