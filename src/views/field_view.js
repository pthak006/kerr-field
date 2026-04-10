import * as THREE from 'three';
import { CSS2DObject } from 'three/addons/renderers/CSS2DRenderer.js';
import fieldVertexShader from '../shaders/field_vertex.glsl';
import fieldFragmentShader from '../shaders/field_fragment.glsl';
import {
  computeLogRadii, circumferentialRadius, computeEmbeddingHeight,
  outerHorizon, kerrISCO, ergosphereRadius, frameDragOmega,
  kretschmannEquatorial, normalizeKretschmann
} from '../physics/embedding.js';

const N_R = 128;
const N_PHI = 256;
const R_OUTER = 20.0;

export class FieldView {
  constructor() {
    this.group = new THREE.Group();
    this.group.visible = false;
    this.labelGroup = new THREE.Group();
    this.group.add(this.labelGroup);
    this.labels = [];
    this.mesh = null;
    this.wireframeMesh = null;
    this.ringMesh = null;

    this.uniforms = {
      uTransition: { value: 0.0 },
      uEmbeddingDepth: { value: 1.0 },
      uTime: { value: 0.0 },
      uHorizonRadius: { value: 2.0 },
      uErgoRadius: { value: 2.0 },
      uISCORadius: { value: 6.0 },
    };

    this._buildMesh(1.0, 0.7);
    this._buildRingSingularity(0.7);
  }

  _buildMesh(M, spin) {
    if (this.mesh) {
      this.group.remove(this.mesh);
      this.mesh.geometry.dispose();
      this.mesh.material.dispose();
    }
    if (this.wireframeMesh) {
      this.group.remove(this.wireframeMesh);
      this.wireframeMesh.geometry.dispose();
      this.wireframeMesh.material.dispose();
    }

    const a = spin * M;
    const rH = outerHorizon(M, a);
    const rMin = rH * 1.05;
    const rISCO_val = kerrISCO(M, a);
    const rErgo = ergosphereRadius(M, a);

    this.uniforms.uHorizonRadius.value = rH;
    this.uniforms.uErgoRadius.value = rErgo;
    this.uniforms.uISCORadius.value = rISCO_val;

    const radii = computeLogRadii(N_R, rMin, R_OUTER);
    const heights = computeEmbeddingHeight(radii, a, M);
    const KMax = kretschmannEquatorial(rMin, M);

    const geometry = new THREE.BufferGeometry();
    const positions = new Float32Array(N_R * N_PHI * 3);
    const embeddingZ = new Float32Array(N_R * N_PHI);
    const aRadius = new Float32Array(N_R * N_PHI);
    const aKretschmann = new Float32Array(N_R * N_PHI);
    const aFrameDrag = new Float32Array(N_R * N_PHI);

    for (let i = 0; i < N_R; i++) {
      const r = radii[i];
      const rho = circumferentialRadius(r, a, M) * 0.5;
      const z = heights[i];
      const K = normalizeKretschmann(kretschmannEquatorial(r, M), KMax);
      const omega = frameDragOmega(r, M, a);
      const omegaMax = frameDragOmega(rMin, M, a);
      const normOmega = omegaMax > 0 ? omega / omegaMax : 0;

      for (let j = 0; j < N_PHI; j++) {
        const idx = i * N_PHI + j;
        const phi = (j / N_PHI) * Math.PI * 2;
        const twist = omega * 5.0;
        const tp = phi + twist;

        positions[idx * 3] = rho * Math.cos(tp);
        positions[idx * 3 + 1] = 0;
        positions[idx * 3 + 2] = rho * Math.sin(tp);

        embeddingZ[idx] = z * 0.5;
        aRadius[idx] = r;
        aKretschmann[idx] = K;
        aFrameDrag[idx] = normOmega;
      }
    }

    const indices = [];
    for (let i = 0; i < N_R - 1; i++) {
      for (let j = 0; j < N_PHI; j++) {
        const a0 = i * N_PHI + j;
        const b0 = i * N_PHI + (j + 1) % N_PHI;
        const a1 = (i + 1) * N_PHI + j;
        const b1 = (i + 1) * N_PHI + (j + 1) % N_PHI;
        indices.push(a0, a1, b0, b0, a1, b1);
      }
    }

    geometry.setIndex(indices);
    geometry.setAttribute('position', new THREE.BufferAttribute(positions, 3));
    geometry.setAttribute('aEmbeddingZ', new THREE.BufferAttribute(embeddingZ, 1));
    geometry.setAttribute('aRadius', new THREE.BufferAttribute(aRadius, 1));
    geometry.setAttribute('aKretschmann', new THREE.BufferAttribute(aKretschmann, 1));
    geometry.setAttribute('aFrameDrag', new THREE.BufferAttribute(aFrameDrag, 1));
    geometry.computeVertexNormals();

    const material = new THREE.ShaderMaterial({
      vertexShader: fieldVertexShader,
      fragmentShader: fieldFragmentShader,
      uniforms: this.uniforms,
      side: THREE.DoubleSide,
      transparent: true,
    });

    this.mesh = new THREE.Mesh(geometry, material);
    this.group.add(this.mesh);
    this._buildWireframe(radii, heights, a, M);
    this._updateLabels(rH, rErgo, rISCO_val, a, M);
  }

