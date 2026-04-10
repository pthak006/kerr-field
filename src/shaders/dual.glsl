// Dual number automatic differentiation
// A dual number (val, der) represents val + der·ε where ε² = 0
// Propagating through arithmetic gives exact first derivatives

struct dual {
  float val;
  float der;
};

dual d_const(float c) {
  return dual(c, 0.0);
}

dual d_var(float v) {
  return dual(v, 1.0);
}

dual d_make(float v, float d) {
  return dual(v, d);
}

dual d_add(dual a, dual b) {
  return dual(a.val + b.val, a.der + b.der);
}

dual d_sub(dual a, dual b) {
  return dual(a.val - b.val, a.der - b.der);
}

dual d_mul(dual a, dual b) {
  return dual(a.val * b.val, a.val * b.der + a.der * b.val);
}

dual d_div(dual a, dual b) {
  return dual(a.val / b.val, (a.der * b.val - a.val * b.der) / (b.val * b.val));
}

dual d_neg(dual a) {
  return dual(-a.val, -a.der);
}

dual d_sqrt(dual a) {
  float s = sqrt(max(a.val, 1e-10));
  return dual(s, a.der / (2.0 * s));
}

dual d_abs(dual a) {
  return dual(abs(a.val), a.der * sign(a.val));
}

dual d_max(dual a, dual b) {
  if (a.val >= b.val) return a;
  return b;
}

dual d_addf(dual a, float b) {
  return dual(a.val + b, a.der);
}

dual d_mulf(dual a, float b) {
  return dual(a.val * b, a.der * b);
}

dual d_divf(dual a, float b) {
  return dual(a.val / b, a.der / b);
}

// Reciprocal: 1/a
dual d_recip(dual a) {
  float inv = 1.0 / a.val;
  return dual(inv, -a.der * inv * inv);
}

// Dot product of 3 dual-number vectors
dual d_dot3(dual ax, dual ay, dual az, dual bx, dual by, dual bz) {
  return d_add(d_add(d_mul(ax, bx), d_mul(ay, by)), d_mul(az, bz));
}
