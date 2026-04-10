// Dual-number versions of Kerr-Schild metric functions
// Used for automatic differentiation of the Hamiltonian
// Each function takes dual numbers and propagates derivatives exactly

// cartesianToR in dual arithmetic
// r^2 = 0.5 * (w2 + sqrt(w2^2 + 4*a^2*y^2))
// where w2 = x^2 + y^2 + z^2 - a^2
dual d_cartesianToR(dual px, dual py, dual pz, float a) {
  float a2 = a * a;
  // w2 = dot(pos,pos) - a^2 = px^2 + py^2 + pz^2 - a^2
  dual x2 = d_mul(px, px);
  dual y2 = d_mul(py, py);
  dual z2 = d_mul(pz, pz);
  dual sum = d_add(d_add(x2, y2), z2);
  dual w2 = d_addf(sum, -a2);

  // discriminant = w2^2 + 4*a^2*y^2
  dual w2sq = d_mul(w2, w2);
  dual ay2 = d_mulf(y2, 4.0 * a2);
  dual disc = d_add(w2sq, ay2);
  dual sqrtDisc = d_sqrt(d_max(disc, d_const(1e-12)));

  // r^2 = 0.5 * (w2 + sqrt(disc))
  dual r2 = d_mulf(d_add(w2, sqrtDisc), 0.5);
  return d_sqrt(d_max(r2, d_const(1e-12)));
}

// kerrSchild_f in dual arithmetic: f = 2Mr^3 / (r^4 + a^2 y^2)
dual d_kerrSchild_f(dual px, dual py, dual pz, dual r, float M, float a) {
  dual r2 = d_mul(r, r);
  dual r3 = d_mul(r2, r);
  dual r4 = d_mul(r2, r2);
  dual num = d_mulf(r3, 2.0 * M);
  dual a2y2 = d_mulf(d_mul(py, py), a * a);
  dual den = d_add(r4, a2y2);
  return d_div(num, den);
}

// kerrSchild_l spatial components in dual arithmetic
// lx = (r*x + a*z) / (r^2 + a^2)
// ly = r*y / (r^2 + a^2)
// lz = (r*z - a*x) / (r^2 + a^2)
void d_kerrSchild_lspatial(dual px, dual py, dual pz, dual r, float a,
                            out dual lx, out dual ly, out dual lz) {
  dual r2 = d_mul(r, r);
  dual denom = d_addf(r2, a * a);
  dual invD = d_recip(denom);

  // lx = (r*x + a*z) * invD
  lx = d_mul(d_add(d_mul(r, px), d_mulf(pz, a)), invD);
  // ly = r*y * invD
  ly = d_mul(d_mul(r, py), invD);
  // lz = (r*z - a*x) * invD
  lz = d_mul(d_sub(d_mul(r, pz), d_mulf(px, a)), invD);
}

// Full Hamiltonian in dual arithmetic
// H = 0.5 * (eta^{mn} p_m p_n - f * (l^m p_m)^2)
// p is constant (not differentiated), only x varies
dual d_computeHamiltonian(dual px, dual py, dual pz, vec4 p, float M, float a) {
  dual r = d_cartesianToR(px, py, pz, a);
  dual f = d_kerrSchild_f(px, py, pz, r, M, a);

  dual lx, ly, lz;
  d_kerrSchild_lspatial(px, py, pz, r, a, lx, ly, lz);

  // l^m p_m = -p0 + lx*p1 + ly*p2 + lz*p3
  // l^0 = -1 (constant), so l^0 * p0 = -p0 (constant part)
  dual lp = d_addf(d_dot3(lx, ly, lz, d_const(p.y), d_const(p.z), d_const(p.w)), -p.x);

  // eta part: -p0^2 + p1^2 + p2^2 + p3^2 (constant w.r.t. x)
  float eta_pp = -p.x * p.x + dot(p.yzw, p.yzw);

  // H = 0.5 * (eta_pp - f * lp^2)
  dual lp2 = d_mul(lp, lp);
  dual flp2 = d_mul(f, lp2);
  dual H = d_mulf(d_addf(d_neg(flp2), eta_pp), 0.5);

  return H;
}

// Compute dH/dx_i for i = 1,2,3 (spatial) using dual numbers
// Returns vec3 of exact partial derivatives
vec3 dualHamiltonianGradX(vec4 x, vec4 p, float M, float a) {
  vec3 grad;
  vec3 pos = x.yzw;

  // dH/dx (seed x-component)
  {
    dual px = d_var(pos.x);  // derivative seed
    dual py = d_const(pos.y);
    dual pz = d_const(pos.z);
    dual H = d_computeHamiltonian(px, py, pz, p, M, a);
    grad.x = H.der;
  }

  // dH/dy (seed y-component)
  {
    dual px = d_const(pos.x);
    dual py = d_var(pos.y);  // derivative seed
    dual pz = d_const(pos.z);
    dual H = d_computeHamiltonian(px, py, pz, p, M, a);
    grad.y = H.der;
  }

  // dH/dz (seed z-component)
  {
    dual px = d_const(pos.x);
    dual py = d_const(pos.y);
    dual pz = d_var(pos.z);  // derivative seed
    dual H = d_computeHamiltonian(px, py, pz, p, M, a);
    grad.z = H.der;
  }

  return grad;
}
