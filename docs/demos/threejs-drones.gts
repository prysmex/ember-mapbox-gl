import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { hash } from '@ember/helper';
import { on } from '@ember/modifier';

import { MaplibreGl } from '@prysmex-engineering/ember-mapbox-gl/maplibre';
import { MercatorCoordinate } from 'maplibre-gl';
import * as THREE from 'three';

import type { CustomLayerInterface, CustomRenderMethodInput, Map, MapMouseEvent } from 'maplibre-gl';

/** Where the scene is anchored: the Flatiron, in Manhattan. Everything else is in meters from here. */
const ORIGIN: [number, number] = [-73.9897, 40.7411];
const MAX_DRONES = 80;
/** Drones are drawn larger than life, or they would be specks at city zoom levels. */
const DRONE_SCALE = 3.2;

/** One drone's flight: an ellipse around the origin, at its own altitude, speed and phase. */
interface Flight {
  id: number;
  radiusX: number;
  radiusZ: number;
  altitude: number;
  speed: number;
  phase: number;
  bob: number;
  hue: number;
}

function flight(id: number): Flight {
  // A small deterministic generator: the same fleet on every page load.
  const random = (n: number) => {
    const x = Math.sin(id * 12.9898 + n * 78.233) * 43758.5453;
    return x - Math.floor(x);
  };
  return {
    id,
    radiusX: 250 + random(1) * 1100,
    radiusZ: 200 + random(2) * 900,
    altitude: 180 + random(3) * 320,
    speed: (0.04 + random(4) * 0.08) * (random(5) > 0.5 ? 1 : -1),
    phase: random(6) * Math.PI * 2,
    bob: random(7) * Math.PI * 2,
    hue: random(8),
  };
}

const FLIGHTS = Array.from({ length: MAX_DRONES }, (_, i) => flight(i + 1));

/** The drone mesh: a body, four arms, four spinning rotors and a light. Not to scale (about 90 m). */
function droneMesh(color: THREE.Color): THREE.Group {
  const drone = new THREE.Group();
  const body = new THREE.Mesh(
    new THREE.BoxGeometry(8, 3.5, 11),
    new THREE.MeshStandardMaterial({ color: 0xe9ecf5, metalness: 0.3, roughness: 0.4 }),
  );
  drone.add(body);

  const armMaterial = new THREE.MeshStandardMaterial({ color: 0x3b3f4a, metalness: 0.4, roughness: 0.5 });
  const rotorMaterial = new THREE.MeshStandardMaterial({ color, emissive: color, emissiveIntensity: 0.5, transparent: true, opacity: 0.55 });
  for (const [x, z] of [[1, 1], [1, -1], [-1, 1], [-1, -1]] as const) {
    const arm = new THREE.Mesh(new THREE.BoxGeometry(14, 1.2, 1.6), armMaterial);
    arm.rotation.y = Math.atan2(z, x);
    arm.position.set(x * 5, 0.5, z * 5);
    drone.add(arm);

    const rotor = new THREE.Mesh(new THREE.CylinderGeometry(4.2, 4.2, 0.4, 20), rotorMaterial);
    rotor.position.set(x * 10, 2.2, z * 10);
    rotor.name = 'rotor';
    drone.add(rotor);
  }

  const light = new THREE.Mesh(
    new THREE.SphereGeometry(2.2, 16, 12),
    new THREE.MeshStandardMaterial({ color, emissive: color, emissiveIntensity: 2 }),
  );
  light.position.y = -2.6;
  drone.add(light);
  drone.scale.setScalar(DRONE_SCALE);
  return drone;
}

/**
 * The model matrix: from the scene's meters (x east, y up, z south) to the map's Mercator world,
 * anchored at ORIGIN.
 */
function modelMatrix(): THREE.Matrix4 {
  const origin = MercatorCoordinate.fromLngLat(ORIGIN, 0);
  const scale = origin.meterInMercatorCoordinateUnits();
  return new THREE.Matrix4()
    .makeTranslation(origin.x, origin.y, origin.z!)
    .scale(new THREE.Vector3(scale, -scale, scale))
    .multiply(new THREE.Matrix4().makeRotationAxis(new THREE.Vector3(1, 0, 0), Math.PI / 2));
}

/**
 * MapLibre 5 passes the camera matrix in `defaultProjectionData`; mapbox-gl passes the matrix
 * itself as the second argument of `render`.
 */
function cameraMatrix(args: CustomRenderMethodInput | number[]): ArrayLike<number> {
  return Array.isArray(args) || args instanceof Float32Array
    ? (args as number[])
    : args.defaultProjectionData.mainMatrix;
}

