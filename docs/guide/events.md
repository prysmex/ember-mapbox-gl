---
description: Listen to map, layer and popup events from templates; listeners go away with their block.
---

# Events

`map.on` listens to a [map event](https://docs.mapbox.com/mapbox-gl-js/api/map/#map-events) while it is rendered:

```gjs
{{map.on "click" this.clicked}}
{{map.on "moveend" this.saveView}}
```

The listener is removed when it leaves the template, and moved when the event name changes. The action always gets the latest function you pass, so it can be an arrow function or `(fn …)`.

## Layer events

With `layerId=`, the listener only fires for features of that layer, and the event has `features`:

```gjs
{{map.on "click" this.select layerId="places"}}
{{map.on "mouseenter" this.pointer layerId="places"}}
{{map.on "mouseleave" this.resetCursor layerId="places"}}
```

```js
select = (event) => {
  const [feature] = event.features;
  this.selected = feature.properties;
};
```

## Popup events

A popup's block gets `popup.on` for the popup's own events (`open`, `close`):

```gjs
<map.popup @lngLat={{this.lngLat}} as |popup|>
  {{popup.on "open" this.opened}}
</map.popup>
```

## `load`

The block renders after the map's `load` event. Use `@mapLoaded` on the map component instead of listening to `load`.

## Listeners that come and go

`map.on` inside `{{#if}}` listens only while the condition holds. [Drawing and editing](./drawing) uses this for drag listeners that exist only during a drag.
