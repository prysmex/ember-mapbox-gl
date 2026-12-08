import type { MapLibModule } from './mapbox-loader.ts';

/** `<MapboxGl>`'s default library loader. Lazy: mapbox-gl stays out of the app's main bundle. */
export default function loadMapboxGl(): Promise<MapLibModule> {
  return import('mapbox-gl');
}
