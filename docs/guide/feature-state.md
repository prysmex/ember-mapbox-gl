---
description: Style features by state (hover, selection) with feature-state expressions.
---

# Feature state

Feature state is per-feature data that paint expressions can read, without changing the source's data. It needs feature ids: give them in the data, or set `generateId: true` on a GeoJSON source.

```js
const states = { type: 'geojson', data: '/us_states.geojson', generateId: true };

const fills = {
  id: 'state-fills',
  type: 'fill',
  paint: {
    'fill-color': '#627BC1',
    'fill-opacity': ['case', ['boolean', ['feature-state', 'hover'], false], 1, 0.5],
  },
};
```

Set it from an event handler: the event's `target` is the map.

```js
hover = (event) => {
  const feature = event.features[0];
  event.target.setFeatureState({ source: 'states', id: feature.id }, { hover: true });
};
```

```gjs
<map.source @sourceId="states" @options={{states}} as |source|>
  <source.layer @layer={{fills}} />
</map.source>
{{map.on "mousemove" this.hover layerId="state-fills"}}
{{map.on "mouseleave" this.unhover layerId="state-fills"}}
```

Give the source a fixed `@sourceId`: `setFeatureState` needs it. Complete example: [Create a hover effect](../examples/hover-styles).
