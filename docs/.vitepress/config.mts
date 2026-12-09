import { defineConfig } from 'vitepress';
import type { Plugin } from 'vite';
import { ember, extensions } from '@embroider/vite';
import { babel } from '@rollup/plugin-babel';

// The site is served from / (Vercel, local dev and preview). DOCS_BASE serves it from a sub-path,
// e.g. /ember-mapbox-gl/ on GitHub Pages.
const base = process.env.DOCS_BASE ?? '/';

/**
 * Absolute URL of the deployed site, for social cards (og:image must be absolute). Published to
 * Vercel with `pnpm docs:deploy`; set DOCS_SITE_URL to build it for another address.
 */
const siteUrl = process.env.DOCS_SITE_URL ?? 'https://ember-mapbox-gl.vercel.app/';

const title = 'ember-mapbox-gl';
const description =
  'Ember components for Mapbox GL JS and MapLibre GL JS: maps, sources, layers, markers, popups, controls and events, declared in templates.';

/**
 * Vue owns `.md`/`.vue`; Ember compiles `.gjs`/`.gts` (the demos) and the addon's dist through
 * `@embroider/vite` and the Babel chain in `docs/babel.config.cjs`. Babel skips VitePress, Vue and
 * Markdown modules, and the WebGL libraries the demos load (MapLibre, Three.js, deck.gl): they need
 * none of the Ember transforms.
 *
 * Do not add `@glimmer/tracking` to docs/package.json: declared, the demos' imports resolve to the
 * npm package (with its own copy of `@glimmer/validator`) instead of ember-source's, and `@tracked`
 * fields in demos stop re-rendering. Undeclared, Embroider resolves it to ember-source.
 */
const notEmber = [
  /\.vue($|\?)/,
  /\.md($|\?)/,
  /[\\/]node_modules[\\/](\.pnpm[\\/][^\\/]+[\\/]node_modules[\\/])?(vitepress|vue|@vue|@vueuse|shiki|@shikijs|@docsearch|minisearch|mark\.js|focus-trap|tabbable|maplibre-gl|three|@deck\.gl|@luma\.gl|@loaders\.gl|@math\.gl|@probe\.gl)[\\/]/,
];

/**
 * In `build`, Embroider's resolver emits `@embroider/virtual/vendor.{js,css}` (classic-addon vendor
 * files, empty here). VitePress links the first CSS asset of the client bundle as the site
 * stylesheet, so the empty vendor.css would replace the theme's CSS. Nothing imports these files.
 */
function dropEmbroiderVirtualAssets(): Plugin {
  return {
    name: 'docs:drop-embroider-virtual-assets',
    enforce: 'post',
    generateBundle(_options, bundle) {
      for (const [fileName, output] of Object.entries(bundle)) {
        if (output.type === 'asset' && /(^|\/)(@?embroider[-/]virtual)/.test(fileName)) {
          delete bundle[fileName];
        }
      }
    },
  };
}

