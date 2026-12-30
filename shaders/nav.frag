#version 460 core
#include <flutter/runtime_effect.glsl>
precision highp float;

uniform vec2 uSize;
uniform float uTime;
uniform vec4 uA;   // lensX, lensStretch, hopX, hopY
uniform vec4 uB;   // hopSquash, notchX, notchSquash, pillLeft
uniform float uPillW;
uniform vec4 uIx;  // name-pill icon x positions
uniform vec4 uOn1; // glass lens: active icon amount (0..1)
uniform vec4 uOn2; // hop: icon inside the ball
uniform vec4 uOn3; // notch: icon inside the ball
uniform vec4 uOn4; // name pill active amounts
uniform vec4 uTh;  // theme (0 light, 1 dark), reveal radius, scroll, unused
out vec4 fragColor;

// All measurements follow the 390 x 844 design screen (y grows downward).
const float Y1 = 216.0, Y2 = 345.0, Y3 = 474.0, Y4 = 603.0;

float K = 1.0; // Theme at this pixel: 0 light, 1 dark.
float sat(float x) { return clamp(x, 0.0, 1.0); }
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float pick(vec4 v, int i) {
  if (i == 0) return v.x;
  if (i == 1) return v.y;
  if (i == 2) return v.z;
  return v.w;
}

