vec3 ACESFilmic(vec3 x) {
  float a = 2.51;
  float b = 0.03;
  float c = 2.43;
  float d = 0.59;
  float e = 0.14;
  return clamp((x * (a * x + b)) / (x * (c * x + d) + e), 0.0, 1.0);
}

vec3 postProcess(vec3 color, float bloomIntensity) {
  // Bloom approximation: bright areas glow
  float lum = dot(color, vec3(0.2126, 0.7152, 0.0722));
  vec3 bloom = color * smoothstep(0.8, 2.5, lum) * bloomIntensity;
  color += bloom * 0.25;

  // Exposure + ACES tonemapping
  // Slightly lower exposure preserves color saturation in bright regions
  color = ACESFilmic(color * 0.9);

  // Slight saturation boost to counteract ACES desaturation at high values
  float grey = dot(color, vec3(0.2126, 0.7152, 0.0722));
  color = mix(vec3(grey), color, 1.15);

  // Gamma
  color = pow(max(color, vec3(0.0)), vec3(1.0 / 2.2));

  return color;
}
