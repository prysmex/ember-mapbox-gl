import { render, waitFor } from '@ember/test-helpers';
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';

import MapboxGl from '#src/components/mapbox-gl/index.gts';
import mapboxGlTerrain from '#src/helpers/mapbox-gl-terrain.ts';

/**
 * How the map component talks to the map library, pinned without a token or the network, so it
 * runs on every CI job. The full mapbox-gl suite (the other modules, "(mapbox-gl)") needs a token.
 */

/** A map library double: records what the loader does with it. */
function fakeLibrary({ supported = true, withAccessToken = true } = {}) {
  const calls = [];

  class FakeMap {
    listeners = {};
    constructor(options) {
      calls.push(['new Map', options]);
      this.options = options;
      setTimeout(() => this.fire('load'));
    }
    on(event, fn) {
      (this.listeners[event] ??= []).push(fn);
      return this;
    }
    off(event, fn) {
      this.listeners[event] = (this.listeners[event] ?? []).filter(
        (f) => f !== fn,
      );
      return this;
    }
    fire(event, data = {}) {
      for (const fn of [...(this.listeners[event] ?? [])]) {
        fn({ type: event, ...data });
      }
    }
    getContainer() {
      return this.options.container;
    }
    resize() {}
    remove() {
      calls.push(['remove']);
    }
  }

  const lib = { Map: FakeMap, Marker: class {}, Popup: class {} };
  if (withAccessToken) lib.accessToken = null;
  if (supported !== undefined) lib.supported = () => supported;

  return { lib, calls };
}

module('Integration | library contract', function (hooks) {
  setupRenderingTest(hooks);

  test('<MapboxGl> loads mapbox-gl and yields an error to the else block when there is no token', async function (assert) {
    this.owner.lookup('service:mapbox-gl-config').configure({
      accessToken: '',
      map: { style: 'mapbox://styles/mapbox/streets-v12' },
    });

    await render(
      <template>
        <MapboxGl>
          <:default>
            <div id="loaded-sigil"></div>
          </:default>
          <:else as |error|>
            <div id="error-sigil">{{error.message}}</div>
          </:else>
        </MapboxGl>
      </template>,
    );

    await waitFor('#error-sigil', { timeout: 30000 });

    // mapbox-gl throws synchronously without a token; the loader reports anything that is not
    // a MapboxError as this generic error (see the proposal in DESIGN.md).
    assert.dom('#error-sigil').hasText('An unknown error occurred');
    assert.dom('#loaded-sigil').doesNotExist();
  });

  test('the token is set on a library that has `accessToken` (mapbox-gl)', async function (assert) {
    const { lib, calls } = fakeLibrary();
    const mapLib = () => Promise.resolve({ default: lib });

    this.owner
      .lookup('service:mapbox-gl-config')
      .configure({ accessToken: 'pk.test', map: { zoom: 4 } });

    await render(
      <template>
        <MapboxGl @mapLib={{mapLib}}>
          <div id="loaded-sigil"></div>
        </MapboxGl>
      </template>,
    );

    await waitFor('#loaded-sigil');

    assert.strictEqual(lib.accessToken, 'pk.test');
    assert.strictEqual(calls[0][0], 'new Map');
    assert.strictEqual(calls[0][1].zoom, 4, 'config map options are passed');
    assert.ok(
      calls[0][1].container instanceof HTMLElement,
      'with a container element',
    );
  });

  test('a library without `accessToken` or `supported()` (maplibre-gl) is used as is, namespace or default export', async function (assert) {
    const { lib } = fakeLibrary({
      supported: undefined,
      withAccessToken: false,
    });
    // `import('x')` of an ES module without a default export: the namespace itself
    const mapLib = () => Promise.resolve(lib);

    this.owner
      .lookup('service:mapbox-gl-config')
      .configure({ accessToken: 'pk.test' });

    await render(
      <template>
        <MapboxGl @mapLib={{mapLib}}>
          <div id="loaded-sigil"></div>
        </MapboxGl>
      </template>,
    );

    await waitFor('#loaded-sigil');

    assert.false('accessToken' in lib, 'no token is added');
  });

  test('`supported()` returning false yields an error', async function (assert) {
    const { lib, calls } = fakeLibrary({ supported: false });
    const mapLib = () => Promise.resolve(lib);

    await render(
      <template>
        <MapboxGl @mapLib={{mapLib}}>
          <:default>
            <div id="loaded-sigil"></div>
          </:default>
          <:else as |error|>
            <div id="error-sigil">{{error.message}}</div>
          </:else>
        </MapboxGl>
      </template>,
    );

    await waitFor('#error-sigil');

    assert
      .dom('#error-sigil')
      .hasText('mapbox-gl not supported in current browser');
    assert.deepEqual(calls, [], 'no map is built');
  });

  test('map.terrain with no specs (as Prysmex calls it) adds the Mapbox DEM source and the terrain', async function (assert) {
    const calls = [];
    const sources = {};
    let terrain = null;
    const map = {
      getSource: (id) => sources[id],
      addSource: (id, spec) => {
        calls.push(['addSource', id, spec]);
        sources[id] = spec;
      },
      removeSource: (id) => {
        calls.push(['removeSource', id]);
        delete sources[id];
      },
      setTerrain: (spec) => {
        calls.push(['setTerrain', spec]);
        terrain = spec;
      },
      getTerrain: () => terrain,
    };

    await render(
      <template>
        {{mapboxGlTerrain undefined undefined map=map sourceId="terrain"}}
      </template>,
    );

    assert.deepEqual(calls, [
      [
        'addSource',
        'terrain',
        {
          url: 'mapbox://mapbox.mapbox-terrain-dem-v1',
          tileSize: 512,
          type: 'raster-dem',
        },
      ],
      ['setTerrain', { source: 'terrain' }],
    ]);
  });
});