/** What the layer reads from the component on every frame. */
interface FleetState {
  count: number;
  speed: number;
  selected?: number;
}

/**
 * A Three.js scene as a custom layer: a plain object with `onAdd` and `render`. It shares the
 * map's WebGL context and depth buffer (`renderingMode: '3d'`), so the extruded buildings hide
 * the drones behind them. It reads the fleet's size, speed and selection from `state` on every
 * frame: changing them never re-adds the layer.
 */
function droneLayer(state: FleetState) {
  const scene = new THREE.Scene();
  const camera = new THREE.Camera();
  const model = modelMatrix();
  const drones: THREE.Group[] = [];
  const orbits: THREE.Line[] = [];
  let renderer: THREE.WebGLRenderer | undefined;
  let map: Map | undefined;
  let last = performance.now();
  let clock = 0;

  scene.add(new THREE.HemisphereLight(0xdde6ff, 0x30260f, 2.2));
  const sun = new THREE.DirectionalLight(0xffffff, 2.4);
  sun.position.set(300, 800, 400);
  scene.add(sun);

  for (const f of FLIGHTS) {
    const color = new THREE.Color().setHSL(0.55 + f.hue * 0.45, 0.85, 0.55);
    const drone = droneMesh(color);
    drone.userData.flight = f;
    drones.push(drone);
    scene.add(drone);

    // Its orbit, drawn as a faint ring at its altitude.
    const points = Array.from({ length: 97 }, (_, i) => {
      const a = (i / 96) * Math.PI * 2;
      return new THREE.Vector3(Math.cos(a) * f.radiusX, f.altitude, Math.sin(a) * f.radiusZ);
    });
    const orbit = new THREE.Line(
      new THREE.BufferGeometry().setFromPoints(points),
      new THREE.LineBasicMaterial({ color, transparent: true, opacity: 0.45 }),
    );
    orbits.push(orbit);
    scene.add(orbit);
  }

  const layer = {
    id: 'threejs-drones',
    type: 'custom',
    renderingMode: '3d',

    onAdd(m: Map, gl: WebGLRenderingContext | WebGL2RenderingContext) {
      map = m;
      // Three.js draws into the map's own canvas and context.
      renderer = new THREE.WebGLRenderer({ canvas: m.getCanvas(), context: gl, antialias: true });
      renderer.autoClear = false;
    },

    onRemove() {
      renderer?.dispose();
      renderer = undefined;
      map = undefined;
    },

    render(_gl: WebGLRenderingContext, args: CustomRenderMethodInput) {
      if (!renderer || !map) return;
      const now = performance.now();
      clock += ((now - last) / 1000) * state.speed;
      last = now;

      drones.forEach((drone, i) => {
        const f = drone.userData.flight as Flight;
        const visible = i < state.count;
        drone.visible = visible;
        orbits[i]!.visible = visible && (state.selected === undefined || state.selected === f.id);
        if (!visible) return;

        const angle = f.phase + clock * f.speed * 10;
        const x = Math.cos(angle) * f.radiusX;
        const z = Math.sin(angle) * f.radiusZ;
        drone.position.set(x, f.altitude + Math.sin(clock * 2 + f.bob) * 6, z);
        // Face the direction of travel.
        const direction = Math.sign(f.speed);
        drone.rotation.y = -Math.atan2(Math.cos(angle) * f.radiusZ * direction, -Math.sin(angle) * f.radiusX * direction);
        drone.scale.setScalar(DRONE_SCALE * (state.selected === f.id ? 1.8 : 1));
        drone.children.forEach((part) => {
          if (part.name === 'rotor') part.rotation.y += 0.9;
        });
      });

      camera.projectionMatrix = new THREE.Matrix4().fromArray(cameraMatrix(args)).multiply(model);
      camera.projectionMatrixInverse.copy(camera.projectionMatrix).invert();
      renderer.resetState();
      renderer.render(scene, camera);
      // Keep animating.
      map.triggerRepaint();
    },

    /** The drone under a point of the canvas, if any: a ray through the inverse camera matrix. */
    pick(x: number, y: number, width: number, height: number): Flight | undefined {
      const ndc = new THREE.Vector2((x / width) * 2 - 1, 1 - (y / height) * 2);
      const near = new THREE.Vector3(ndc.x, ndc.y, -1).applyMatrix4(camera.projectionMatrixInverse);
      const far = new THREE.Vector3(ndc.x, ndc.y, 1).applyMatrix4(camera.projectionMatrixInverse);
      const raycaster = new THREE.Raycaster(near, far.sub(near).normalize());
      const [hit] = raycaster.intersectObjects(drones.filter((d) => d.visible), true);
      let object: THREE.Object3D | null | undefined = hit?.object;
      while (object && !object.userData.flight) object = object.parent;
      return object?.userData.flight as Flight | undefined;
    },
  };
  return layer satisfies CustomLayerInterface & { pick: unknown };
}

