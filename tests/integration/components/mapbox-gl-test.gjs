import { tracked } from '@glimmer/tracking';
import { array, hash } from '@ember/helper';
import { clearRender, render, settled, waitFor } from '@ember/test-helpers';
import { test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';

import { forEachLibrary, setupLibrary } from '../../helpers/libraries.js';

class State {
  @tracked show = true;
  @tracked event = 'click';
  @tracked control;
  @tracked lngLat = [0, 0];
  @tracked swap = false;
  @tracked layer = true;
}

const points = {
  type: 'geojson',
  data: {
    type: 'FeatureCollection',
    features: [
      {
        type: 'Feature',
        properties: {},
        geometry: { type: 'Point', coordinates: [0, 0] },
      },
    ],
  },
};

/** The map component's next-tick `map.remove()` (see MapboxLoader#cancel) has run. */
const nextTick = () => new Promise((resolve) => setTimeout(resolve, 20));

forEachLibrary('Integration | Component | mapbox gl', function (hooks, lib) {
  setupRenderingTest(hooks);
  setupLibrary(hooks, lib);

  const MapboxGl = lib.Component;

  test('it renders', async function (assert) {
    assert.expect(0);

    await render(
      <template>
        <MapboxGl>
          <div id="loaded-sigil"></div>
        </MapboxGl>
      </template>,
    );

    await waitFor('#loaded-sigil', { timeout: 30000 });
  });

  test('it builds the map with the options from the mapbox-gl-config service', async function (assert) {
    let loadedMap;
    const mapLoaded = (map) => (loadedMap = map);

    this.owner.lookup('service:mapbox-gl-config').configure({
      map: { style: lib.style, zoom: 7 },
    });

    await render(
      <template>
        <MapboxGl @mapLoaded={{mapLoaded}}>
          <div id="loaded-sigil"></div>
        </MapboxGl>
      </template>,
    );

    await waitFor('#loaded-sigil', { timeout: 30000 });

    assert.strictEqual(loadedMap.getZoom(), 7, 'config map options are used');
  });

  test('@initOptions override the config, @mapLoaded gets the map once, the map is yielded', async function (assert) {
    const loaded = [];
    const mapLoaded = (map) => loaded.push(map);
    let yielded;
    const capture = (map) => {
      yielded = map;
    };

    this.owner.lookup('service:mapbox-gl-config').configure({
      map: { style: lib.style, zoom: 7 },
    });

    await render(
      <template>
        <MapboxGl
          class="my-map"
          @initOptions={{hash zoom=3 center=(array 10 20)}}
          @mapLoaded={{mapLoaded}}
          as |map|
        >
          {{capture map}}
          <div id="loaded-sigil"></div>
        </MapboxGl>
      </template>,
    );

    await waitFor('#loaded-sigil', { timeout: 30000 });

    assert.strictEqual(loaded.length, 1, '@mapLoaded is called once');
    assert.strictEqual(loaded[0].getZoom(), 3, '@initOptions win');
    assert.deepEqual(loaded[0].getCenter().toArray(), [10, 20]);
    assert.strictEqual(yielded.instance, loaded[0], 'map.instance is the map');
    assert.false(yielded.cache, 'map.cache is false without @cacheKey');
    assert
      .dom('.map-wrapper')
      .hasClass('my-map', '...attributes go on the wrapper');
    assert
      .dom(`.map-wrapper > .${lib.prefix}-map`)
      .exists('the map container is inside the wrapper');
  });

  test('it yields the error to the inverse block when the map fails to load', async function (assert) {
    await render(
      <template>
        <MapboxGl @initOptions={{hash style="/missing-style.json"}}>
          <:default>
            <div id="loaded-sigil"></div>
          </:default>
          <:else as |error|>
            <div id="error-sigil">{{if error.message "failed"}}</div>
          </:else>
        </MapboxGl>
      </template>,
    );

    await waitFor('#error-sigil', { timeout: 30000 });

    assert.dom('#error-sigil').hasText('failed', 'the error is yielded');

    assert.dom('#loaded-sigil').doesNotExist();
  });

  test('@mapLib replaces the default library loader', async function (assert) {
    const mapLib = () => {
      assert.step('mapLib');
      return lib.load();
    };

    await render(
      <template>
        <MapboxGl @mapLib={{mapLib}}>
          <div id="loaded-sigil"></div>
        </MapboxGl>
      </template>,
    );

    await waitFor('#loaded-sigil', { timeout: 30000 });

    assert.verifySteps(['mapLib']);
  });

  test('without @cacheKey the map is removed when the component goes away', async function (assert) {
    let map;
    const mapLoaded = (m) => (map = m);
    const mapCache = this.owner.lookup('service:map-cache');

    await render(
      <template>
        <MapboxGl @mapLoaded={{mapLoaded}}>
          <div id="loaded-sigil"></div>
        </MapboxGl>
      </template>,
    );

    await waitFor('#loaded-sigil', { timeout: 30000 });

    assert.strictEqual(mapCache._cache.size, 1, 'the loaded map is tracked');

    const remove = map.remove.bind(map);
    map.remove = () => {
      assert.step('map.remove');
      remove();
    };

    await clearRender();
    await nextTick();

    assert.verifySteps(['map.remove']);
    assert.strictEqual(mapCache._cache.size, 0, 'and dropped from the cache');
  });

  test('with @cacheKey the map is kept and reused, and @mapReloaded gets the previous metadata', async function (assert) {
    const state = new State();
    const loaded = [];
    const reloaded = [];
    const mapLoaded = (map) => loaded.push(map);
    const mapReloaded = (map, metadata) => reloaded.push({ map, metadata });
    const mapCache = this.owner.lookup('service:map-cache');

    await render(
      <template>
        {{#if state.show}}
          <MapboxGl
            @cacheKey="cached-map"
            @cacheMetadata={{hash visit=1}}
            @mapLoaded={{mapLoaded}}
            @mapReloaded={{mapReloaded}}
            as |map|
          >
            <div id="loaded-sigil">{{if map.cache "cached"}}</div>
          </MapboxGl>
        {{/if}}
      </template>,
    );

    await waitFor('#loaded-sigil', { timeout: 30000 });
    assert.dom('#loaded-sigil').hasText('cached', 'map.cache is true');

    const map = loaded[0];
    const remove = map.remove.bind(map);
    map.remove = () => assert.step('map.remove');

    state.show = false;
    await settled();
    await nextTick();

    assert.verifySteps([], 'a cached map is not removed');
    assert.true(mapCache.hasMap('cached-map'));

    state.show = true;
    await settled();
    await waitFor('#loaded-sigil', { timeout: 30000 });

    assert.strictEqual(loaded.length, 1, '@mapLoaded is not called again');
    assert.strictEqual(reloaded.length, 1, '@mapReloaded is called');
    assert.strictEqual(reloaded[0].map, map, 'with the same map');
    assert.deepEqual(reloaded[0].metadata, { visit: 1 }, 'and its metadata');
    assert
      .dom(`.map-wrapper > .${lib.prefix}-map`)
      .exists('the cached map is moved into the new wrapper');

    await clearRender();
    mapCache.deleteMap('cached-map');
    remove();
  });

  test('map.on subscribes to map events and unsubscribes when removed or changed', async function (assert) {
    const state = new State();
    let map;
    const mapLoaded = (m) => (map = m);
    const onEvent = (ev) => assert.step(ev.type);

    await render(
      <template>
        <MapboxGl @mapLoaded={{mapLoaded}} as |m|>
          {{#if state.show}}
            {{m.on state.event onEvent}}
          {{/if}}
          <div id="loaded-sigil"></div>
        </MapboxGl>
      </template>,
    );

    await waitFor('#loaded-sigil', { timeout: 30000 });

    map.fire('click');
    map.fire('dblclick');
    assert.verifySteps(['click']);

    state.event = 'dblclick';
    await settled();

    map.fire('click');
    map.fire('dblclick');
    assert.verifySteps(['dblclick'], 'switching events moves the listener');

    state.show = false;
    await settled();

    map.fire('click');
    map.fire('dblclick');
    assert.verifySteps([], 'no listener is left behind');
  });

  test('map.on passes layerId on for layer-scoped events', async function (assert) {
    const calls = [];
    const mapLoaded = (map) => {
      const on = map.on.bind(map);
      map.on = (...args) => {
        calls.push(args.slice(0, -1));
        return on(...args);
      };
    };
    const onClick = () => {};

    await render(
      <template>
        <MapboxGl @mapLoaded={{mapLoaded}} as |map|>
          {{map.on "click" onClick layerId="my-layer"}}
          <div id="loaded-sigil"></div>
        </MapboxGl>
      </template>,
    );

    await waitFor('#loaded-sigil', { timeout: 30000 });

    assert.deepEqual(
      calls.find(([event]) => event === 'click'),
      ['click', 'my-layer'],
    );
  });

  test('map.control adds, replaces and removes a control', async function (assert) {
    const state = new State();
    const module = await lib.load();
    const gl = module.default ?? module;

    state.control = new gl.NavigationControl();

    await render(
      <template>
        <MapboxGl as |map|>
          {{#if state.show}}
            {{map.control state.control "top-left"}}
          {{/if}}
          <div id="loaded-sigil"></div>
        </MapboxGl>
      </template>,
    );

    await waitFor('#loaded-sigil', { timeout: 30000 });

    assert
      .dom(`.${lib.prefix}-ctrl-top-left .${lib.prefix}-ctrl-zoom-in`)
      .exists('the control is added at its position');

    state.control = new gl.FullscreenControl();
    await settled();

    assert.dom(`.${lib.prefix}-ctrl-zoom-in`).doesNotExist('the old one goes');
    assert.dom(`.${lib.prefix}-ctrl-fullscreen`).exists('the new one comes');

    state.show = false;
    await settled();

    assert.dom(`.${lib.prefix}-ctrl-fullscreen`).doesNotExist('and is removed');
  });

  test('a source and its layer are added, then removed with the component', async function (assert) {
    const state = new State();
    let map;
    const mapLoaded = (m) => (map = m);

    await render(
      <template>
        <MapboxGl @mapLoaded={{mapLoaded}} as |m|>
          {{#if state.show}}
            <m.source @sourceId="points" @options={{points}} as |source|>
              <source.layer @layer={{hash id="points-layer" type="circle"}} />
            </m.source>
          {{/if}}
          <div id="loaded-sigil"></div>
        </MapboxGl>
      </template>,
    );

    await waitFor('#loaded-sigil', { timeout: 30000 });

    assert.ok(map.getSource('points'), 'the source is added');
    assert.strictEqual(map.getLayer('points-layer').source, 'points');

    state.show = false;
    await settled();

    assert.notOk(map.getLayer('points-layer'), 'the layer is removed');
    assert.notOk(map.getSource('points'), 'the source is removed');
  });

  test('a source taken over by another component with the same id in one render is kept', async function (assert) {
    const state = new State();
    let map;
    const mapLoaded = (m) => (map = m);
    const other = {
      ...points,
      data: { type: 'FeatureCollection', features: [] },
    };

    await render(
      <template>
        <MapboxGl @mapLoaded={{mapLoaded}} as |m|>
          {{#if state.swap}}
            <m.source @sourceId="shared" @options={{other}} as |source|>
              {{#if state.layer}}
                <source.layer @layer={{hash id="shared-layer" type="circle"}} />
              {{/if}}
            </m.source>
          {{else}}
            <m.source @sourceId="shared" @options={{points}} as |source|>
              {{#if state.layer}}
                <source.layer @layer={{hash id="shared-layer" type="circle"}} />
              {{/if}}
            </m.source>
          {{/if}}
          <div id="loaded-sigil"></div>
        </MapboxGl>
      </template>,
    );

    await waitFor('#loaded-sigil', { timeout: 30000 });

    // the layer rendered once, then goes: the swap below happens with no layer on the source
    state.layer = false;
    await settled();
    assert.notOk(map.getLayer('shared-layer'));

    state.swap = true;
    await settled();

    assert.ok(map.getSource('shared'), 'the new component keeps the source');

    state.layer = true;
    await settled();

    assert.strictEqual(
      map.getLayer('shared-layer')?.source,
      'shared',
      'and a layer can use it again',
    );
  });

  test('a marker follows @lngLat and is removed with the component', async function (assert) {
    const state = new State();

    await render(
      <template>
        <MapboxGl as |map|>
          {{#if state.show}}
            <map.marker @lngLat={{state.lngLat}} @classes="pin">
              <span id="marker-content">here</span>
            </map.marker>
          {{/if}}
          <div id="loaded-sigil"></div>
        </MapboxGl>
      </template>,
    );

    await waitFor('#loaded-sigil', { timeout: 30000 });

    assert.dom(`.${lib.prefix}-marker #marker-content`).hasText('here');
    assert
      .dom(`.${lib.prefix}-marker.pin`)
      .exists('@classes go on the marker element');

    const transform = () =>
      document.querySelector(`.${lib.prefix}-marker`).style.transform;
    const before = transform();

    state.lngLat = [20, 20];
    await settled();

    assert.notEqual(transform(), before, 'the marker moved');

    state.show = false;
    await settled();

    assert.dom(`.${lib.prefix}-marker`).doesNotExist();
  });

  test('a popup follows @lngLat, calls @onClose and is removed with the component', async function (assert) {
    const state = new State();
    let map;
    const mapLoaded = (m) => (map = m);
    const onClose = () => assert.step('onClose');

    await render(
      <template>
        <MapboxGl @mapLoaded={{mapLoaded}} as |m|>
          {{#if state.show}}
            <m.popup @lngLat={{state.lngLat}} @onClose={{onClose}}>
              <span id="popup-content">hi</span>
            </m.popup>
          {{/if}}
          <div id="loaded-sigil"></div>
        </MapboxGl>
      </template>,
    );

    await waitFor('#loaded-sigil', { timeout: 30000 });

    assert.dom(`.${lib.prefix}-popup #popup-content`).hasText('hi');

    // popups close on the map's `preclick` (mapbox-gl) or `click` (maplibre-gl) event
    map.fire(lib.popupCloseEvent);
    assert.verifySteps(['onClose']);
    assert.dom(`.${lib.prefix}-popup`).doesNotExist('closed');

    state.lngLat = [5, 5];
    await settled();

    assert.dom(`.${lib.prefix}-popup`).exists('a new @lngLat reopens it');

    state.show = false;
    await settled();

    assert
      .dom(`.${lib.prefix}-popup`)
      .doesNotExist('removed with the component');
  });

  test('map.terrain adds a raster-dem source and terrain, and removes both', async function (assert) {
    const state = new State();
    let map;
    const mapLoaded = (m) => (map = m);
    // MapLibre needs its own DEM source; mapbox-gl defaults to Mapbox's
    const sourceSpec =
      lib.name === 'maplibre-gl'
        ? { tiles: ['/dem/{z}/{x}/{y}.png'], encoding: 'terrarium' }
        : undefined;

    await render(
      <template>
        <MapboxGl @mapLoaded={{mapLoaded}} as |m|>
          {{#if state.show}}
            {{m.terrain sourceSpec (hash exaggeration=1.5) sourceId="dem"}}
          {{/if}}
          <div id="loaded-sigil"></div>
        </MapboxGl>
      </template>,
    );

    await waitFor('#loaded-sigil', { timeout: 30000 });

    const source = map.getStyle().sources.dem;
    assert.strictEqual(source.type, 'raster-dem');
    assert.strictEqual(source.tileSize, 512, 'default tileSize');
    if (lib.name === 'maplibre-gl') {
      assert.deepEqual(
        source.tiles,
        ['/dem/{z}/{x}/{y}.png'],
        'given tiles win',
      );
      assert.strictEqual(source.url, undefined, 'no mapbox:// url with tiles');
    } else {
      assert.strictEqual(source.url, 'mapbox://mapbox.mapbox-terrain-dem-v1');
    }
    assert.strictEqual(map.getTerrain().source, 'dem');
    assert.strictEqual(map.getTerrain().exaggeration, 1.5);

    state.show = false;
    await settled();

    assert.notOk(map.getTerrain(), 'terrain is unset');
    assert.notOk(map.getSource('dem'), 'the source is removed');
  });
});
