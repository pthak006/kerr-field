precision highp float;

uniform float iTime;
uniform vec2 iResolution;
uniform float uMass;
uniform float uSpin;
uniform float uTemp;
uniform float uDensity;
uniform float uDiskSpeed;
uniform float uQuality;
uniform float uBloom;
uniform bool uShowDisk;
uniform bool uShowPhotonRing;
uniform bool uShowJets;
uniform bool uShowErgosphere;
uniform vec3 cameraPos;
uniform vec3 cameraDir;
uniform vec3 cameraUp;

// Include order matters: dependencies first
#include "dual.glsl"
#include "kerr_metric.glsl"
#include "kerr_metric_dual.glsl"
#include "noise.glsl"
#include "accretion_disk.glsl"
#include "background.glsl"
#include "geodesic.glsl"
#include "tonemap.glsl"

void main() {
  vec2 uv = (gl_FragCoord.xy - 0.5 * iResolution) / iResolution.y;

  // Camera ray construction
  vec3 forward = normalize(cameraDir);
  vec3 right = normalize(cross(forward, cameraUp));
  vec3 up = cross(right, forward);
  float fov = 1.0;
  vec3 rd = normalize(forward * fov + uv.x * right + uv.y * up);
  vec3 ro = cameraPos;

  float M = uMass;
  float a = uSpin * M;

  // Trace null geodesic through Kerr spacetime
  HitResult hit = traceGeodesic(ro, rd, M, a, uQuality,
                                uTemp, uDensity, uDiskSpeed, iTime,
                                uShowDisk, uShowPhotonRing);

  vec3 color = vec3(0.0);

  if (hit.hitType == 1) {
    // Event horizon — pure black
    color = vec3(0.0);

  } else if (hit.hitType == 2) {
    // Accretion disk (accumulated from multiple equatorial crossings)
    color = hit.accumColor;
    // Blend background stars behind semi-transparent disk
    if (hit.accumAlpha < 0.95) {
      color += starFieldColor(hit.finalDir, hit.totalDeflection) * (1.0 - hit.accumAlpha);
    }

  } else {
    // Escaped to infinity — gravitationally lensed star field
    color = starFieldColor(hit.finalDir, hit.totalDeflection);
  }

  // Ergosphere overlay (subtle glowing boundary)
  if (uShowErgosphere) {
    float camR = length(cameraPos);
    float camTheta = acos(cameraPos.y / camR);
    float rErgo = ergosphereRadius(camTheta, M, a);
    float angDist = length(uv);
    float ergoAngular = rErgo / camR;
    float ergoDist = abs(angDist - ergoAngular);
    float ergoGlow = exp(-ergoDist * ergoDist * 500.0) * 0.3;
    color += vec3(1.0, 0.7, 0.2) * ergoGlow;
  }

  // Relativistic jets (conical emission along spin axis)
  if (uShowJets && hit.hitType == 0) {
    float jetAngle = abs(dot(normalize(hit.finalDir), vec3(0.0, 1.0, 0.0)));
    if (jetAngle > 0.95) {
      float jetIntensity = pow((jetAngle - 0.95) / 0.05, 2.0) * 0.5;
      jetIntensity *= exp(-length(cameraPos) * 0.02);
      color += vec3(0.3, 0.5, 1.0) * jetIntensity;
    }
  }

  // Post-processing: tonemapping + bloom + gamma
  color = postProcess(color, uBloom);

  gl_FragColor = vec4(color, 1.0);
}
