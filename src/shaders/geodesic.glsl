// Null geodesic integration via Velocity Verlet (symplectic)
// in Kerr-Schild Cartesian coordinates
// Spin axis = y, equatorial plane = xz
// Hamiltonian gradients computed via dual-number automatic differentiation

struct HitResult {
  int hitType;          // 0 = escaped, 1 = horizon, 2 = disk
  vec3 finalDir;        // exit ray direction (for background stars)
  float diskR;          // radial coordinate at first disk hit
  float diskPhi;        // azimuthal angle at first disk hit
  int numOrbits;        // number of half-orbits (photon ring order)
  float totalDeflection;// cumulative bending angle
  vec3 accumColor;      // accumulated disk emission from multiple crossings
  float accumAlpha;     // accumulated opacity
};

HitResult traceGeodesic(vec3 ro, vec3 rd, float M, float a, float quality,
                        float baseTemp, float density, float diskSpeed,
                        float time, bool showDisk, bool showPhotonRing) {
  HitResult result;
  result.hitType = 0;
  result.finalDir = rd;
  result.diskR = 0.0;
  result.diskPhi = 0.0;
  result.numOrbits = 0;
  result.totalDeflection = 0.0;
  result.accumColor = vec3(0.0);
  result.accumAlpha = 0.0;

  float rH = outerHorizon(M, a);
  int MAX_STEPS = int(300.0 * quality);

  // 4-position: x = (t, x, y, z)
  vec4 x = vec4(0.0, ro);

  // Compute initial covariant momentum for a null geodesic
  // We choose spatial direction rd and solve for p_0 so that H = 0 (null ray)
  float r0 = cartesianToR(ro, a);
  float f0 = kerrSchild_f(ro, r0, M, a);
  vec4 l0 = kerrSchild_l(ro, r0, a);

  // Set spatial momentum: p_i = rd_i (spatial direction is the ray direction)
  // Then solve H = 0.5*(eta^{mn} p_m p_n - f*(l^m p_m)^2) = 0 for p_0
  //
  // Expanding: -p0^2 + |p_s|^2 - f*(-p0 + l_s.p_s)^2 = 0
  // Let L = l_s.p_s = dot(l0.yzw, rd)
  // -(1+f)*p0^2 + 2f*L*p0 + (|rd|^2 - f*L^2) = 0
  // Quadratic: A*p0^2 + B*p0 + C = 0
  float L = dot(l0.yzw, rd);
  float A = -(1.0 + f0);
  float B = 2.0 * f0 * L;
  float C = dot(rd, rd) - f0 * L * L;
  float disc = B * B - 4.0 * A * C;
  // Take the solution corresponding to ingoing photon (negative p_0 for future-directed)
  float p0 = (-B - sqrt(max(disc, 0.0))) / (2.0 * A);

  vec4 p = vec4(p0, rd);

  float prevY = x.z;  // y-component of spatial position (spin axis)
  vec3 prevDir = rd;
  int diskHits = 0;

  for (int step = 0; step < 600; step++) {
    if (step >= MAX_STEPS) break;

    float r = cartesianToR(x.yzw, a);

    // --- Check horizon ---
    if (r < rH * 1.02) {
      result.hitType = (diskHits > 0) ? 2 : 1;
      return result;
    }

    // --- Check escape ---
    if (r > 50.0 * M) {
      vec4 vel = hamiltonianGradP(x, p, M, a);
      result.finalDir = normalize(vel.yzw);
      result.hitType = (diskHits > 0) ? 2 : 0;
      return result;
    }

    // --- Adaptive step size ---
    // Large steps in the far field (weak curvature) to quickly reach the BH,
    // small steps near the photon sphere/horizon for precision.
    // At r=20: h≈0.4 (traverse empty space fast)
    // At r=5:  h≈0.12 (moderate curvature)
    // At r=3:  h≈0.07 (near photon sphere, need accuracy)
    // At r=1.5: h≈0.04 (near horizon)
    float h = 0.4 * clamp(r * 0.06, 0.015, 1.0);

    // --- Velocity Verlet integration ---
    // Step 1: half-kick to momentum using dual-number autodiff gradient
    //   dp_mu/dl = -dH/dx^mu
    //   dp_0/dl = 0 (stationarity, skip t-component)
    vec3 gradX = dualHamiltonianGradX(x, p, M, a);
    p.yzw -= 0.5 * h * gradX;

    // Step 2: full drift of position using velocity from momentum
    vec4 vel = hamiltonianGradP(x, p, M, a);
    x += h * vel;

    // Step 3: second half-kick to momentum
    gradX = dualHamiltonianGradX(x, p, M, a);
    p.yzw -= 0.5 * h * gradX;

    // --- Track deflection ---
    vec3 currentDir = normalize(vel.yzw);
    float cosA = clamp(dot(currentDir, prevDir), -1.0, 1.0);
    result.totalDeflection += acos(cosA);
    prevDir = currentDir;

    // Count half-orbits
    if (result.totalDeflection > float(result.numOrbits + 1) * 3.14159265) {
      result.numOrbits++;
    }

    // --- Disk crossing detection ---
    float currentY = x.z;  // y = spin axis = x[2] in 4-vector
    if (showDisk && prevY * currentY < 0.0) {
      // Linear interpolation to find crossing point
      float frac = abs(prevY) / max(abs(prevY) + abs(currentY), 1e-6);
      vec3 crossPos = mix(x.yzw - h * vel.yzw, x.yzw, frac);
      crossPos.y = 0.0;  // exactly equatorial

      float crossR = cartesianToR(crossPos, a);
      float rISCO = kerrISCO(M, a);

      if (crossR > rISCO * 0.95 && crossR < 15.0 * M) {
        float crossPhi = atan(crossPos.z, crossPos.x);

        // Compute emission at this crossing
        vec3 emission = computeDiskEmission(
          crossR, crossPhi, M, a, currentDir,
          baseTemp, density, diskSpeed, time,
          diskHits, showPhotonRing
        );

        // Alpha-composite: accumulate color
        float alpha = 0.75;
        result.accumColor += emission * (1.0 - result.accumAlpha);
        result.accumAlpha = min(result.accumAlpha + alpha * 0.5, 1.0);

        if (diskHits == 0) {
          result.diskR = crossR;
          result.diskPhi = crossPhi;
        }
        diskHits++;

        // Stop after 3 crossings (diminishing returns)
        if (diskHits >= 3 || result.accumAlpha > 0.95) {
          result.hitType = 2;
          result.finalDir = currentDir;
          return result;
        }
      }
    }
    prevY = currentY;
  }

  // Ray didn't terminate — treat as escape
  vec4 vel = hamiltonianGradP(x, p, M, a);
  result.finalDir = normalize(vel.yzw);
  result.hitType = (diskHits > 0) ? 2 : 0;
  return result;
}