/**
 * Where to insert 3D buildings: above every road and area (the last non-symbol layer) and under
 * the labels. Some styles put a few labels early in the stack, so the first label layer isn't it.
 */
function aboveRoads(map: Map): string | undefined {
  const layers = map.getStyle().layers;
  const last = layers.findLastIndex((layer) => layer.type !== 'symbol');
  return layers[last + 1]?.id;
}

// OpenMapTiles' buildings, extruded: they share the depth buffer with the drones.
const buildings = {
  id: 'drone-buildings',
  source: 'openmaptiles',
  'source-layer': 'building',
  type: 'fill-extrusion',
  minzoom: 13,
  paint: {
    'fill-extrusion-color': ['interpolate', ['linear'], ['get', 'render_height'], 0, '#222b4d', 100, '#34457f', 300, '#5a6fb8'],
    'fill-extrusion-height': ['get', 'render_height'],
    'fill-extrusion-base': ['get', 'render_min_height'],
    'fill-extrusion-opacity': 0.92,
  },
} as const;

export default class ThreejsDrones extends Component implements FleetState {
  @tracked count = 24;
  @tracked speed = 1;
  @tracked selected?: number;
  @tracked showDrones = true;
  @tracked labelLayerId?: string;

  // Created once: it reads `count`, `speed` and `selected` from this component on every frame.
  drones = droneLayer(this);

  get selectedFlight() {
    return FLIGHTS.find((f) => f.id === this.selected);
  }

  mapLoaded = (map: Map) => {
    // The style's own buildings (flat, and 3D in some styles) would cover ours: hide them.
    for (const id of ['building', 'building-3d']) {
      if (map.getLayer(id)) map.setLayoutProperty(id, 'visibility', 'none');
    }
    this.labelLayerId = aboveRoads(map);
  };

  pick = (event: MapMouseEvent) => {
    if (!this.showDrones) return;
    const canvas = event.target.getCanvas();
    const { x, y } = event.point;
    this.selected = this.drones.pick(x, y, canvas.clientWidth, canvas.clientHeight)?.id;
  };

  setCount = (event: Event) => (this.count = Number((event.target as HTMLInputElement).value));
  setSpeed = (event: Event) => (this.speed = Number((event.target as HTMLInputElement).value));
  toggle = () => {
    this.showDrones = !this.showDrones;
    this.selected = undefined;
  };

  <template>
    <MaplibreGl
      class="demo-map"
      @initOptions={{hash
        style="https://tiles.openfreemap.org/styles/dark"
        center=ORIGIN
        zoom=15
        pitch=60
        bearing=-28
        antialias=true
      }}
      @mapLoaded={{this.mapLoaded}}
      as |map|
    >
      {{map.on "click" this.pick}}
      {{#if this.labelLayerId}}
        <map.layer @layer={{buildings}} @before={{this.labelLayerId}} />
      {{/if}}
      {{#if this.showDrones}}
        {{! a Three.js scene, declared like any other layer: it goes away with this block }}
        <map.layer @layer={{this.drones}} />
      {{/if}}

      <div class="demo-panel">
        <label><input type="checkbox" checked={{this.showDrones}} {{on "change" this.toggle}} /> Three.js layer</label>
        <label>Drones <input type="range" min="1" max={{MAX_DRONES}} value={{this.count}} {{on "input" this.setCount}} /> {{this.count}}</label>
        <label>Speed <input type="range" min="0" max="4" step="0.1" value={{this.speed}} {{on "input" this.setSpeed}} /></label>
      </div>
      <div class="demo-panel demo-panel--bottom">
        {{#if this.selectedFlight}}
          <strong>Drone #{{this.selectedFlight.id}}</strong>
          flying at {{round this.selectedFlight.altitude}} m — click elsewhere to deselect
        {{else}}
          Click a drone to pick it (a Three.js raycast through the map's camera)
        {{/if}}
      </div>
    </MaplibreGl>
  </template>
}

function round(n: number) {
  return Math.round(n);
}

