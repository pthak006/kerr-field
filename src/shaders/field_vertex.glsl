uniform float uTransition;
uniform float uEmbeddingDepth;
uniform float uTime;

attribute float aEmbeddingZ;
attribute float aRadius;
attribute float aKretschmann;
attribute float aFrameDrag;

varying float vRadius;
varying float vKretschmann;
varying float vFrameDrag;
varying vec3 vWorldPos;
varying vec3 vNormal;

void main() {
  vec3 pos = position;
  pos.y = mix(0.0, aEmbeddingZ * uEmbeddingDepth, uTransition);

  vRadius = aRadius;
  vKretschmann = aKretschmann;
  vFrameDrag = aFrameDrag;
  vWorldPos = (modelMatrix * vec4(pos, 1.0)).xyz;
  vNormal = normalMatrix * normal;

  gl_Position = projectionMatrix * modelViewMatrix * vec4(pos, 1.0);
}
