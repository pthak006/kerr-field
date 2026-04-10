// Physically correct blackbody color approximation
// Based on CIE 1931 chromaticity + Planckian locus
// Returns LINEAR sRGB (pre-gamma)
vec3 blackbodyColor(float T) {
  // Clamp temperature
  T = clamp(T, 1000.0, 40000.0);
  float t = T / 100.0;

  vec3 color;

  // Red channel
  if (t <= 66.0) {
    color.r = 1.0;
  } else {
    float x = t - 60.0;
    color.r = clamp(1.2929 * pow(x, -0.1332), 0.0, 1.0);
  }

  // Green channel
  if (t <= 66.0) {
    color.g = clamp(0.3901 * log(t) - 0.6318, 0.0, 1.0);
  } else {
    float x = t - 60.0;
    color.g = clamp(1.1298 * pow(x, -0.0755), 0.0, 1.0);
  }

  // Blue channel
  if (t >= 66.0) {
    color.b = 1.0;
  } else if (t <= 19.0) {
    color.b = 0.0;
  } else {
    float x = t - 10.0;
    color.b = clamp(0.5432 * log(x) - 1.1862, 0.0, 1.0);
  }

  return color;
}

// Novikov-Thorne / Page-Thorne temperature profile
// Normalized so baseTemp = peak disk temperature
float diskTemperature(float r, float M, float a, float baseTemp) {
  float rISCO = kerrISCO(M, a);
  if (r < rISCO) return 0.0;
  // T^4 ~ (1/r^3) * (1 - sqrt(rISCO/r))
  float ratio = rISCO / r;
  float temp4 = (1.0 / (r * r * r)) * max(1.0 - sqrt(ratio), 0.0);

  // Compute peak of the profile for normalization
  // Peak occurs at r_peak ≈ (7/6)^2 * rISCO
  float rPeak = 1.3611 * rISCO;
  float ratioPeak = rISCO / rPeak;
  float temp4Peak = (1.0 / (rPeak * rPeak * rPeak)) * max(1.0 - sqrt(ratioPeak), 0.0);

  // Normalize so that T(r_peak) = baseTemp
  float normalizedTemp4 = temp4 / max(temp4Peak, 1e-10);
  return baseTemp * pow(max(normalizedTemp4, 0.0), 0.25);
}

// Compute disk emission at a given equatorial crossing point
vec3 computeDiskEmission(float r, float phi, float M, float a,
                         vec3 rayDir, float baseTemp, float density,
                         float diskSpeed, float time, int crossingIndex,
                         bool showPhotonRing) {
  float rISCO = kerrISCO(M, a);
  if (r < rISCO * 0.95 || r > 15.0 * M) return vec3(0.0);

  // Keplerian orbital velocity (prograde, includes frame-drag correction)
  float vKep = sqrt(M / r) / (1.0 + a * sqrt(M / (r * r * r)));
  vKep *= diskSpeed;

  // Gas velocity direction: circular orbit in xz plane, rotating around y
  float angularVel = diskSpeed * sqrt(M / (r * r * r));
  float rotPhi = phi + time * angularVel;
  vec3 gasVel = vKep * vec3(-sin(rotPhi), 0.0, cos(rotPhi));

  // Relativistic Doppler factor
  float beta = length(gasVel);
  float gamma = 1.0 / sqrt(max(1.0 - beta * beta, 1e-4));
  float cosAngle = dot(normalize(gasVel), normalize(rayDir));
  float D = 1.0 / (gamma * (1.0 - beta * cosAngle));

  // Gravitational redshift (Schwarzschild approximation)
  float gRed = sqrt(max(1.0 - 2.0 * M / r, 1e-4));

  // Combined frequency shift
  float totalShift = D * gRed;

  // Temperature with Doppler shift applied
  float T = diskTemperature(r, M, a, baseTemp) * totalShift;
  if (T < 500.0) return vec3(0.0);

  // Intensity scales as D^3 (relativistic beaming) — use D^2.5 for visual clarity
  float intensity = pow(max(totalShift, 0.0), 2.5);

  // Radial brightness profile: peaks near ISCO, falls off ~ 1/r
  float x_r = rISCO / r;
  float radialProfile = sqrt(x_r) * max(1.0 - sqrt(x_r), 0.0);
  radialProfile *= 1.5; // overall brightness scale

  // Turbulence
  vec3 noiseP = vec3(rotPhi * 2.0, log(r) * 3.0, time * 0.05);
  float turb = 0.7 + 0.5 * fbm(noiseP, 3);

  // Final emission
  vec3 emission = blackbodyColor(T) * intensity * radialProfile * turb * density;

  // Photon ring: higher-order images (crossing > 0) are boosted
  if (crossingIndex >= 1 && showPhotonRing) {
    emission *= 1.5 + 0.5 * float(crossingIndex);
  }

  return emission;
}
