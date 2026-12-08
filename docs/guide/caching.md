---
description: Keep a map, with its sources and layers, across renders with @cacheKey.
---

# Caching maps

A map with a lot of data takes time to build. With `@cacheKey`, the map is kept when its component goes away, and the next `<MapboxGl>` with the same key gets the same map back instantly, exactly as it was left.

```gjs
<MapboxGl
  @cacheKey="project-map"
  @cacheMetadata={{hash projectId=this.project.id}}
  @mapLoaded={{this.mapLoaded}}
  @mapReloaded={{this.mapReloaded}}
  as |map|
>
  …
</MapboxGl>
```

- The first render creates the map and calls `@mapLoaded(map)`.
- When the component goes away, the map's element is detached but the map is kept in the `map-cache` service.
- The next render with the same key moves the map into the new component, resizes it and calls `@mapReloaded(map, metadata)`, where `metadata` is the `@cacheMetadata` of the **previous** render. Compare it with the current one to decide what to refresh.
- `map.cache` is `true` in the block.

On a cached map, layers and controls that leave the template are hidden instead of removed, and shown again when they render again; sources are kept. That is what makes the next render instant.

Don't render two components with the same `@cacheKey` at the same time: there is only one map.

To drop a cached map, remove it from the service and the map:

```js
const cached = this.mapCache.getMap('project-map');
this.mapCache.deleteMap('project-map');
cached?.mapLoader.map?.remove();
```
