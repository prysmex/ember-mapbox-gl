// Never commit a token: set it in the environment or in the git-ignored
// `.env.development.local` file.
export const ACCESS_TOKEN = (import.meta.env.VITE_MAPBOX_ACCESS_TOKEN ??
  '') as string;

export const MAP_STYLE = 'mapbox://styles/mapbox/streets-v9?optimize=true';

/**
 * The style the maplibre-gl tests use: inline, a single background layer, so they need no
 * network and no token. Sources and layers under test are added on top of it.
 */
export const LOCAL_STYLE = {
  version: 8,
  sources: {},
  layers: [
    {
      id: 'background',
      type: 'background',
      paint: { 'background-color': '#f8f4f0' },
    },
  ],
} as const;

/**
 * Stands in for the host app's `config/environment.js`.
 */
export default {
  modulePrefix: 'test-app',
  'mapbox-gl': {
    accessToken: ACCESS_TOKEN,
    map: {
      style: MAP_STYLE,
    },
  },
};
