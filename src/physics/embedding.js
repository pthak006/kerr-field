// Kerr spacetime embedding diagram (equatorial slice)

export function computeLogRadii(N, rMin, rMax) {
  const r = new Float32Array(N);
  for (let i = 0; i < N; i++) r[i] = rMin * Math.pow(rMax / rMin, i / (N - 1));
  return r;
}

export function circumferentialRadius(r, a, M) {
  return Math.sqrt(r * r + a * a + 2 * M * a * a / r);
}

export function outerHorizon(M, a) {
  return M + Math.sqrt(Math.max(M * M - a * a, 0));
}

export function kerrISCO(M, a) {
  const chi = a / M;
  const Z1 = 1 + Math.pow(Math.max(1 - chi * chi, 1e-4), 1 / 3) *
    (Math.pow(1 + chi, 1 / 3) + Math.pow(Math.max(1 - chi, 1e-4), 1 / 3));
  const Z2 = Math.sqrt(3 * chi * chi + Z1 * Z1);
  return M * (3 + Z2 - Math.sqrt(Math.max((3 - Z1) * (3 + Z1 + 2 * Z2), 0)));
}

export function ergosphereRadius(M, a, theta = Math.PI / 2) {
  return M + Math.sqrt(Math.max(M * M - a * a * Math.cos(theta) ** 2, 0));
}

export function frameDragOmega(r, M, a) {
  return (2 * M * a) / (r * (r * r + a * a) + 2 * M * a * a);
}

export function computeEmbeddingHeight(radii, a, M) {
  const z = new Float32Array(radii.length);
  z[radii.length - 1] = 0;
  for (let i = radii.length - 2; i >= 0; i--) {
    const r = radii[i];
    const dr = radii[i + 1] - radii[i];
    const Delta = r * r - 2 * M * r + a * a;
    if (Delta <= 0) { z[i] = z[i + 1] + Math.abs(dr) * 2.0; continue; }
    const g_rr = r * r / Delta;
    const rho = circumferentialRadius(r, a, M);
    const drho_dr = (2 * r - 2 * M * a * a / (r * r)) / (2 * rho);
    const radicand = g_rr - drho_dr * drho_dr;
    if (radicand > 0) {
      z[i] = z[i + 1] - Math.sqrt(radicand) * dr;
    } else {
      z[i] = z[i + 1] - Math.sqrt(Math.abs(radicand)) * dr * 0.5;
    }
  }
  return z;
}

export function kretschmannEquatorial(r, M) {
  return 48 * M * M / Math.pow(r, 6);
}

export function normalizeKretschmann(K, KMax) {
  if (K <= 0 || KMax <= 0) return 0;
  return Math.min(Math.log(1 + K) / Math.log(1 + KMax), 1.0);
}
