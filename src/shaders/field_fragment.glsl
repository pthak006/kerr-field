precision highp float;

varying float vRadius;
varying float vKretschmann;
varying float vFrameDrag;
varying vec3 vWorldPos;
varying vec3 vNormal;

uniform float uHorizonRadius;
uniform float uErgoRadius;
uniform float uISCORadius;
uniform float uTime;
uniform float uTransition;

vec3 curvatureColor(float k) {
  vec3 c1 = vec3(0.05, 0.05, 0.2);   // deep blue: flat
  vec3 c2 = vec3(0.0, 0.5, 0.8);     // cyan: weak
  vec3 c3 = vec3(0.0, 0.8, 0.3);     // green: moderate
  vec3 c4 = vec3(1.0, 0.6, 0.0);     // orange: strong
  vec3 c5 = vec3(1.0, 0.1, 0.1);     // red: extreme

  if (k < 0.25) return mix(c1, c2, k / 0.25);
  if (k < 0.50) return mix(c2, c3, (k - 0.25) / 0.25);
  if (k < 0.75) return mix(c3, c4, (k - 0.50) / 0.25);
  return mix(c4, c5, (k - 0.75) / 0.25);
}

void main() {
  vec3 color = curvatureColor(vKretschmann);

  // Lighting
  vec3 lightDir = normalize(vec3(0.5, 1.0, 0.3));
  vec3 norm = normalize(vNormal);
  float diff = max(dot(norm, lightDir), 0.0) * 0.6 + 0.4;
  color *= diff;

  // Zone boundary lines
  float lw = 0.08;

  float hDist = abs(vRadius - uHorizonRadius);
  float hLine = 1.0 - smoothstep(0.0, lw, hDist);
  color = mix(color, vec3(1.0, 0.3, 0.0), hLine * 0.9);

  float eDist = abs(vRadius - uErgoRadius);
  float eLine = 1.0 - smoothstep(0.0, lw, eDist);
  color = mix(color, vec3(1.0, 0.8, 0.0), eLine * 0.8);

  float iDist = abs(vRadius - uISCORadius);
  float iLine = 1.0 - smoothstep(0.0, lw, iDist);
  color = mix(color, vec3(0.0, 1.0, 1.0), iLine * 0.8);

  // Pulsing glow on horizon
  float pulse = 0.5 + 0.5 * sin(uTime * 2.0);
  color += vec3(1.0, 0.3, 0.0) * hLine * pulse * 0.2;

  // Inner edge glow
  float edgeGlow = exp(-(vRadius - uHorizonRadius) * 2.0);
  color += vec3(1.0, 0.5, 0.0) * edgeGlow * 0.3 * uTransition;

  gl_FragColor = vec4(color, 0.95);
}
