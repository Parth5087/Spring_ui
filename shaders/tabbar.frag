#version 460 core
#include <flutter/runtime_effect.glsl>
precision highp float;

uniform vec2 uSize;
uniform vec4 uA;   // lensX, press (0..1), stretch, scroll
uniform vec4 uTh;  // theme (0 light, 1 dark), reveal radius, 0, 0
uniform vec4 uCrop;   // band top (design y), logical width, logical height, design scale
uniform vec4 uAccent; // optional accent override; alpha 1 = use it, 0 = original
out vec4 fragColor;

// All measurements follow the 390 x 844 design screen (y downwards).
// This is the supplied Liquid Tab Bar shader with only two things
// removed: the background/feed is transparent outside the bar and its
// shadow (the feed is still sampled inside the glass for refraction,
// exactly as supplied), and the light/dark scene is gone -- uTh.x
// comes from the host app theme with the reveal radius held fully
// open. The widget crops the design canvas to the bar's band via uCrop.
float K;           // theme of this pixel: 0 light, 1 dark
float A = 0.0;     // coverage alpha; 0 outside the bar and its shadow
const float AA = 0.45;

float box(vec2 p, vec2 h, float r) {
  vec2 q = abs(p) - h + r;
  return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
float seg(vec2 p, vec2 a, vec2 b) {
  vec2 pa = p - a, ba = b - a;
  return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0));
}
float fill(float d) { return 1.0 - smoothstep(-AA, AA, d); }
float barScale() { return 1.0 + 0.043 * uA.y; }

// ---- icons (centred on 0,0; 24pt) ----
float chat(vec2 p) {
  float ring = abs(length((p - vec2(0.3, -0.8)) * vec2(0.92, 1.03)) - 10.6);
  float d = min(seg(p, vec2(-8.2, 5.8), vec2(-10.6, 10.6)), seg(p, vec2(-10.6, 10.6), vec2(-4.0, 9.0)));
  if (p.x < -4.0 && p.y > 5.6) return d;   // ring opens by the tail
  return min(ring, d);
}
float news(vec2 p) {
  float d = abs(box(p - vec2(2.5, 0.0), vec2(9.5, 11.5), 3.2));
  float f = abs(box(p - vec2(-7.0, 3.0), vec2(4.6, 8.5), 3.0));
  if (p.x < -7.0) d = min(d, f);
  d = min(d, seg(p, vec2(-7.0, 11.5), vec2(-1.0, 11.5)));
  d = min(d, seg(p, vec2(-1.8, -5.2), vec2(6.8, -5.2)));
  return min(d, seg(p, vec2(-1.8, -0.2), vec2(2.4, -0.2)));
}
float bulb(vec2 p) {
  float d = p.y < 0.6 ? abs(length(p - vec2(0.0, -3.4)) - 8.3) : 99.0;
  vec2 m = vec2(abs(p.x), p.y);
  d = min(d, seg(m, vec2(7.4, 0.4), vec2(4.3, 5.2)));
  d = min(d, seg(m, vec2(4.3, 5.2), vec2(4.3, 9.0)));
  d = min(d, seg(p, vec2(-4.3, 7.0), vec2(4.3, 7.0)));
  return min(d, seg(p, vec2(-2.8, 11.0), vec2(2.8, 11.0)));
}
float tick(vec2 p) {
  float d = abs(box(p, vec2(10.6, 10.6), 3.8));
  d = min(d, seg(p, vec2(-4.8, 0.2), vec2(-1.4, 3.8)));
  return min(d, seg(p, vec2(-1.4, 3.8), vec2(5.0, -3.6)));
}
float buddy(vec2 p) {   // filled shape (abs for the outline)
  float head = length(p - vec2(0.0, -4.6)) - 6.0;
  float body = (length((p - vec2(0.0, 4.0)) / vec2(8.0, 6.6)) - 1.0) * 6.6;
  float h = clamp(0.5 + 0.5 * (body - head) / 4.0, 0.0, 1.0);
  float d = mix(body, head, h) - 4.0 * h * (1.0 - h);
  float feet = min(box(p - vec2(-2.8, 9.8), vec2(1.7, 2.0), 1.2), box(p - vec2(2.8, 9.8), vec2(1.7, 2.0), 1.2));
  return min(d, feet);
}
float group(vec2 p) {
  float front = buddy(p - vec2(3.0, 0.0));
  float back = abs(buddy(p - vec2(-4.6, -0.3)));
  if (front < 2.6) back = 99.0;
  return min(abs(front), back) + 0.3;   // slightly thinner line
}
float icons(vec2 p) {
  float s = barScale();
  float i = clamp(floor((p.x - 195.0) / (64.0 * s) + 2.5), 0.0, 4.0);
  vec2 q = (p - vec2(195.0 + (i - 2.0) * 64.0 * s, 794.0)) / s;
  if (abs(q.y) > 16.0 || abs(q.x) > 18.0) return 0.0;
  float d = i < 0.5 ? chat(q) : i < 1.5 ? news(q) : i < 2.5 ? bulb(q) : i < 3.5 ? tick(q) : group(q / 1.06) * 1.06;
  return fill((d - 1.45) * s);
}

