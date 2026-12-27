#version 440
// Body and shadow of the main pill: a bar and a belly fused like a liquid, so the pill can
// melt from one shape into another. Same technique as liquid.frag.
// Compile after editing, from the chillpill folder:
//   /usr/lib64/qt6/bin/qsb --qt6 -o share/shaders/mass.frag.qsb share/shaders/mass.frag

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
  mat4 qt_Matrix;
  float qt_Opacity;
  float bond;       // reach of the fusion in px, 0 = plain union
  float barR;
  float bellyR;
  float shadow;     // 0..1
  float unit;
  float rim;        // width of the light edge
  vec2 size;
  vec4 bar;         // center x, center y, half width, half height
  vec4 belly;
  vec4 surface;     // premultiplied, like every color Qt passes
  vec4 edge;
};

float roundBox(vec2 p, vec4 b, float r) {
  r = min(r, min(b.z, b.w));
  vec2 q = abs(p - b.xy) - b.zw + r;
  return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

float mass(vec2 p) {
  float a = roundBox(p, bar, barR);
  float b = roundBox(p, belly, bellyR);
  if (bond < 0.01) return min(a, b);
  float h = max(bond - abs(a - b), 0.0) / bond;
  float d = min(a, b) - h * h * bond * 0.25;
  // it only swells downwards: the pill's top and sides are the limit (there is no room
  // between it and the screen's edge)
  float r = min(barR, min(bar.z, bar.w));
  float limit = roundBox(p, vec4(bar.x, bar.y - bar.w + 4000.0, bar.z, 4000.0), r);
  return max(d, limit);
}

void main() {
  vec2 p = qt_TexCoord0 * size;
  float d = mass(p);
  float px = max(fwidth(d), 0.15);
  float body = clamp(0.5 - d / px, 0.0, 1.0);
  float fill = clamp(0.5 - (d + rim) / px, 0.0, 1.0);
  vec4 col = surface * fill + edge * (body - fill);

  // two shadows, both pushed down: a wide one that lifts it, a tight one that marks the edge
  float wide = 1.0 - smoothstep(-14.0 * unit, 20.0 * unit, mass(p - vec2(0.0, 8.0 * unit)));
  float tight = 1.0 - smoothstep(-4.0 * unit, 6.0 * unit, mass(p - vec2(0.0, 2.0 * unit)));
  float s = 1.0 - (1.0 - 0.5 * wide * wide) * (1.0 - 0.4 * tight * tight);
  col += vec4(0.0, 0.0, 0.0, s * shadow) * (1.0 - body);

  fragColor = col * qt_Opacity;
}
