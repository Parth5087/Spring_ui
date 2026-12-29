#version 460 core
#include <flutter/runtime_effect.glsl>
precision highp float;

uniform vec2 uSize;
uniform float uTime;
uniform float uTilt;
uniform float uLevel;
uniform float uHead;
uniform float uTail;
uniform float uSlosh;
uniform float uFoam;
uniform float uBx;
uniform float uBy;
uniform float uBang;
uniform float uSoak;
uniform float uCut;
uniform float uDroop;
uniform float uBulb;
uniform float uIn;
uniform float uCrumb;
out vec4 fragColor;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
  vec2 i = floor(p), f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
             mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
  float v = 0.0, a = 0.5;
  for (int i = 0; i < 5; i++) {
    v += a * noise(p);
    p = p * 2.03 + vec2(11.3, 7.7);
    a *= 0.5;
  }
  return v;
}
float sat(float x) { return clamp(x, 0.0, 1.0); }
float fill(float d) { return 1.0 - smoothstep(-0.0015, 0.0015, d); }
float band(float x, float c, float w) { float d = (x - c) / w; return exp(-d * d); }
float seg(vec2 p, vec2 a, vec2 b) {
  vec2 pa = p - a, ba = b - a;
  return length(pa - ba * sat(dot(pa, ba) / dot(ba, ba)));
}
float rbox(vec2 p, vec2 b, float r) {
  vec2 q = abs(p) - b + r;
  return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

const vec2 PIVOT = vec2(-0.175, 0.56);

// night street: distant out-of-focus lights
vec3 background(vec2 p) {
  vec3 col = mix(vec3(0.085, 0.045, 0.030), vec3(0.012, 0.020, 0.040), smoothstep(-0.15, 0.45, p.y));
  col += vec3(0.05, 0.025, 0.01) * fbm(p * 5.0);
  for (int i = 0; i < 26; i++) {
    float f = float(i);
    vec2 c = vec2(hash(vec2(f, 1.0)) * 0.8 - 0.4, hash(vec2(f, 2.0)) * 0.46 - 0.10);
    c.x += sin(uTime * 0.12 + f) * 0.012;
    float r = 0.012 + 0.034 * hash(vec2(f, 3.0));
    float d = length(p - c);
    if (d >= r) continue;
    float disc = smoothstep(r, r * 0.72, d) * (0.75 + 0.35 * smoothstep(r * 0.5, r * 0.9, d));
    float k = hash(vec2(f, 4.0));
    vec3 tint = k < 0.55 ? vec3(1.0, 0.55, 0.18) : k < 0.75 ? vec3(1.0, 0.25, 0.12)
              : k < 0.9 ? vec3(0.25, 0.75, 0.70) : vec3(0.85, 0.88, 1.0);
    float tw = 0.8 + 0.2 * sin(uTime * (0.7 + k) + f * 3.0);
    col += tint * disc * (0.07 + 0.20 * hash(vec2(f, 5.0))) * tw;
  }
  return col;
}

vec3 counter(vec2 p) {
  float depth = -0.215 - p.y;
  vec2 w = vec2(p.x * (1.0 + depth * -0.9), depth);
  float grain = fbm(vec2(w.x * 7.0, w.y * 90.0 + fbm(w * 8.0) * 4.0));
  vec3 col = mix(vec3(0.075, 0.035, 0.016), vec3(0.29, 0.150, 0.062), grain);
  col *= 0.75 + 0.35 * noise(vec2(w.x * 3.0, w.y * 14.0));
  col *= 1.0 - 0.6 * fill(abs(fract(w.x * 3.3 + 0.2) - 0.5) - 0.006);
  col += vec3(1.0, 0.55, 0.20) * 0.20 * band(p.x, -0.09, 0.22) * band(depth, 0.02, 0.12);
  col += vec3(1.0, 0.75, 0.45) * 0.35 * band(depth, 0.0, 0.004);
  return col * (1.0 - smoothstep(0.05, 0.30, depth) * 0.6);
}

void main() {
  vec2 fc = FlutterFragCoord().xy;
  vec2 p = (fc - 0.5 * uSize) / uSize.y;
  p.y = -p.y;

  float tilt = uTilt;
  float level01 = uLevel;
  float pouring = step(0.99, uHead) * (1.0 - step(0.99, uTail));

  vec3 col = background(p);
  vec2 BULB = PIVOT + vec2(sin(uBulb), -cos(uBulb)) * 0.205;
  float sway = BULB.x - PIVOT.x;

  // hanging bulb
  float flick = 0.95 + 0.05 * noise(vec2(uTime * 9.0, 0.0));
  float bd = length(p - BULB);
  col *= 1.0 - fill(seg(p, PIVOT, BULB + vec2(0.0, 0.035)) - 0.0022) * 0.85;
  col += vec3(1.0, 0.58, 0.20) * flick * (0.020 / (bd + 0.035)) * 0.75;
  col = mix(col, vec3(1.0, 0.93, 0.72), fill(length((p - BULB) * vec2(1.0, 0.82)) - 0.026) * flick);
  col = mix(col, vec3(0.10, 0.07, 0.05), fill(rbox(p - BULB - vec2(0.0, 0.035), vec2(0.015, 0.013), 0.004)));

  // counter + glass shadow
  float onCounter = 1.0 - smoothstep(-0.217, -0.213, p.y);
  if (onCounter > 0.0) col = mix(col, counter(p), onCounter);
  col += vec3(1.0, 0.55, 0.20) * 0.14 * band(p.x, sway * 2.2 - 0.09, 0.13) * band(p.y, -0.25, 0.05) * onCounter;
  float sh = length((p - vec2(0.018, -0.272)) * vec2(1.0, 4.5));
  col *= 1.0 - 0.65 * (1.0 - smoothstep(0.05, 0.14, sh)) * onCounter;
  col += vec3(1.0, 0.48, 0.10) * 0.22 * level01 * band(p.x, 0.04, 0.055) * band(p.y, -0.292, 0.012);

  /* ---------- glass ---------- */
  const float YB = -0.265, YT = 0.015;
  float h = sat((p.y - YB) / (YT - YB));
  float hw = mix(0.066, 0.100, h);
  float nx = clamp(p.x / hw, -1.0, 1.0);
  float ang = asin(nx);
  float outer = max(abs(p.x) - hw, max(p.y - YT, YB - p.y));
  outer = min(outer, length(vec2(p.x, (p.y - YB) * 4.2)) - 0.066);
  float inGlass = fill(outer);
  float flute = cos(ang * 15.0) * (1.0 - smoothstep(0.50, 0.58, h));

  if (inGlass > 0.0) {
    vec2 bent = vec2(p.x * 0.72 - flute * 0.006, p.y);
    vec3 g = background(bent) * 0.85 + vec3(0.015, 0.018, 0.020);
    g += vec3(1.0, 0.6, 0.25) * 0.05;

    float base = YB + 0.030;
    float flat_ = mix(base, YT - 0.030, level01);
    float level = flat_ + uSlosh * p.x;
    float rl = mix(0.066, 0.100, sat((flat_ - YB) / (YT - YB))) - 0.007;
    float iw = hw - 0.007;
    float body = max(abs(p.x) - iw, max(p.y - level, base - p.y));
    float wet = fill(body) * step(0.002, level01);
    if (wet > 0.0) {
      vec3 chai = mix(vec3(0.34, 0.125, 0.035), vec3(0.80, 0.46, 0.20), sqrt(sat(1.0 - nx * nx)));
      chai *= 0.82 + 0.30 * sat((p.y - base) / 0.22);
      chai += vec3(0.20, 0.09, 0.02) * band(nx, -0.45, 0.30);
      chai *= 0.94 + 0.12 * fbm(p * 38.0 + vec2(0.0, uTime * 0.15));
      chai += vec3(0.10, 0.05, 0.01) * flute;
      g = mix(g, chai, wet);
    }
    // top surface and foam
    float se = length(vec2(p.x / rl, (p.y - level) / (rl * 0.19))) - 1.0;
    float top = (1.0 - smoothstep(-0.03, 0.03, se)) * step(0.002, level01);
    if (top > 0.0) {
      float rip = sin(length(vec2(p.x, (p.y - level) * 4.0)) * 260.0 - uTime * 16.0) * pouring;
      vec3 sur = vec3(0.66, 0.36, 0.15) + 0.05 * rip;
      float froth = smoothstep(0.40, 0.75, fbm(vec2(p.x * 75.0, (p.y - level) * 300.0) + uTime * 0.25));
      float ring = smoothstep(-0.55, -0.05, se) + pouring * band(length(vec2(p.x, (p.y - level) * 4.0)), 0.0, 0.028);
      sur = mix(sur, vec3(0.93, 0.76, 0.52), sat(ring) * (0.35 + 0.65 * froth));
      // bubbles
      vec2 bp = vec2(p.x, (p.y - level) * 4.5) * 95.0;
      vec2 cell = floor(bp);
      float br = 0.18 + 0.25 * hash(cell + 3.0);
      float bub = 1.0 - smoothstep(0.05, 0.14, abs(length(fract(bp) - 0.5) - br));
      float life = step(hash(cell + floor(uTime * 0.7 + hash(cell))), uFoam * 0.55);
      sur += vec3(0.30, 0.22, 0.12) * bub * life;
      float crumb = length(vec2(p.x - 0.012, (p.y - level) * 3.5)) - 0.030 * uCrumb + (noise(p * 260.0) - 0.5) * 0.014;
      sur = mix(sur, vec3(0.52, 0.31, 0.11), fill(crumb) * step(0.02, uCrumb));
      g = mix(g, sur, top);
    }
    // thick base
    float bm = fill(p.y - base) ;
    g = mix(g, g * 0.55 + vec3(0.16, 0.19, 0.18) * (0.4 + band(nx, -0.5, 0.2) + band(nx, 0.55, 0.12)), bm * 0.75);
    g += vec3(0.8, 0.9, 0.9) * 0.30 * band(p.y, base, 0.0025);

    // reflections
    g += vec3(1.0, 0.82, 0.58) * (0.55 * band(nx, -0.80 + sway * 1.6, 0.045) + 0.18 * band(nx, -0.60 + sway * 1.6, 0.11));
    g += vec3(0.55, 0.75, 1.0) * 0.30 * band(nx, 0.83, 0.040);
    g += vec3(0.9, 0.92, 0.9) * 0.10 * pow(sat(flute), 6.0) * (0.3 + abs(nx));
    g += vec3(0.7, 0.78, 0.78) * 0.28 * smoothstep(0.86, 1.0, abs(nx));
    col = mix(col, g, inGlass);
  }
  float rim = length(vec2(p.x / 0.100, (p.y - YT) / 0.019)) - 1.0;
  float rimLine = 1.0 - smoothstep(0.0, 0.07, abs(rim + 0.02));
  col += vec3(0.95, 0.90, 0.80) * rimLine * (0.28 + 0.6 * band(p.x, -0.075, 0.03) + 0.3 * band(p.x, 0.08, 0.02));

  /* ---------- pouring chai ---------- */
  vec2 kc = mix(vec2(0.215, 0.275), vec2(0.150, 0.205), tilt);
  float a = 0.58 * tilt;
  mat2 R = mat2(cos(a), sin(a), -sin(a), cos(a));
  vec2 tip = kc + R * vec2(-0.150, 0.052);
  float surfaceY = mix(YB + 0.030, YT - 0.030, level01) - uSlosh * 0.004;
  float head = tip.y - uHead * (tip.y - surfaceY);
  float tail = tip.y - uTail * (tip.y - surfaceY);
  if (uHead > uTail && p.y > head && p.y < tail) {
    float k = sat((tip.y - p.y) / (tip.y - surfaceY));
    float x = mix(tip.x, -0.004, sqrt(k)) + (noise(vec2(p.y * 40.0 + uTime * 14.0, 1.0)) - 0.5) * 0.004 * k;
    float w = mix(0.0085, 0.0050, k) * (0.9 + 0.2 * noise(vec2(p.y * 70.0 + uTime * 22.0, 4.0)));
    float d = (p.x - x) / w;
    vec3 liquid = mix(vec3(0.42, 0.17, 0.05), vec3(0.86, 0.52, 0.22), sqrt(sat(1.0 - d * d)));
    liquid += vec3(1.0, 0.85, 0.60) * 0.55 * band(d, -0.45, 0.22);
    col = mix(col, liquid, fill(abs(p.x - x) - w));
  }

  // splash droplets under gravity
  if (pouring > 0.0 && p.y > surfaceY - 0.01 && p.y < surfaceY + 0.06 &&
      abs(p.x) < 0.10) {
    for (int i = 0; i < 9; i++) {
      float f = float(i);
      float t = uTime * 2.6 + f * 0.37;
      float n = floor(t), a1 = fract(t) * 0.22;
      float vx = (hash(vec2(n, f)) - 0.5) * 0.34;
      float vy = 0.16 + 0.22 * hash(vec2(f, n));
      vec2 d = vec2(-0.004 + vx * a1, surfaceY + vy * a1 - 1.5 * a1 * a1);
      if (d.y > surfaceY && abs(d.x) < 0.085) {
        col = mix(col, vec3(0.93, 0.66, 0.36), fill(length(p - d) - 0.0028 * (1.0 - fract(t) * 0.6)));
      }
    }
  }

  /* ---------- steel kettle ---------- */
  vec2 q = vec2(cos(a) * (p.x - kc.x) + sin(a) * (p.y - kc.y),
                -sin(a) * (p.x - kc.x) + cos(a) * (p.y - kc.y));
  float wBody = mix(0.092, 0.062, sat((q.y + 0.065) / 0.13));
  float dBody = max(abs(q.x) - wBody, abs(q.y) - 0.066) - 0.006;
  float ts = sat((q.x + 0.150) / 0.085);
  float dSpout = seg(q, vec2(-0.150, 0.052), vec2(-0.066, -0.022)) - mix(0.008, 0.021, ts);
  float dLid = rbox(q - vec2(0.0, 0.082), vec2(0.050, 0.011), 0.010);
  float dKnob = length(q - vec2(0.0, 0.103)) - 0.012;
  float dHandle = max(abs(length((q - vec2(0.055, 0.030)) * vec2(1.0, 0.92)) - 0.078) - 0.009, -(q.y - 0.02));
  float dKettle = min(min(dBody, dSpout), min(dLid, dKnob));
  if (dHandle < 0.002) {
    vec3 grip = vec3(0.035, 0.028, 0.025) + vec3(0.5, 0.35, 0.2) * band(length((q - vec2(0.055, 0.030)) * vec2(1.0, 0.92)), 0.083, 0.003);
    col = mix(col, grip, fill(dHandle));
  }
  if (dKettle < 0.002) {
    float n = clamp(q.x / wBody, -1.0, 1.0);
    if (dSpout < dBody) n = clamp((q.x + q.y + 0.085) * 26.0, -1.0, 1.0);
    vec3 steel = vec3(0.10, 0.10, 0.11);
    steel += vec3(0.75, 0.55, 0.36) * band(n, -0.62, 0.16);
    steel += vec3(1.0, 0.95, 0.88) * 0.85 * band(n, -0.42, 0.045);
    steel += vec3(0.30, 0.33, 0.40) * band(n, 0.30, 0.30);
    steel += vec3(0.45, 0.62, 0.85) * band(n, 0.84, 0.07);
    steel += vec3(0.55, 0.30, 0.12) * band(q.y, -0.052, 0.014);
    steel *= 0.90 + 0.20 * noise(vec2(q.x * 30.0, q.y * 650.0));
    steel *= 1.0 - 0.6 * band(q.y, 0.069, 0.003) - 0.3 * band(q.y, -0.040, 0.002);
    steel += vec3(0.4) * band(q.y, 0.090, 0.003);
    col = mix(col, steel, fill(dKettle));
  }

  /* ---------- biscuit ---------- */
  {
    float c = cos(uBang), s = sin(uBang);
    vec2 d = p - vec2(uBx, uBy);
    vec2 q = vec2(c * d.x + s * d.y, -s * d.x + c * d.y);
    float fromBottom = q.y + 0.066;
    float soft = max(0.0, uSoak - fromBottom);
    q.x -= uDroop * soft * soft * 7.0;
    float db = rbox(q, vec2(0.034, 0.066), 0.011) - 0.0018 * abs(sin((q.x + q.y) * 330.0));
    if (uCut > 0.0) db = max(db, uCut + (noise(vec2(q.x * 190.0, 2.0)) - 0.5) * 0.020 - fromBottom);
    float under = 0.0;
    if (uIn > 0.5) {
      float lv = mix(YB + 0.030, YT - 0.030, level01) + uSlosh * p.x;
      if (level01 > 0.002 && abs(p.x) < hw - 0.007 && p.y < lv) under = 1.0;
    }
    float sh2 = rbox(q - vec2(0.008, -0.008), vec2(0.034, 0.066), 0.02);
    col *= 1.0 - 0.35 * (1.0 - smoothstep(-0.01, 0.02, sh2)) * (1.0 - uIn);
    if (db < 0.002 && under < 0.5) {
      float grain = fbm(q * 260.0);
      vec3 bis = mix(vec3(0.72, 0.45, 0.17), vec3(0.96, 0.73, 0.38), grain);
      bis *= 1.0 - 0.34 * smoothstep(-0.012, 0.0, db);
      float frame = rbox(q, vec2(0.025, 0.056), 0.008);
      bis *= 1.0 - 0.24 * band(frame, 0.0, 0.0016);
      bis += vec3(0.18, 0.12, 0.05) * band(frame, 0.0028, 0.0014);
      vec2 cell = fract(q / vec2(0.018, 0.022)) - 0.5;
      float hole = length(cell * vec2(0.018, 0.022)) - 0.0022;
      bis *= 1.0 - 0.45 * fill(hole) * step(frame, -0.004);
      float wetness = smoothstep(-0.004, 0.006, uSoak - fromBottom) * step(0.001, uSoak);
      bis = mix(bis, bis * vec3(0.58, 0.44, 0.34) + vec3(0.25, 0.14, 0.05) * band(q.x, -0.015, 0.006), wetness);
      bis *= 0.86 + 0.24 * sat(0.5 - q.x * 9.0 + q.y * 3.0);
      if (uIn > 0.5 && p.y < YT) bis = bis * 0.92 + vec3(1.0, 0.85, 0.6) * 0.30 * band(nx, -0.80, 0.045);
      col = mix(col, bis, fill(db));
    }
  }

  /* ---------- varaal ---------- */
  float rise = p.y - (YT - 0.02);
  if (rise > 0.0) {
    float amount = smoothstep(0.05, 0.5, level01);
    vec2 s = vec2(p.x + sin(rise * 14.0 - uTime * 1.3) * 0.022 * sat(rise * 5.0), rise);
    float shape = band(s.x, 0.0, 0.050 + rise * 0.22) * smoothstep(0.0, 0.045, rise) * (1.0 - smoothstep(0.10, 0.40, rise));
    if (shape * amount > 0.002) {
      vec2 flow = vec2(s.x * 15.0, s.y * 8.0 - uTime * 0.85);
      float warp = fbm(flow * 0.8);
      float wisps = smoothstep(0.42, 0.82, fbm(flow + warp * 1.8));
      col = mix(col, vec3(0.96, 0.91, 0.86), sat(wisps * shape * amount * 0.85));
    }
  }

  // cinematic finish
  col *= 1.0 - 0.55 * smoothstep(0.25, 0.75, length(p * vec2(1.15, 0.85)));
  col = col / (1.0 + col * 0.18) * 1.12;
  col += (hash(fc + fract(uTime) * 100.0) - 0.5) * 0.028;
  col *= smoothstep(0.0, 0.8, uTime);
  fragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
}
