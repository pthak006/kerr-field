// Procedural star field with gravitational lensing amplification
vec3 proceduralStars(vec3 dir) {
  vec3 color = vec3(0.0);

  // Multiple star layers for density variation
  for (int layer = 0; layer < 3; layer++) {
    float scale = 150.0 + float(layer) * 120.0;
    vec3 grid = floor(dir * scale);
    vec3 f = fract(dir * scale) - 0.5;

    float h = fract(sin(dot(grid, vec3(127.1 + float(layer) * 17.3, 311.7, 74.7))) * 43758.5453);
    float threshold = 0.990 - float(layer) * 0.005;
    float brightness = step(threshold, h) * pow(h, 40.0) * (4.0 - float(layer) * 0.8);
    float star = brightness * exp(-dot(f, f) * 400.0);

    // Star color from blackbody temperature
    float starTemp = 3000.0 + h * 25000.0;
    color += blackbodyColor(starTemp) * star;
  }

  // Faint nebula / Milky Way glow
  float nebula = fbm(dir * 3.0, 4) * 0.03;
  color += vec3(0.06, 0.04, 0.10) * max(nebula, 0.0);
  // Milky Way band
  float band = exp(-pow(dir.y * 4.0, 2.0)) * 0.02;
  color += vec3(0.08, 0.06, 0.12) * band;

  return color;
}

vec3 starFieldColor(vec3 dir, float totalDeflection) {
  // Gravitational lensing amplifies brightness
  float amplification = 1.0 + 0.3 * totalDeflection;
  return proceduralStars(dir) * amplification;
}