  _buildWireframe(radii, heights, a, M) {
    const pts = [];
    const rMin = radii[0];
    for (let j = 0; j < N_PHI; j += 16) {
      const phi = (j / N_PHI) * Math.PI * 2;
      for (let i = 0; i < N_R - 1; i++) {
        const r1 = radii[i], r2 = radii[i + 1];
        const rho1 = circumferentialRadius(r1, a, M) * 0.5;
        const rho2 = circumferentialRadius(r2, a, M) * 0.5;
        const o1 = frameDragOmega(r1, M, a) * 5.0;
        const o2 = frameDragOmega(r2, M, a) * 5.0;
        pts.push(
          rho1 * Math.cos(phi + o1), heights[i] * 0.5, rho1 * Math.sin(phi + o1),
          rho2 * Math.cos(phi + o2), heights[i + 1] * 0.5, rho2 * Math.sin(phi + o2)
        );
      }
    }
    for (let i = 0; i < N_R; i += 8) {
      const r = radii[i];
      const rho = circumferentialRadius(r, a, M) * 0.5;
      const o = frameDragOmega(r, M, a) * 5.0;
      const z = heights[i] * 0.5;
      for (let j = 0; j < N_PHI; j++) {
        const p1 = (j / N_PHI) * Math.PI * 2 + o;
        const p2 = ((j + 1) % N_PHI / N_PHI) * Math.PI * 2 + o;
        pts.push(rho * Math.cos(p1), z, rho * Math.sin(p1),
                 rho * Math.cos(p2), z, rho * Math.sin(p2));
      }
    }
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.Float32BufferAttribute(pts, 3));
    const m = new THREE.LineBasicMaterial({ color: 0x00ffff, transparent: true, opacity: 0.25 });
    this.wireframeMesh = new THREE.LineSegments(g, m);
    this.group.add(this.wireframeMesh);
  }

  _buildRingSingularity(spin) {
    if (this.ringMesh) {
      this.group.remove(this.ringMesh);
      this.ringMesh.geometry.dispose();
      this.ringMesh.material.dispose();
    }
    if (spin < 0.01) return;
    const g = new THREE.TorusGeometry(spin * 0.3, 0.03, 16, 64);
    const m = new THREE.MeshBasicMaterial({ color: 0xffffff, transparent: true, opacity: 0.8 });
    this.ringMesh = new THREE.Mesh(g, m);
    this.ringMesh.rotation.x = Math.PI / 2;
    this.ringMesh.position.y = -5;
    this.group.add(this.ringMesh);
  }

  _updateLabels(rH, rErgo, rISCO, a, M) {
    for (const l of this.labels) this.labelGroup.remove(l);
    this.labels = [];
    const data = [
      { text: 'Outer Horizon (r+)', r: rH, color: '#ff4400' },
      { text: 'Ergosphere', r: rErgo, color: '#ffcc00' },
      { text: 'ISCO', r: rISCO, color: '#00ffff' },
    ];
    for (const d of data) {
      const div = document.createElement('div');
      div.className = 'zone-label';
      div.textContent = d.text;
      div.style.cssText = `color:${d.color};font:bold 11px monospace;background:rgba(0,0,0,0.6);padding:2px 6px;border-radius:3px;border:1px solid ${d.color}44;`;
      const label = new CSS2DObject(div);
      label.position.set(circumferentialRadius(d.r, a, M) * 0.5, 0, 0);
      this.labelGroup.add(label);
      this.labels.push(label);
    }
  }

  rebuild(M, spin) {
    this._buildMesh(M, spin);
    this._buildRingSingularity(spin);
  }

  setTransition(t) { this.uniforms.uTransition.value = t; }
  updateTime(t) { this.uniforms.uTime.value = t; }
  setWireframeVisible(v) { if (this.wireframeMesh) this.wireframeMesh.visible = v; }
  setWireframeOpacity(o) { if (this.wireframeMesh) this.wireframeMesh.material.opacity = o; }
  setLabelsVisible(v) { this.labelGroup.visible = v; }
  setEmbeddingDepth(d) { this.uniforms.uEmbeddingDepth.value = d; }
}
