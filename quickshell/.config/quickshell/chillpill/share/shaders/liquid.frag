#version 440
// Two rounded boxes fused like a liquid (signed distance fields + smooth minimum).
// Compile after editing, from the chillpill folder:
//   /usr/lib64/qt6/bin/qsb --qt6 -o share/shaders/liquid.frag.qsb share/shaders/liquid.frag

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
  mat4 qt_Matrix;
  float qt_Opacity;
  float bond;       // reach of the fusion in px, 0 = two separate shapes
  float sourceR;
  float dropR;
  float shadow;     // 0..1
  float unit;
  vec2 size;
  vec4 source;      // center x, center y, half width, half height
  vec4 drop;
  vec4 surface;     // premultiplied, like every color Qt passes
  vec4 edge;
};

float roundBox(vec2 p, vec4 b, float r) {
  r = min(r, min(b.z, b.w));
  vec2 q = abs(p - b.xy) - b.zw + r;
  return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

float fuse(float a, float b, float k) {
  if (k < 0.01) return min(a, b);
  float h = max(k - abs(a - b), 0.0) / k;
  return min(a, b) - h * h * k * 0.25;
}

void main() {
  vec2 p = qt_TexCoord0 * size;
  float dSource = roundBox(p, source, sourceR);
  float dDrop = roundBox(p, drop, dropR);
  float d = fuse(dSource, dDrop, bond);

  float body = clamp(0.5 - d, 0.0, 1.0);
  // light edge, 1px inside the fused outline
  float rim = body * clamp(d + 1.5, 0.0, 1.0);
  vec4 col = surface * body;
  col = col * (1.0 - edge.a * rim) + edge * rim;

  // shadow of the drop, pushed down
  float dShadow = roundBox(p - vec2(0.0, 6.0 * unit), drop, dropR);
  float s = 1.0 - smoothstep(-8.0 * unit, 16.0 * unit, dShadow);
  col += vec4(0.0, 0.0, 0.0, s * s * 0.5 * shadow) * (1.0 - col.a);

  // this is drawn on top of the real pill: leave its inside alone and only repaint
  // its outline, so no line is left between the pill and the liquid
  col *= clamp(dSource + 2.5, 0.0, 1.0);

  fragColor = col * qt_Opacity;
}
