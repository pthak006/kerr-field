import * as THREE from 'three';
import vertexShader from '../shaders/vertex.glsl';
import fragmentShader from '../shaders/fragment.glsl';

export class NormalView {
  constructor() {
    this.group = new THREE.Group();

    this.uniforms = {
      iTime: { value: 0 },
      iResolution: { value: new THREE.Vector2() },
      uMass: { value: 1.0 },
      uSpin: { value: 0.7 },
      uTemp: { value: 8500 },
      uDensity: { value: 2.0 },
      uDiskSpeed: { value: 1.0 },
      uQuality: { value: 0.5 },
      uBloom: { value: 0.8 },
      uShowDisk: { value: true },
      uShowPhotonRing: { value: true },
      uShowJets: { value: false },
      uShowErgosphere: { value: false },
      cameraPos: { value: new THREE.Vector3(0, 10, 20) },
      cameraDir: { value: new THREE.Vector3(0, -0.5, -1).normalize() },
      cameraUp: { value: new THREE.Vector3(0, 1, 0) },
    };

    const geo = new THREE.PlaneGeometry(2, 2);
    this.material = new THREE.ShaderMaterial({
      vertexShader,
      fragmentShader,
      uniforms: this.uniforms,
      depthWrite: false,
      depthTest: false,
    });

    const mesh = new THREE.Mesh(geo, this.material);
    mesh.frustumCulled = false;
    this.group.add(mesh);
  }

  updateParams(params) {
    const u = this.uniforms;
    u.uMass.value = params.mass;
    u.uSpin.value = params.spin;
    u.uTemp.value = params.temperature;
    u.uDensity.value = params.density;
    u.uDiskSpeed.value = params.diskSpeed;
    u.uQuality.value = params.quality;
    u.uBloom.value = params.bloom;
    u.uShowDisk.value = params.showDisk;
    u.uShowPhotonRing.value = params.showPhotonRing;
    u.uShowJets.value = params.showJets;
    u.uShowErgosphere.value = params.showErgosphere;
  }

  updateCamera(cam) {
    this.uniforms.cameraPos.value.copy(cam.cameraPos);
    this.uniforms.cameraDir.value.copy(cam.cameraDir);
    this.uniforms.cameraUp.value.copy(cam.cameraUp);
  }

  updateTime(t) { this.uniforms.iTime.value = t; }

  setResolution(w, h) { this.uniforms.iResolution.value.set(w, h); }
}
