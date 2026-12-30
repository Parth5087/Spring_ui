#version 460 core
#include <flutter/runtime_effect.glsl>
precision highp float;

// Bar-only liquid glass for the four Spring UI glass navigation bars
// (Glass Lens, Hop, Liquid Notch, Name Pill). Extracted from the
// supplied Glass Navigation scene: the feed, background and theme
// reveal are gone, so outside the bar and its shadow this shader is
// transparent and the host app's own background shows through.
// Icons and labels are drawn by Flutter over the glass.

uniform vec4 uSize;     // render width/height, logical width/height
uniform vec4 uKindDark; // kind (0 lens, 1 hop, 2 notch, 3 pill), dark, scale, unused
uniform vec4 uAccent;   // palette accent colour
uniform vec4 uBar;      // bar x, top, width, height (logical pixels)
uniform vec4 uA;        // lensX, lensStretch, hopX, hopY
uniform vec4 uB;        // hopSquash, notchX, notchSquash, pillLeft
uniform float uPillW;
out vec4 fragColor;

float K = 1.0; // Theme: 0 light, 1 dark.
float S = 1.0; // Design scale (bar height / 74).

float sat(float x) { return clamp(x, 0.0, 1.0); }

float sdBox(vec2 p, vec2 b, float r) {
  vec2 q = abs(p) - b + r;
  return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
float sdEll(vec2 p, vec2 r) { return (length(p / r) - 1.0) * min(r.x, r.y); }
float smin(float a, float b, float k) {
  float h = sat(0.5 + 0.5 * (b - a) / k);
  return mix(b, a, h) - k * h * (1.0 - h);
}

vec2 barCentre() { return vec2(uBar.x + uBar.z * 0.5, uBar.y + uBar.w * 0.5); }

// Signed distance of one glass shape, in logical pixels.
// 0 bar (notch kind merges its bump), 1 lens, 2 hop ball,
// 3 notch ball, 4 name pill.
float shape(int id, vec2 p) {
  vec2 c = barCentre();
  if (id == 0) {
    float bar = sdBox(p - c, vec2(uBar.z * 0.5, uBar.w * 0.5), 26.0 * S);
    if (uKindDark.x > 1.5 && uKindDark.x < 2.5) {
      float bump = sdEll(
        p - vec2(uB.y, uBar.y + 1.0 * S),
        vec2((31.0 + 10.0 * uB.z) * S, (29.0 - 6.0 * uB.z) * S));
      return smin(bar, bump, 16.0 * S);
    }
    return bar;
  }
  if (id == 1) {
    float st = uA.y;
    return sdBox(
      p - vec2(uA.x, c.y),
      vec2(39.0 * (1.0 + st) * S, 31.5 * (1.0 - st * 0.28) * S),
      28.0 * (1.0 - st * 0.2) * S);
  }
  if (id == 2) {
    return sdEll(
      p - uA.zw,
      vec2(25.0 * (1.0 + uB.x * 0.45) * S, 24.0 * (1.0 - uB.x * 0.45) * S));
  }
  if (id == 3) {
    return sdEll(
      p - vec2(uB.y, uBar.y),
      vec2(24.0 * (1.0 + uB.z * 0.75) * S, 24.0 * (1.0 - uB.z * 0.35) * S));
  }
  return sdBox(
    p - vec2(uB.w + uPillW * 0.5, c.y),
    vec2(uPillW * 0.5, 30.0 * S),
    30.0 * S);
}

vec2 grad(int id, vec2 p) {
  vec2 e = vec2(0.8, 0.0);
  vec2 g = vec2(
    shape(id, p + e.xy) - shape(id, p - e.xy),
    shape(id, p + e.yx) - shape(id, p - e.yx));
  return g / max(length(g), 1e-4);
}

// Light along the rim, as in the supplied scene.
vec3 rim(vec3 col, float d, vec2 n, float power) {
  float inside = max(-d, 0.0);
  float edge = exp(-inside * 1.25 / S);
  float lit = pow(abs(dot(n, normalize(vec2(-0.45, -0.90)))), 2.0);
  col = mix(col, vec3(1.0),
    sat(edge * (0.10 + 0.90 * lit) * mix(0.95, 0.42, K) * power));
  col = mix(col, vec3(0.0), edge * (1.0 - lit) * mix(0.13, 0.0, K));
  col += vec3(1.0) * exp(-inside / (6.0 * S)) * lit * mix(0.20, 0.045, K);
  return col;
}

// Soft drop shadow under a shape, over transparency.
vec4 shadow(vec4 col, int id, vec2 p) {
  float d = shape(id, p - vec2(0.0, 8.0 * S));
  if (d >= 20.0 * S) return col;
  float a = mix(0.17, 0.55, K)
    * (1.0 - smoothstep(-8.0 * S, 20.0 * S, d))
    * step(0.0, shape(id, p));
  return vec4(mix(col.rgb, vec3(0.0), a), max(col.a, a));
}

// Frosted bar glass. Without a feed behind it, the refraction of the
// scene becomes a palette-tinted frost with the same rim light; the
// alpha lets the app background show through.
vec4 barGlass(vec4 col, vec2 p) {
  col = shadow(col, 0, p);
  float d = shape(0, p);
  float cover = 1.0 - smoothstep(-0.6, 0.6, d);
  if (cover <= 0.0) return col;
  vec2 n = grad(0, p);
  float bend = pow(1.0 - sat(-d / (20.0 * S)), 2.2);
  vec3 frost = mix(vec3(0.985, 0.988, 0.998), vec3(0.125, 0.128, 0.155), K);
  frost = mix(frost, uAccent.rgb, mix(0.06, 0.10, K) + bend * 0.08);
  frost = rim(frost, d, n, 1.0);
  float alpha = mix(0.80, 0.74, K) - bend * 0.12;
  return vec4(mix(col.rgb, frost, cover), max(col.a, cover * alpha));
}

// Lens and balls: clearer glass with a tint.
vec4 drop(vec4 col, int id, vec2 p, vec2 centre, vec3 tint, float tintA) {
  col = shadow(col, id, p);
  float d = shape(id, p);
  float cover = 1.0 - smoothstep(-0.6, 0.6, d);
  if (cover <= 0.0) return col;
  vec2 n = grad(id, p);
  float bend = pow(1.0 - sat(-d / (14.0 * S)), 2.0);
  vec3 c = mix(vec3(1.0), tint, tintA);
  c = mix(c, vec3(1.0), mix(0.20, 0.05, K) * (1.0 - bend));
  c = rim(c, d, n, 1.15);
  vec2 hp = p - centre;
  c = mix(c, vec3(1.0),
    mix(0.20, 0.10, K)
      * (1.0 - smoothstep(-3.0, 9.0,
          sdEll(hp - vec2(-6.0, -13.0) * S, vec2(15.0, 5.0) * S))));
  float alpha = mix(0.42, 0.94, tintA);
  return vec4(mix(col.rgb, c, cover), max(col.a, cover * alpha));
}

void main() {
  vec2 p = FlutterFragCoord().xy / uSize.xy * uSize.zw;
  K = uKindDark.y;
  S = max(uKindDark.z, 0.01);
  float kind = uKindDark.x;
  vec2 c = barCentre();

  vec4 col = vec4(0.0);
  col = barGlass(col, p);
  if (kind < 0.5) {
    // Glass Lens: clear lens, faint white tint.
    col = drop(col, 1, p, vec2(uA.x, c.y), vec3(1.0), mix(0.30, 0.04, K));
  } else if (kind < 1.5) {
    // Hop: accent ball.
    col = drop(col, 2, p, uA.zw, uAccent.rgb, 0.92);
  } else if (kind < 2.5) {
    // Liquid Notch: ink ball in light theme, paper ball in dark.
    vec3 tint = mix(vec3(0.08, 0.09, 0.13), vec3(0.96, 0.97, 1.0), K);
    col = drop(col, 3, p, vec2(uB.y, uBar.y), tint, 0.90);
  } else {
    // Name Pill: accent pill in light theme, paper pill in dark.
    vec3 tint = mix(uAccent.rgb, vec3(0.94, 0.96, 1.0), K);
    col = drop(col, 4, p, vec2(uB.w + uPillW * 0.5, c.y), tint, 0.90);
  }
  fragColor = vec4(clamp(col.rgb, 0.0, 1.0), clamp(col.a, 0.0, 1.0));
}