export default defineConfig({
  title,
  description,
  base,
  cleanUrls: true,
  lastUpdated: false,
  head: [
    ['link', { rel: 'icon', href: `${base}favicon.svg`, type: 'image/svg+xml' }],
    ['meta', { name: 'theme-color', content: '#3a6ee8' }],
    ['meta', { property: 'og:type', content: 'website' }],
    ['meta', { property: 'og:site_name', content: title }],
    ['meta', { property: 'og:title', content: 'ember-mapbox-gl: maps for Ember, on Mapbox GL JS or MapLibre' }],
    ['meta', { property: 'og:description', content: description }],
    ['meta', { property: 'og:url', content: siteUrl }],
    ['meta', { property: 'og:image', content: `${siteUrl}og.png` }],
    ['meta', { property: 'og:image:width', content: '1200' }],
    ['meta', { property: 'og:image:height', content: '630' }],
    ['meta', { name: 'twitter:card', content: 'summary_large_image' }],
    ['meta', { name: 'twitter:title', content: 'ember-mapbox-gl' }],
    ['meta', { name: 'twitter:description', content: description }],
    ['meta', { name: 'twitter:image', content: `${siteUrl}og.png` }],
  ],

  markdown: {
    config(md) {
      // Vue compiles every page as a template, so `{{` in inline code would be parsed as an
      // interpolation. Fenced code is already v-pre; make inline code v-pre too.
      const inline = md.renderer.rules.code_inline!;
      md.renderer.rules.code_inline = (...args) => inline(...args).replace(/^<code/, '<code v-pre');
    },
  },

  themeConfig: {
    logo: '/favicon.svg',
    nav: [
      { text: 'Guide', link: '/guide/getting-started' },
      { text: 'Examples', link: '/examples/' },
      { text: 'Showcase', link: '/showcase/' },
      { text: 'API', link: '/api/map' },
      { text: 'Mapbox GL JS', link: 'https://docs.mapbox.com/mapbox-gl-js/' },
      { text: 'MapLibre', link: 'https://maplibre.org/maplibre-gl-js/docs/' },
    ],
    socialLinks: [{ icon: 'github', link: 'https://github.com/prysmex/ember-mapbox-gl' }],
    sidebar: {
      '/examples/': [
        {
          text: 'Examples',
          items: [
            { text: 'Overview', link: '/examples/' },
            { text: 'Add a marker', link: '/examples/add-a-marker' },
            { text: 'Display a popup on click', link: '/examples/popup-on-click' },
            { text: 'Add a GeoJSON line', link: '/examples/geojson-line' },
            { text: 'Add a GeoJSON polygon', link: '/examples/geojson-polygon' },
            { text: 'Create and style clusters', link: '/examples/cluster' },
            { text: 'Create a heatmap layer', link: '/examples/heatmap-layer' },
            { text: 'Display buildings in 3D', link: '/examples/3d-buildings' },
            { text: 'Fly to a location', link: '/examples/flyto' },
            { text: 'Fit to the bounds of a LineString', link: '/examples/zoomto-linestring' },
            { text: 'Create a hover effect', link: '/examples/hover-styles' },
            { text: 'Add a custom control', link: '/examples/custom-control' },
            { text: 'Add 3D terrain to a map', link: '/examples/add-terrain' },
            { text: 'Animate a point', link: '/examples/animate-point-along-line' },
            { text: 'Camera and style from state', link: '/examples/camera-and-style' },
            { text: 'Add an icon', link: '/examples/add-an-icon' },
          ],
        },
      ],
      '/showcase/': [
        {
          text: 'Showcase',
          items: [
            { text: 'Overview', link: '/showcase/' },
            { text: 'Three.js drone fleet', link: '/showcase/threejs-drones' },
            { text: 'deck.gl hexagons', link: '/showcase/deckgl-hexagons' },
            { text: 'Spinning globe', link: '/showcase/globe-spin' },
            { text: 'Terrain flyover', link: '/showcase/terrain-flyover' },
            { text: 'Story map', link: '/showcase/story-map' },
            { text: 'Live flights', link: '/showcase/live-flights' },
            { text: 'Swipe compare', link: '/showcase/swipe-compare' },
            { text: 'Draw and measure', link: '/showcase/draw-measure' },
          ],
        },
        {
          text: 'Guides',
          collapsed: true,
          items: [
            { text: 'Custom layers and Three.js', link: '/guide/custom-layers' },
            { text: 'deck.gl', link: '/guide/deck-gl' },
            { text: 'Animation and real-time data', link: '/guide/animation' },
            { text: 'Globe and atmosphere', link: '/guide/globe-and-atmosphere' },
            { text: 'Camera choreography', link: '/guide/camera-choreography' },
            { text: 'Drawing and editing', link: '/guide/drawing' },
          ],
        },
      ],
      '/': [
        {
          text: 'Guide',
          items: [
            { text: 'Getting started', link: '/guide/getting-started' },
            { text: 'Mapbox or MapLibre', link: '/guide/mapbox-or-maplibre' },
            { text: 'The map', link: '/guide/map' },
            { text: 'Camera, style and settings', link: '/guide/camera-and-style' },
            { text: 'Sources and layers', link: '/guide/sources-and-layers' },
            { text: 'Markers and popups', link: '/guide/markers-and-popups' },
            { text: 'Controls', link: '/guide/controls' },
            { text: 'Events', link: '/guide/events' },
            { text: 'Feature state', link: '/guide/feature-state' },
            { text: '3D and terrain', link: '/guide/3d-and-terrain' },
            { text: 'Caching maps', link: '/guide/caching' },
            { text: 'Testing', link: '/guide/testing' },
          ],
        },
        {
          text: 'Going further',
          items: [
            { text: 'Custom layers and Three.js', link: '/guide/custom-layers' },
            { text: 'deck.gl', link: '/guide/deck-gl' },
            { text: 'Animation and real-time data', link: '/guide/animation' },
            { text: 'Globe and atmosphere', link: '/guide/globe-and-atmosphere' },
            { text: 'Camera choreography', link: '/guide/camera-choreography' },
            { text: 'Drawing and editing', link: '/guide/drawing' },
          ],
        },
        {
          text: 'API reference',
          items: [
            { text: '&lt;MapboxGl&gt; / &lt;MaplibreGl&gt;', link: '/api/map' },
            { text: 'map.source', link: '/api/source' },
            { text: 'source.layer', link: '/api/layer' },
            { text: 'map.marker', link: '/api/marker' },
            { text: 'map.popup', link: '/api/popup' },
            { text: 'map.image', link: '/api/image' },
            { text: 'map.on, map.control, map.terrain', link: '/api/helpers' },
            { text: 'Services', link: '/api/services' },
          ],
        },
      ],
    },
    search: { provider: 'local' },
    outline: { level: [2, 3] },
    editLink: {
      pattern: 'https://github.com/prysmex/ember-mapbox-gl/edit/master/docs/:path',
    },
    footer: {
      message:
        'MIT licensed. Demo maps: MapLibre GL JS, © <a href="https://openfreemap.org">OpenFreeMap</a> © <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors.',
    },
  },

  vite: {
    plugins: [
      ember(),
      babel({
        babelHelpers: 'inline',
        extensions,
        exclude: notEmber,
      }),
      dropEmbroiderVirtualAssets(),
    ],
    // ember() turns Vite's esbuild TypeScript transform off (Babel compiles Ember's TS so decorators
    // work). Turn it back on for the Vue side only: `<script lang="ts">` blocks and the theme's .ts.
    esbuild: {
      include: [/\.vue\?vue&.*lang\.ts$/, /[\\/]\.vitepress[\\/].*\.m?ts$/],
    },
    resolve: {
      // ember() replaces Vite's default extension list; keep Vue's.
      extensions: [...extensions, '.vue'],
    },
    build: {
      // ember() asks for terser in production builds; esbuild is what VitePress uses.
      minify: 'esbuild',
      // maplibre-gl is one ~800 KB chunk, loaded only on pages with a map.
      chunkSizeWarningLimit: 1100,
    },
    server: {
      port: 5173,
      // Rebuilds of the addon's dist/ (rollup --watch) should reach the dev server.
      watch: { ignored: ['!**/node_modules/@prysmex-engineering/ember-mapbox-gl/**'] },
    },
  },
});