// ---- chat bubbles (the feed behind the glass) ----
vec3 bubbles(vec2 p, vec3 bg, float soft) {
  float cy = p.y - uA.w;
  if (cy > 692.0) return bg;
  float m = mod(cy - 692.0, 262.0);      // 0..262, bottom to top
  vec3 grey = mix(vec3(0.914, 0.914, 0.925), vec3(0.15, 0.15, 0.16), K);
  vec3 blue = mix(vec3(0.04, 0.48, 1.0), vec3(0.04, 0.45, 0.95), K);
  vec3 c = bg;
  float a = 1.0 - smoothstep(-soft, soft, box(vec2(p.x - 123.0, m - 34.0), vec2(105.0, 26.0), 22.0));
  c = mix(c, grey, a);
  float b = 1.0 - smoothstep(-soft, soft, box(vec2(p.x - 279.0, m - 98.0), vec2(95.0, 30.0), 22.0));
  c = mix(c, blue, b);
  float e = 1.0 - smoothstep(-soft, soft, box(vec2(p.x - 93.0, m - 162.0), vec2(75.0, 22.0), 20.0));
  c = mix(c, grey, e);
  float f = 1.0 - smoothstep(-soft, soft, box(vec2(p.x - 249.0, m - 224.0), vec2(125.0, 26.0), 22.0));
  c = mix(c, blue, f);
  // text-like lines
  vec3 ink = mix(vec3(0.62), vec3(0.45), K);
  float l = min(box(vec2(p.x - 115.0, m - 27.0), vec2(80.0, 3.0), 3.0), box(vec2(p.x - 93.0, m - 41.0), vec2(58.0, 3.0), 3.0));
  l = min(l, box(vec2(p.x - 81.0, m - 162.0), vec2(46.0, 3.0), 3.0));
  c = mix(c, ink, 1.0 - smoothstep(-soft, soft, l));
  float w = min(box(vec2(p.x - 279.0, m - 98.0), vec2(70.0, 3.0), 3.0), box(vec2(p.x - 237.0, m - 224.0), vec2(92.0, 3.0), 3.0));
  c = mix(c, vec3(0.86, 0.93, 1.0), (1.0 - smoothstep(-soft, soft, w)) * 0.8);
  return mix(c, bg, 1.0 - smoothstep(120.0, 175.0, p.y));
}

vec3 panel(vec2 p, vec3 c, float d, vec3 tone) {
  float out_ = step(0.0, d);
  // soft shadow; its alpha is the coverage outside the bar
  float shadow = mix(0.050, 0.25, K) * out_ * exp(-max(d, 0.0) / 9.0);
  c *= 1.0 - shadow;
  A = max(A, shadow);
  if (d < AA) {
    vec3 frost = bubbles(p, mix(vec3(0.988), vec3(0.02), K), 16.0);
    vec3 g = mix(frost, tone, mix(0.90, 0.93, K));
    // inner edge light
    g += mix(0.010, 0.030, K) * exp(d / 7.0);
    c = mix(c, g, fill(d));
    A = max(A, fill(d));
  }
  return c;
}

// fine rim line: bright above/below, faint at the sides
vec3 rim(vec3 c, float d, vec2 local, float half_h) {
  float line = fill(abs(d + 0.55) - 0.45);
  float v = clamp(abs(local.y) / half_h, 0.0, 1.0);
  vec3 lc = mix(vec3(0.73 + 0.13 * v), vec3(0.20 + 0.22 * v * v), K);
  return mix(c, lc, line * 0.9);
}

