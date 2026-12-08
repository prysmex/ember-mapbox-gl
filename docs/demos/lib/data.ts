/**
 * Absolute URL of a file in docs/public/data. The map library fetches GeoJSON URLs in a web
 * worker, which can't resolve relative URLs, and the site is served under a base path on Pages.
 * In an app, use your own absolute URL or pass the GeoJSON object itself.
 */
export function dataUrl(file: string): string {
  return new URL(`${import.meta.env.BASE_URL}data/${file}`, window.location.href).href;
}
