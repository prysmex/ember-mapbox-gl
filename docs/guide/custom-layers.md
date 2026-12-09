---
description: Render your own WebGL, or a whole Three.js scene, as a map layer declared in the template, sharing the map's camera and depth buffer.
---

# Custom layers and Three.js

A custom layer draws into the map's WebGL context with the map's camera. It can be raw WebGL or a whole Three.js scene. To the map it's a layer like any other: it has a place in the layer stack, so it can go under the labels, and with `renderingMode: '3d'` it shares the depth buffer with 3D buildings and terrain.

Use one to put 3D models, particles or shaders on the map. [Three.js: a drone fleet over Manhattan](../showcase/threejs-drones) is the complete example.

## Declaring one

A custom layer is an object with `id`, `type: 'custom'` and a `render` method, plus `onAdd` and `onRemove` if it needs them. Pass it to `map.layer` like any other layer:

```gjs
{{#if this.showModels}}
  <map.layer @layer={{this.modelLayer}} @before={{this.labelLayerId}} />
{{/if}}
```

`map.layer` adds it, moves it when `@before` changes, and removes it with its block. The map then calls its `onRemove`. After a new `@mapStyle`, the layer is added back and its `onAdd` runs again.

::: warning Write it as a plain object
`map.layer` copies the object you pass (it fills in defaults first), and the map calls the copy's methods. A plain object works, with or without `this`. A class instance doesn't: its prototype methods are lost in the copy. Code outside the layer (picking, say) can't reach what the map stores on the copy's `this`, so keep shared state in variables the functions close over:

```js
function modelLayer(state) {
  let renderer; // shared with the rest of your code
  return {
    id: 'models',
    type: 'custom',
    renderingMode: '3d',
    onAdd(map, gl) { renderer = createRenderer(map, gl); },
    render(gl, args) { renderer.draw(args, state); },
    onRemove() { renderer.dispose(); },
  };
}
```
:::

With TypeScript, `@layer` is typed as a style layer, so a custom layer needs a cast there for now.

## Three.js

Three.js can render into the map's canvas and context. The map's camera matrix is combined with a model matrix that places the scene on the map:

```js
import { MercatorCoordinate } from 'maplibre-gl';
import * as THREE from 'three';

const origin = MercatorCoordinate.fromLngLat([-73.9897, 40.7411], 0);
const scale = origin.meterInMercatorCoordinateUnits();
// Scene units are meters: x east, y up, z south.
const model = new THREE.Matrix4()
  .makeTranslation(origin.x, origin.y, origin.z)
  .scale(new THREE.Vector3(scale, -scale, scale))
  .multiply(new THREE.Matrix4().makeRotationX(Math.PI / 2));

function threeLayer(scene) {
  const camera = new THREE.Camera();
  let renderer, map;
  return {
    id: 'three',
    type: 'custom',
    renderingMode: '3d',
    onAdd(m, gl) {
      map = m;
      renderer = new THREE.WebGLRenderer({ canvas: m.getCanvas(), context: gl, antialias: true });
      renderer.autoClear = false; // the map has already drawn this frame
    },
    render(gl, args) {
      camera.projectionMatrix = new THREE.Matrix4().fromArray(cameraMatrix(args)).multiply(model);
      renderer.resetState(); // the map and Three.js share GL state
      renderer.render(scene, camera);
      map.triggerRepaint(); // only if the scene animates
    },
    onRemove() {
      renderer.dispose();
    },
  };
}
```

The camera matrix arrives differently in each library:

```js
// MapLibre 5: render(gl, { defaultProjectionData: { mainMatrix } })
// Mapbox GL JS: render(gl, matrix)
function cameraMatrix(args) {
  return Array.isArray(args) || args instanceof Float32Array ? args : args.defaultProjectionData.mainMatrix;
}
```

- **`renderer.resetState()` before each render.** Three.js and the map share the GL context, and each one assumes it knows the GL state.
- **`autoClear = false`.** Otherwise Three.js clears the map that was just drawn.
- **`triggerRepaint()` only while something moves.** Calling it from `render` asks the map for another frame, so the map redraws every frame for as long as it's called. A static scene doesn't need it.
- **One anchor per scene.** Positions are meters from the scene's origin, at the Mercator scale of the origin's latitude. That scale drifts slowly with latitude: fine for a city, not for a continent. Give far-apart objects their own anchor or their own layer.

## Ember state in the scene

Don't create the layer again when your state changes: that would rebuild the renderer and the scene. Give the layer a reference to the state and read it in `render`, which runs on every frame anyway:

```js
export default class Fleet extends Component {
  @tracked count = 24;
  layer = droneLayer(this); // reads this.count in render()

  <template>
    <map.layer @layer={{this.layer}} />
  </template>
}
```

A scene that doesn't animate needs a redraw when the state changes. Call `map.triggerRepaint()` from the action that changes it.

## Picking

The map can't tell you which Three.js object is under the mouse, but the camera matrix can. Invert it, and a pixel becomes a ray in the scene's coordinates:

```js
pick(x, y, width, height) {
  const inverse = camera.projectionMatrix.clone().invert();
  const ndc = [(x / width) * 2 - 1, 1 - (y / height) * 2];
  const near = new THREE.Vector3(ndc[0], ndc[1], -1).applyMatrix4(inverse);
  const far = new THREE.Vector3(ndc[0], ndc[1], 1).applyMatrix4(inverse);
  const raycaster = new THREE.Raycaster(near, far.sub(near).normalize());
  return raycaster.intersectObjects(scene.children, true)[0]?.object;
}
```

Call it from `{{map.on "click" this.pick}}`, with `event.point` and the canvas's CSS size.

## Raw WebGL

Without Three.js, a custom layer compiles its shaders in `onAdd` and draws in `render` with the matrix above. MapLibre's [custom style layer example](https://maplibre.org/maplibre-gl-js/docs/examples/add-a-custom-style-layer/) and Mapbox's [custom layer example](https://docs.mapbox.com/mapbox-gl-js/example/custom-style-layer/) work unchanged inside `map.layer`. MapLibre 5 also passes `shaderData` for writing shaders that work on the globe.

## Performance

- Build geometries and materials once, in `onAdd` or before. Move objects in `render`; don't create objects there.
- Use `InstancedMesh` for thousands of copies of the same model.
- Hide objects (`visible = false`) instead of removing and re-adding them.
- Dispose of geometries, materials and textures in `onRemove` if the layer can come and go.