float sdBox(vec2 p, vec2 b, float r) {
  vec2 q = abs(p) - b + r;
  return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
float sdEll(vec2 p, vec2 r) { return (length(p / r) - 1.0) * min(r.x, r.y); }
float smin(float a, float b, float k) {
  float h = sat(0.5 + 0.5 * (b - a) / k);
  return mix(b, a, h) - k * h * (1.0 - h);
}
float seg(vec2 p, vec2 a, vec2 b) {
  vec2 pa = p - a, ba = b - a;
  return length(pa - ba * sat(dot(pa, ba) / dot(ba, ba)));
}

// ---------- app feed ----------
vec3 hue(float h) {
  if (h < 1.0) return vec3(0.25, 0.55, 0.98);
  if (h < 2.0) return vec3(1.00, 0.58, 0.28);
  if (h < 3.0) return vec3(0.22, 0.74, 0.55);
  if (h < 4.0) return vec3(0.93, 0.36, 0.56);
  return vec3(0.55, 0.42, 0.95);
}

float fill(float d, float soft) { return 1.0 - smoothstep(-soft, soft, d); }

vec3 bg(vec2 p, float soft) {
  float e = max(soft, 0.6);
  vec3 page = mix(vec3(0.945, 0.950, 0.965), vec3(0.035, 0.035, 0.045), K);
  vec3 card = mix(vec3(1.0), vec3(0.095, 0.098, 0.118), K);
  vec3 line = mix(vec3(0.83, 0.84, 0.87), vec3(0.235, 0.240, 0.280), K);
  vec3 col = page;

  float y = p.y + uTh.z;
  float id = floor(y / 214.0);
  vec2 q = vec2(p.x, y - id * 214.0);
  float h = mod(id, 5.0);

  float dc = sdBox(q - vec2(195.0, 107.0), vec2(179.0, 98.0), 22.0);
  col *= 1.0 - mix(0.07, 0.0, K) * (1.0 - smoothstep(-4.0, 14.0, dc - 1.0)) * (1.0 - fill(dc, e));
  col = mix(col, card, fill(dc, e));

  // Photo-like artwork.
  vec2 m = q - vec2(195.0, 74.0);
  float di = sdBox(m, vec2(167.0, 54.0), 14.0);
  if (di < e) {
    vec3 a = hue(h), b = hue(mod(h + 2.0, 5.0));
    vec3 img = mix(a, b, sat(m.x / 330.0 + 0.5 + m.y / 200.0));
    img = mix(img, vec3(1.0, 0.93, 0.70), fill(length(m - vec2(92.0 - 40.0 * h, -16.0)) - 17.0, e));
    float hill1 = 14.0 + 17.0 * sin(m.x * 0.022 + h * 2.0) - m.y;
    float hill2 = 32.0 + 12.0 * sin(m.x * 0.037 + h * 4.0) - m.y;
    img = mix(img, a * 0.55, fill(hill1, e));
    img = mix(img, b * 0.38, fill(hill2, e));
    img *= mix(1.0, 0.80, K);
    col = mix(col, img, fill(di, e));
  }
  col = mix(col, hue(mod(h + 1.0, 5.0)), fill(length(q - vec2(45.0, 164.0)) - 13.0, e));
  col = mix(col, line * mix(0.80, 1.45, K), fill(sdBox(q - vec2(127.0, 157.0), vec2(61.0, 4.5), 4.5), e));
  col = mix(col, line, fill(sdBox(q - vec2(162.0, 172.0), vec2(96.0, 3.5), 3.5), e));
  col = mix(col, line, fill(sdBox(q - vec2(343.0, 163.0), vec2(19.0, 9.0), 9.0), e));
  return col;
}

// ---------- glass ----------
float shape(int id, vec2 p) {
  if (id == 0) return sdBox(p - vec2(195.0, Y1), vec2(189.0, 37.0), 26.0);
  if (id == 1) return sdBox(p - vec2(195.0, Y2), vec2(189.0, 37.0), 26.0);
  if (id == 2) {
    float bar = sdBox(p - vec2(195.0, Y3), vec2(189.0, 37.0), 26.0);
    float bump = sdEll(p - vec2(uB.y, Y3 - 36.0), vec2(31.0 + 10.0 * uB.z, 29.0 - 6.0 * uB.z));
    return smin(bar, bump, 16.0);
  }
  if (id == 3) return sdBox(p - vec2(195.0, Y4), vec2(189.0, 37.0), 26.0);
  if (id == 4) {
    float st = uA.y;
    return sdBox(p - vec2(uA.x, Y1), vec2(39.0 * (1.0 + st), 31.5 * (1.0 - st * 0.28)), 28.0 * (1.0 - st * 0.2));
  }
  if (id == 5) return sdEll(p - vec2(uA.z, uA.w), vec2(25.0 * (1.0 + uB.x * 0.45), 24.0 * (1.0 - uB.x * 0.45)));
  if (id == 6) return sdEll(p - vec2(uB.y, Y3 - 37.0), vec2(24.0 * (1.0 + uB.z * 0.75), 24.0 * (1.0 - uB.z * 0.35)));
  return sdBox(p - vec2(uB.w + uPillW * 0.5, Y4), vec2(uPillW * 0.5, 30.0), 30.0);
}

vec2 grad(int id, vec2 p) {
  vec2 e = vec2(0.8, 0.0);
  vec2 g = vec2(shape(id, p + e.xy) - shape(id, p - e.xy), shape(id, p + e.yx) - shape(id, p - e.yx));
  return g / max(length(g), 1e-4);
}

// Light along the rim.
vec3 rim(vec3 col, float d, vec2 n, float power) {
  float inside = max(-d, 0.0);
  float edge = exp(-inside * 1.25);
  float lit = pow(abs(dot(n, normalize(vec2(-0.45, -0.90)))), 2.0);
  col = mix(col, vec3(1.0), sat(edge * (0.10 + 0.90 * lit) * mix(0.95, 0.42, K) * power));
  col = mix(col, vec3(0.0), edge * (1.0 - lit) * mix(0.13, 0.0, K));
  col += vec3(1.0) * exp(-inside / 6.0) * lit * mix(0.20, 0.045, K);
  return col;
}

void shadow(inout vec3 col, int id, vec2 p) {
  float d = shape(id, p - vec2(0.0, 8.0));
  if (d >= 20.0) return;
  col *= 1.0 - mix(0.17, 0.55, K) * (1.0 - smoothstep(-8.0, 20.0, d)) * step(0.0, shape(id, p));
}

void barGlass(inout vec3 col, int id, vec2 p) {
  shadow(col, id, p);
  float d = shape(id, p);
  float cover = 1.0 - smoothstep(-0.6, 0.6, d);
  if (cover <= 0.0) return;
  vec2 n = grad(id, p);
  float bend = pow(1.0 - sat(-d / 20.0), 2.2);
  vec2 off = n * bend * 26.0;
  vec3 c;
  c.r = bg(p - off * 0.92, 13.0).r;
  c.g = bg(p - off, 13.0).g;
  c.b = bg(p - off * 1.09, 13.0).b;
  // Milky (light) or smoky (dark) glass.
  vec3 frost = mix(vec3(0.985, 0.988, 0.998), vec3(0.125, 0.128, 0.155), K);
  c = mix(c, frost, mix(0.66, 0.58, K) - bend * 0.20);
  c = rim(c, d, n, 1.0);
  col = mix(col, c, cover);
}

// Lens and balls: clear glass.
void drop(inout vec3 col, int id, vec2 p, vec2 centre, vec3 tint, float tintA) {
  shadow(col, id, p);
  float d = shape(id, p);
  float cover = 1.0 - smoothstep(-0.6, 0.6, d);
  if (cover <= 0.0) return;
  vec2 n = grad(id, p);
  float bend = pow(1.0 - sat(-d / 14.0), 2.0);
  vec2 q = centre + (p - centre) * 0.84 - n * bend * 18.0;
  vec3 c;
  c.r = bg(q + n * bend * 5.0, 8.0).r;
  c.g = bg(q, 8.0).g;
  c.b = bg(q - n * bend * 6.0, 8.0).b;
  c = mix(c, col, 0.55);
  c = mix(c, vec3(1.0), mix(0.45, 0.09, K));
  c = mix(c, tint, tintA);
  c = rim(c, d, n, 1.15);
  vec2 hp = p - centre;
  c = mix(c, vec3(1.0), mix(0.20, 0.10, K) * (1.0 - smoothstep(-3.0, 9.0, sdEll(hp - vec2(-6.0, -13.0), vec2(15.0, 5.0)))));
  col = mix(col, c, cover);
}

// ---------- icons ----------
float iconD(int i, vec2 p) {
  if (i == 0) {
    float d = seg(p, vec2(-10.0, -1.0), vec2(0.0, -10.0));
    d = min(d, seg(p, vec2(0.0, -10.0), vec2(10.0, -1.0)));
    d = min(d, seg(p, vec2(-8.0, -2.5), vec2(-8.0, 10.0)));
    d = min(d, seg(p, vec2(8.0, -2.5), vec2(8.0, 10.0)));
    d = min(d, seg(p, vec2(-8.0, 10.0), vec2(8.0, 10.0)));
    d = min(d, seg(p, vec2(-3.0, 10.0), vec2(-3.0, 3.0)));
    d = min(d, seg(p, vec2(3.0, 10.0), vec2(3.0, 3.0)));
    return min(d, seg(p, vec2(-3.0, 3.0), vec2(3.0, 3.0)));
  }
  if (i == 1) {
    float d = abs(length(p - vec2(-2.0, -2.0)) - 7.6);
    return min(d, seg(p, vec2(3.6, 3.6), vec2(10.0, 10.0)));
  }
  if (i == 2) {
    float d = seg(p, vec2(-6.5, -10.0), vec2(6.5, -10.0));
    d = min(d, seg(p, vec2(6.5, -10.0), vec2(6.5, 10.0)));
    d = min(d, seg(p, vec2(6.5, 10.0), vec2(0.0, 5.0)));
    d = min(d, seg(p, vec2(0.0, 5.0), vec2(-6.5, 10.0)));
    return min(d, seg(p, vec2(-6.5, 10.0), vec2(-6.5, -10.0)));
  }
  float d = abs(length(p - vec2(0.0, -5.0)) - 4.8);
  d = min(d, seg(p, vec2(-8.5, 10.0), vec2(-8.0, 7.0)));
  d = min(d, seg(p, vec2(-8.0, 7.0), vec2(-4.0, 3.6)));
  d = min(d, seg(p, vec2(-4.0, 3.6), vec2(4.0, 3.6)));
  d = min(d, seg(p, vec2(4.0, 3.6), vec2(8.0, 7.0)));
  return min(d, seg(p, vec2(8.0, 7.0), vec2(8.5, 10.0)));
}

void icon(inout vec3 col, int i, vec2 p, vec2 c, vec3 tint, float alpha, float scale) {
  vec2 q = (p - c) / scale;
  if (max(abs(q.x), abs(q.y)) > 14.0 || alpha <= 0.001) return;
  float d = (iconD(i, q) - 1.15) * scale;
  col = mix(col, tint, (1.0 - smoothstep(-0.5, 0.6, d)) * alpha);
}

void main() {
  float sc = min(uSize.x / 390.0, uSize.y / 844.0);
  vec2 p = (FlutterFragCoord().xy - 0.5 * uSize) / sc + vec2(195.0, 422.0);

  K = length(p - vec2(352.0, 58.0)) < uTh.y ? uTh.x : 1.0 - uTh.x;
  vec3 ink = mix(vec3(0.07, 0.08, 0.11), vec3(1.0), K);
  vec3 accent = mix(vec3(0.04, 0.47, 1.0), vec3(0.18, 0.80, 0.72), K);

  vec3 col = bg(p, 0.0);
  // app header
  vec3 page = mix(vec3(0.945, 0.950, 0.965), vec3(0.035, 0.035, 0.045), K);
  col = mix(col, page, 1.0 - smoothstep(116.0, 146.0, p.y));
  // Chip behind each label.
  for (int i = 0; i < 4; i++) {
    float y = i == 0 ? 160.0 : i == 1 ? 271.0 : i == 2 ? 400.0 : 547.0;
    float w = i == 0 ? 49.0 : i == 1 ? 31.0 : i == 2 ? 55.0 : 49.0;
    float d = sdBox(p - vec2(6.0 + w, y), vec2(w, 10.0), 10.0);
    col = mix(col, page, 0.86 * (1.0 - smoothstep(-0.6, 0.6, d)));
  }
  // Chip behind the hint.
  col = mix(col, page, 0.88 * (1.0 - smoothstep(-0.6, 0.6, sdBox(p - vec2(195.0, 690.0), vec2(118.0, 14.0), 14.0))));

  // theme button
  float tb = length(p - vec2(352.0, 58.0)) - 19.0;
  col *= 1.0 - 0.12 * (1.0 - smoothstep(-6.0, 12.0, tb - 2.0)) * step(0.0, tb);
  col = mix(col, mix(vec3(1.0), vec3(0.13, 0.13, 0.16), K), 1.0 - smoothstep(-0.6, 0.6, tb));
  if (tb < 14.0) {
    vec2 m = p - vec2(352.0, 58.0);
    float moon = max(length(m) - 8.0, -(length(m - vec2(4.5, -3.5)) - 6.8));
    float sun = length(m) - 4.6;
    for (int i = 0; i < 8; i++) {
      float a = float(i) * 0.7853982;
      vec2 dir = vec2(cos(a), sin(a));
      sun = min(sun, seg(m, dir * 7.2, dir * 9.4) - 0.9);
    }
    float ic = K > 0.5 ? sun : moon;
    col = mix(col, ink, 1.0 - smoothstep(-0.5, 0.5, ic));
  }

  // 01 glass lens
  if (p.y > Y1 - 130.0 && p.y < Y1 + 80.0) {
  barGlass(col, 0, p);
  drop(col, 4, p, vec2(uA.x, Y1), vec3(1.0), mix(0.30, 0.04, K));
  for (int i = 0; i < 4; i++) {
    float on = pick(uOn1, i);
    icon(col, i, p, vec2(58.0 + 91.3 * float(i), Y1), mix(ink, mix(accent, vec3(1.0), K), on), mix(0.48, 1.0, on), 1.0 + 0.10 * on);
  }

  }

  // 02 hop
  if (p.y > Y2 - 130.0 && p.y < Y2 + 80.0) {
  barGlass(col, 1, p);
  for (int i = 0; i < 4; i++) {
    float on = pick(uOn2, i);
    icon(col, i, p, vec2(58.0 + 91.3 * float(i), Y2), ink, 0.48 * (1.0 - on), 1.0);
  }
  drop(col, 5, p, uA.zw, accent, 0.92);
  for (int i = 0; i < 4; i++) {
    icon(col, i, p, uA.zw, mix(vec3(1.0), vec3(0.02, 0.13, 0.13), K), pick(uOn2, i), 1.0);
  }

  }

  // 03 liquid notch
  if (p.y > Y3 - 130.0 && p.y < Y3 + 80.0) {
  barGlass(col, 2, p);
  for (int i = 0; i < 4; i++) {
    float on = pick(uOn3, i);
    icon(col, i, p, vec2(58.0 + 91.3 * float(i), Y3), ink, 0.48 * (1.0 - on), 1.0);
  }
  drop(col, 6, p, vec2(uB.y, Y3 - 37.0), mix(vec3(0.08, 0.09, 0.13), vec3(0.96, 0.97, 1.0), K), 0.90);
  for (int i = 0; i < 4; i++) {
    icon(col, i, p, vec2(uB.y, Y3 - 37.0), mix(vec3(1.0), vec3(0.06, 0.07, 0.10), K), pick(uOn3, i), 1.0);
  }

  }

  // 04 name pill
  if (p.y > Y4 - 130.0 && p.y < Y4 + 80.0) {
  barGlass(col, 3, p);
  drop(col, 7, p, vec2(uB.w + uPillW * 0.5, Y4), mix(vec3(0.04, 0.47, 1.0), vec3(0.94, 0.96, 1.0), K), 0.90);
  for (int i = 0; i < 4; i++) {
    float on = pick(uOn4, i);
    icon(col, i, p, vec2(pick(uIx, i), Y4), mix(ink, mix(vec3(1.0), vec3(0.05, 0.08, 0.12), K), on), mix(0.48, 1.0, on), 1.0);
  }

  }

  col += (hash(p * 3.0) - 0.5) * 0.008;
  fragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
}
