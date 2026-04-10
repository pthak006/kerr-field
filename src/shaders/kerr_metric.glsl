// Kerr metric in Kerr-Schild Cartesian coordinates
// Geometric units: G = c = 1
// Convention: spin axis = y, equatorial plane = xz

// ---- Scalar helper functions ----

float kerrDelta(float r, float M, float a) {
  return r * r - 2.0 * M * r + a * a;
}

float outerHorizon(float M, float a) {
  return M + sqrt(max(M * M - a * a, 0.0));
}

float innerHorizon(float M, float a) {
  return M - sqrt(max(M * M - a * a, 0.0));
}

float ergosphereRadius(float theta, float M, float a) {
  float ct = cos(theta);
  return M + sqrt(max(M * M - a * a * ct * ct, 0.0));
}

float kerrISCO(float M, float a) {
  float chi = clamp(a / M, -0.998, 0.998);
  float Z1 = 1.0 + pow(max(1.0 - chi * chi, 1e-4), 1.0 / 3.0)
            * (pow(1.0 + chi, 1.0 / 3.0) + pow(max(1.0 - chi, 1e-4), 1.0 / 3.0));
  float Z2 = sqrt(3.0 * chi * chi + Z1 * Z1);
  return M * (3.0 + Z2 - sqrt(max((3.0 - Z1) * (3.0 + Z1 + 2.0 * Z2), 0.0)));
}

float frameDragOmega(float r, float M, float a) {
  return (2.0 * M * a) / (r * (r * r + a * a) + 2.0 * M * a * a);
}

// ---- Kerr-Schild coordinate functions (standard float) ----

// Boyer-Lindquist r from Cartesian (x, y, z) where y is spin axis
// Solves: r^4 - (x^2+y^2+z^2 - a^2) r^2 - a^2 y^2 = 0
float cartesianToR(vec3 pos, float a) {
  float a2 = a * a;
  float w2 = dot(pos, pos) - a2;
  return sqrt(max(0.5 * (w2 + sqrt(w2 * w2 + 4.0 * a2 * pos.y * pos.y)), 1e-6));
}

// KS scalar: f = 2Mr^3 / (r^4 + a^2 y^2)
float kerrSchild_f(vec3 pos, float r, float M, float a) {
  float r2 = r * r;
  return (2.0 * M * r * r2) / (r2 * r2 + a * a * pos.y * pos.y);
}

// KS null covector: l_mu = (1, l_spatial)
// l_spatial = ( (rx + az)/(r^2+a^2), ry/(r^2+a^2), (rz - ax)/(r^2+a^2) )
vec4 kerrSchild_l(vec3 pos, float r, float a) {
  float invD = 1.0 / (r * r + a * a);
  return vec4(1.0,
    (r * pos.x + a * pos.z) * invD,
    r * pos.y * invD,
    (r * pos.z - a * pos.x) * invD
  );
}

// ---- Hamiltonian ----
// H = 0.5 * g^{mu nu} p_mu p_nu
// KS inverse: g^{mn} = eta^{mn} - f * l^m * l^n
// where l^0 = -1, l^i = l_i (spatial)

float computeHamiltonian(vec4 x, vec4 p, float M, float a) {
  float r = cartesianToR(x.yzw, a);
  float f = kerrSchild_f(x.yzw, r, M, a);
  vec4 l = kerrSchild_l(x.yzw, r, a);

  // eta^{mn} p_m p_n = -p0^2 + px^2 + py^2 + pz^2
  float eta_pp = -p.x * p.x + dot(p.yzw, p.yzw);

  // l^m p_m = (-1)*p0 + l_i * p_i = -p0 + dot(l_spatial, p_spatial)
  float lp = -p.x + dot(l.yzw, p.yzw);

  return 0.5 * (eta_pp - f * lp * lp);
}

// ---- Velocity from momentum (analytical) ----
// dx^m/dl = dH/dp_m = g^{mn} p_n

vec4 hamiltonianGradP(vec4 x, vec4 p, float M, float a) {
  float r = cartesianToR(x.yzw, a);
  float f = kerrSchild_f(x.yzw, r, M, a);
  vec4 l = kerrSchild_l(x.yzw, r, a);
  float lp = -p.x + dot(l.yzw, p.yzw);

  vec4 vel;
  vel.x = -p.x + f * lp;          // g^{00}p0 + g^{0i}pi
  vel.yzw = p.yzw - f * l.yzw * lp; // g^{i0}p0 + g^{ij}pj
  return vel;
}
