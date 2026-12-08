---
description: "Display a popup on click: the Mapbox GL JS example ported to ember-mapbox-gl, live."
---

# Display a popup on click

Port of Mapbox GL JS's [Display a popup on click](https://docs.mapbox.com/mapbox-gl-js/example/popup-on-click/) example. It runs here on MapLibre GL JS with free OpenFreeMap tiles; with `<MapboxGl>` and a Mapbox style the code is the same.

<EmberDemo name="popup-on-click" />

Click a place. The popup is a `map.popup` rendered while a place is selected: its block is the popup content, so it is a template, not an HTML string.

<<< @/demos/popup-on-click.gts
