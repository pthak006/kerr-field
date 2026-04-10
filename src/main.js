import * as THREE from 'three';
import { CSS2DRenderer } from 'three/addons/renderers/CSS2DRenderer.js';
import { BlackHoleCamera } from './camera.js';
import { createGUI, updateFolderVisibility } from './gui.js';
import { NormalView } from './views/normal_view.js';
import { FieldView } from './views/field_view.js';
import { DEFAULTS } from './physics/constants.js';

// ---- State ----
const params = {
  mass: DEFAULTS.mass,
  spin: DEFAULTS.spin,
  temperature: DEFAULTS.temperature,
  density: DEFAULTS.density,
  diskSpeed: DEFAULTS.diskSpeed,
  quality: DEFAULTS.quality,
  bloom: DEFAULTS.bloom,
  showDisk: true,
  showPhotonRing: true,
  showJets: false,
  showErgosphere: false,
  frameDragScale: DEFAULTS.frameDragScale,
  showWireframe: true,
  wireframeOpacity: DEFAULTS.wireframeOpacity,
  showLabels: true,
  showGeodesics: false,
  embeddingDepth: DEFAULTS.embeddingDepth,
  mode: 'normal',
};

let transition = 0.0;
let prevSpin = params.spin;
let prevMass = params.mass;

// ---- Renderer ----
const renderer = new THREE.WebGLRenderer({
  antialias: false,
  powerPreference: 'high-performance',
});
renderer.setPixelRatio(1);
renderer.setSize(window.innerWidth, window.innerHeight);
renderer.setClearColor(0x000000);
document.body.appendChild(renderer.domElement);

// CSS2D for field view labels
const labelRenderer = new CSS2DRenderer();
labelRenderer.setSize(window.innerWidth, window.innerHeight);
labelRenderer.domElement.style.position = 'absolute';
labelRenderer.domElement.style.top = '0';
labelRenderer.domElement.style.pointerEvents = 'none';
document.body.appendChild(labelRenderer.domElement);

// ---- Scenes & Cameras ----
const orthoCamera = new THREE.OrthographicCamera(-1, 1, 1, -1, 0, 1);
const normalScene = new THREE.Scene();

const perspCamera = new THREE.PerspectiveCamera(60, window.innerWidth / window.innerHeight, 0.1, 200);
const fieldScene = new THREE.Scene();
fieldScene.add(new THREE.AmbientLight(0x404040));
fieldScene.add(new THREE.DirectionalLight(0xffffff, 0.8));

// ---- Views ----
const normalView = new NormalView();
normalScene.add(normalView.group);

const fieldView = new FieldView();
fieldScene.add(fieldView.group);

// ---- Camera ----
const camera = new BlackHoleCamera(renderer.domElement);

// ---- GUI ----
function toggleMode() {
  params.mode = params.mode === 'normal' ? 'field' : 'normal';
  updateFolderVisibility(gui, params.mode);
  document.getElementById('mode-label').textContent =
    params.mode === 'normal' ? 'Normal View' : 'Kerr Field View';
}
const gui = createGUI(params, toggleMode);

window.addEventListener('keydown', (e) => {
  if (e.key === 'Tab') { e.preventDefault(); toggleMode(); }
});

// ---- FPS ----
let frameCount = 0;
let lastFpsTime = performance.now();
const fpsEl = document.getElementById('info');

// ---- Animation ----
let startTime = performance.now();

function animate() {
  requestAnimationFrame(animate);

  const time = (performance.now() - startTime) * 0.001;

  camera.update();
  const camU = camera.getUniforms();

  // Smooth transition
  const target = params.mode === 'field' ? 1.0 : 0.0;
  transition += (target - transition) * 0.06;

  // Rebuild field view if params changed
  if (params.spin !== prevSpin || params.mass !== prevMass) {
    fieldView.rebuild(params.mass, params.spin);
    prevSpin = params.spin;
    prevMass = params.mass;
  }

  // Update field view
  fieldView.setWireframeVisible(params.showWireframe);
  fieldView.setWireframeOpacity(params.wireframeOpacity);
  fieldView.setLabelsVisible(params.showLabels);
  fieldView.setEmbeddingDepth(params.embeddingDepth);
  fieldView.setTransition(Math.max(transition, 0.001));
  fieldView.updateTime(time);

  // Update normal view
  normalView.updateParams(params);
  normalView.updateCamera(camU);
  normalView.updateTime(time);
  normalView.setResolution(renderer.domElement.width, renderer.domElement.height);

  // Render
  if (transition < 0.999) {
    normalView.group.visible = true;
    renderer.setClearColor(0x000000);
    renderer.render(normalScene, orthoCamera);
  }

  if (transition > 0.001) {
    fieldView.group.visible = true;
    const pos = camera.getPosition();
    perspCamera.position.copy(pos);
    perspCamera.lookAt(0, -2, 0);
    if (transition >= 0.999) renderer.setClearColor(0x0a0a1a);
    renderer.render(fieldScene, perspCamera);
    labelRenderer.render(fieldScene, perspCamera);
  }

  if (transition <= 0.001) {
    fieldView.group.visible = false;
    labelRenderer.domElement.style.display = 'none';
    renderer.setClearColor(0x000000);
  } else {
    labelRenderer.domElement.style.display = '';
  }
  if (transition >= 0.999) normalView.group.visible = false;

  // FPS
  frameCount++;
  const now = performance.now();
  if (now - lastFpsTime > 500) {
    const fps = Math.round(frameCount / ((now - lastFpsTime) / 1000));
    fpsEl.textContent = `FPS: ${fps} | ${params.mode === 'normal' ? 'Ray Tracing' : 'Field View'} | Drag to rotate, scroll to zoom`;
    frameCount = 0;
    lastFpsTime = now;
  }
}

// ---- Resize ----
window.addEventListener('resize', () => {
  const w = window.innerWidth, h = window.innerHeight;
  renderer.setSize(w, h);
  labelRenderer.setSize(w, h);
  perspCamera.aspect = w / h;
  perspCamera.updateProjectionMatrix();
});

animate();
