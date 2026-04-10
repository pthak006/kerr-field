import { Vector3 } from 'three';
import { DEFAULTS } from './physics/constants.js';

export class BlackHoleCamera {
  constructor(domElement) {
    this.radius = DEFAULTS.cameraRadius;
    this.theta = DEFAULTS.cameraTheta;
    this.phi = DEFAULTS.cameraPhi;

    this._targetRadius = this.radius;
    this._targetTheta = this.theta;
    this._targetPhi = this.phi;
    this._resetting = false;
    this._dragging = false;
    this._lastX = 0;
    this._lastY = 0;
    this._pinchDist = 0;

    this._bind(domElement);
  }

  _bind(el) {
    el.addEventListener('mousedown', (e) => {
      this._dragging = true;
      this._lastX = e.clientX;
      this._lastY = e.clientY;
    });
    window.addEventListener('mousemove', (e) => {
      if (!this._dragging) return;
      const dx = e.clientX - this._lastX;
      const dy = e.clientY - this._lastY;
      this._lastX = e.clientX;
      this._lastY = e.clientY;
      this.theta -= dx * 0.005;
      this.phi = Math.max(0.05, Math.min(Math.PI - 0.05, this.phi + dy * 0.005));
      this._resetting = false;
    });
    window.addEventListener('mouseup', () => { this._dragging = false; });

    el.addEventListener('wheel', (e) => {
      e.preventDefault();
      this.radius = Math.max(3.0, Math.min(80.0, this.radius * (1 + e.deltaY * 0.001)));
      this._resetting = false;
    }, { passive: false });

    el.addEventListener('dblclick', () => {
      this._targetRadius = DEFAULTS.cameraRadius;
      this._targetTheta = DEFAULTS.cameraTheta;
      this._targetPhi = DEFAULTS.cameraPhi;
      this._resetting = true;
    });

    // Touch
    el.addEventListener('touchstart', (e) => {
      if (e.touches.length === 1) {
        this._dragging = true;
        this._lastX = e.touches[0].clientX;
        this._lastY = e.touches[0].clientY;
      } else if (e.touches.length === 2) {
        this._pinchDist = Math.hypot(
          e.touches[0].clientX - e.touches[1].clientX,
          e.touches[0].clientY - e.touches[1].clientY
        );
      }
    });
    el.addEventListener('touchmove', (e) => {
      e.preventDefault();
      if (e.touches.length === 1 && this._dragging) {
        const dx = e.touches[0].clientX - this._lastX;
        const dy = e.touches[0].clientY - this._lastY;
        this._lastX = e.touches[0].clientX;
        this._lastY = e.touches[0].clientY;
        this.theta -= dx * 0.005;
        this.phi = Math.max(0.05, Math.min(Math.PI - 0.05, this.phi + dy * 0.005));
      } else if (e.touches.length === 2) {
        const dist = Math.hypot(
          e.touches[0].clientX - e.touches[1].clientX,
          e.touches[0].clientY - e.touches[1].clientY
        );
        const delta = this._pinchDist - dist;
        this.radius = Math.max(3.0, Math.min(80.0, this.radius * (1 + delta * 0.005)));
        this._pinchDist = dist;
      }
    }, { passive: false });
    el.addEventListener('touchend', () => { this._dragging = false; });
  }

  update() {
    if (this._resetting) {
      this.radius += (this._targetRadius - this.radius) * 0.08;
      this.theta += (this._targetTheta - this.theta) * 0.08;
      this.phi += (this._targetPhi - this.phi) * 0.08;
      if (Math.abs(this.radius - this._targetRadius) < 0.01 &&
          Math.abs(this.theta - this._targetTheta) < 0.001 &&
          Math.abs(this.phi - this._targetPhi) < 0.001) {
        this._resetting = false;
      }
    }
  }

  getPosition() {
    return new Vector3(
      this.radius * Math.sin(this.phi) * Math.cos(this.theta),
      this.radius * Math.cos(this.phi),
      this.radius * Math.sin(this.phi) * Math.sin(this.theta)
    );
  }

  getUniforms() {
    const pos = this.getPosition();
    const dir = pos.clone().negate().normalize();
    return { cameraPos: pos, cameraDir: dir, cameraUp: new Vector3(0, 1, 0) };
  }
}