vec3 scene(vec2 p) {
  vec3 bg = mix(vec3(0.988), vec3(0.020), K);
  vec3 c = bubbles(p, bg, 0.6);
  float s = barScale(), press = uA.y;

  // tab bar
  vec2 b = p - vec2(195.0, 794.0);
  if (abs(b.y) < 70.0) {
    vec2 h = vec2(174.3, 31.4) * s;
    float d = box(b, h, h.y);
    c = panel(p, c, d, mix(vec3(0.992), mix(vec3(0.147), vec3(0.205), press), K));
    c = rim(c, d, b, h.y);
    float pd = box(p - vec2(uA.x, 794.0), vec2(42.0, 27.0), 27.0);
    float rest = 1.0 - smoothstep(0.0, 0.5, press);
    vec3 pillTone = mix(mix(vec3(0.910), vec3(0.058), K), uAccent.rgb, uAccent.a * 0.35);
    c = mix(c, pillTone, fill(pd) * rest * fill(d));
    c = mix(c, mix(vec3(0.05), vec3(0.95), K), icons(p));
  }
  return c;
}

void main() {
  // Crop of the design canvas: the bar's band, centred horizontally.
  float k = max(uCrop.w, 0.01);
  vec2 logical = FlutterFragCoord().xy / uSize * uCrop.yz;
  vec2 p = vec2((logical.x - (uCrop.y - 390.0 * k) * 0.5) / k,
                uCrop.x + logical.y / k);
  K = length(p - vec2(352.0, 58.0)) < uTh.y ? uTh.x : 1.0 - uTh.x;

  float press = clamp(uA.y, 0.0, 1.15);
  float on = smoothstep(0.02, 0.45, press);
  vec2 h = mix(vec2(42.0, 27.0), vec2(52.5, 37.0), press);
  h *= vec2(1.0 + uA.z, 1.0 - uA.z * 0.45);
  vec2 ctr = vec2(uA.x, 794.0);
  vec2 q = p - ctr;
  float d = box(q, h, h.y);

  vec3 c;
  if (on > 0.0 && d < AA) {
    vec2 e = vec2(0.6, 0.0);
    vec2 n = vec2(box(q + e.xy, h, h.y) - box(q - e.xy, h, h.y), box(q + e.yx, h, h.y) - box(q - e.yx, h, h.y));
    n /= max(length(n), 0.0001);
    float edge = clamp(1.0 + d / 21.0, 0.0, 1.0);
    float bend = edge * edge * edge * 17.0 * on;
    vec2 base = ctr + q / (1.0 + 0.11 * on);      // magnifies the centre
    // colours split at the edge (dispersion)
    vec3 g;
    g.r = scene(base + n * bend * 0.86).r;
    g.g = scene(base + n * bend).g;
    g.b = scene(base + n * bend * 1.15).b;
    g += mix(-0.004, 0.018, K) * on;
    float top = n.y * n.y;
    float band = exp(-pow((d + 4.2) / 2.6, 2.0));
    vec3 hue = cos(6.2832 * (vec3(0.0, 0.33, 0.67) + q.x / 85.0 + d / 11.0 + step(0.0, q.y) * 0.5));
    g += hue * band * (0.25 + 0.75 * top) * mix(0.055, 0.085, K) * on;
    g += band * top * top * mix(0.0, 0.05, K) * on;
    float line = fill(abs(d + 0.6) - 0.5);
    g = mix(g, mix(vec3(0.68), vec3(0.06 + 0.30 * top), K), line * 0.85 * on);
    g += exp(-pow((d + 2.0) / 0.9, 2.0)) * top * mix(0.10, 0.14, K) * on;
    c = mix(scene(p), g, on * fill(d));
    A = max(A, on * fill(d));
  } else {
    c = scene(p);
    // shadow under the lifted lens
    float sd = box(q - vec2(0.0, 7.0), h, h.y);
    float lensShadow = mix(0.11, 0.35, K) * on *
        exp(-pow(max(sd, 0.0) / 9.0, 2.0)) * smoothstep(-1.0, 3.0, d);
    c *= 1.0 - lensShadow;
    A = max(A, lensShadow);
  }

  fragColor = vec4(clamp(c, 0.0, 1.0) * A, A);
}
