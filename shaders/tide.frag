#version 460 core
#include <flutter/runtime_effect.glsl>
precision highp float;

uniform vec2 uSize;
uniform float uTime;
uniform float uTide;
uniform float uLean;
uniform vec2 uMoon;
uniform vec3 uRip[8];
uniform float uBoatX;
out vec4 fragColor;

const float HZ = 0.07;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
  vec2 i = floor(p), f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
             mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
  float v = 0.0, a = 0.5;
  for (int i = 0; i < 4; i++) {
    v += a * noise(p);
    p = p * 2.03 + vec2(11.3, 7.7);
    a *= 0.5;
  }
  return v;
}
float sat(float x) { return clamp(x, 0.0, 1.0); }
float fill(float d) { return 1.0 - smoothstep(-0.0015, 0.0015, d); }

// ripple raised by a finger
float ripples(vec2 w) {
  float h = 0.0;
  for (int i = 0; i < 8; i++) {
    float age = uTime - uRip[i].z;
    if (age > 0.0 && age < 4.0) {
      float d = length(w - uRip[i].xy) - age * 0.9;
      if (d * d < 0.36) {
        h += 0.040 * sin(d * 24.0) * exp(-age * 1.0) * exp(-d * d * 14.0);
      }
    }
  }
  return h;
}

// V-shaped wake behind the boat (the boat moves left)
float wake(vec2 w) {
  float a = w.x - uBoatX * 3.3 - 0.20;
  float b = w.y - 3.3;
  if (a < 0.0) return 0.0;
  float d = abs(b) - a * 0.34;
  if (d * d > 0.09 || a > 4.0) return 0.0;
  return 0.019 * sin(a * 24.0 - uTime * 7.0) * exp(-d * d * 55.0) * exp(-a * 0.9) * smoothstep(0.0, 0.15, a);
}

// water height in world x/z coordinates
float waves(vec2 w) {
  float t = uTime;
  float h = 0.026 * sin(dot(w, vec2(0.5, 2.1)) - t * 1.5 + noise(w * 0.7) * 2.0);
  h += 0.016 * sin(dot(w, vec2(-1.9, 2.9)) - t * 2.1 + noise(w * 1.3 + 4.0) * 2.5);
  h += 0.009 * sin(dot(w, vec2(4.3, 3.1)) - t * 2.9);
  h += 0.022 * (noise(w * 2.6 + vec2(t * 0.35, -t * 0.55)) - 0.5);
  h += 0.009 * (noise(w * 7.0 - vec2(t * 0.6, t * 0.8)) - 0.5);
  return h + ripples(w) + wake(w);
}

vec3 sky(vec3 d) {
  vec3 m = normalize(vec3(uMoon.x, uMoon.y - HZ, 1.0));
  float up = sat(d.y * 1.9);
  vec3 col = mix(vec3(0.085, 0.160, 0.280), vec3(0.008, 0.018, 0.055), sqrt(up));
  float md = length(d - m);
  col += vec3(0.45, 0.60, 0.90) * (0.010 / (md + 0.035));
  float cloud = smoothstep(0.45, 0.85, fbm(vec2(d.x * 3.0 + uTime * 0.012, d.y * 11.0)));
  col = mix(col, vec3(0.085, 0.125, 0.205) + vec3(0.35, 0.42, 0.55) * exp(-md * 7.0), cloud * 0.6 * (1.0 - up));
  if (md < 0.046) {
    float face = 1.0 - smoothstep(0.042, 0.046, md);
    vec3 moon = vec3(0.98, 0.97, 0.90) * (0.78 + 0.30 * fbm((d.xy - m.xy) * 75.0));
    col = mix(col, moon, face * (1.0 - cloud * 0.3));
  }
  if (d.y > 0.02 && cloud < 1.0) {
    vec2 g = d.xy / max(d.z, 0.2) * 90.0;
    vec2 cell = floor(g);
    float star = step(0.965, hash(cell)) * (1.0 - smoothstep(0.05, 0.16, length(fract(g) - 0.5)));
    col += star * (0.55 + 0.45 * sin(uTime * 2.0 + hash(cell + 7.0) * 30.0)) * (1.0 - cloud);
  }
  return col;
}

float tri(vec2 p, vec2 a, vec2 b, vec2 c) {
  vec2 e0 = b - a, e1 = c - b, e2 = a - c;
  float s0 = sign(e0.x * (p.y - a.y) - e0.y * (p.x - a.x));
  float s1 = sign(e1.x * (p.y - b.y) - e1.y * (p.x - b.x));
  float s2 = sign(e2.x * (p.y - c.y) - e2.y * (p.x - c.x));
  return abs(s0 + s1 + s2) > 2.5 ? 1.0 : 0.0;
}

// boat, q = local coordinates from the waterline
vec4 boat(vec2 q) {
  vec4 o = vec4(0.0);
  if (abs(q.x) > 0.14 || q.y < -0.02 || q.y > 0.22) return o;
  float half_ = 0.048 + q.y * 1.35;
  float hull = max(abs(q.x) - half_, max(q.y - 0.030 - q.x * q.x * 2.2, -0.008 - q.y));
  if (hull < 0.0015) {
    vec3 wood = mix(vec3(0.10, 0.045, 0.022), vec3(0.32, 0.16, 0.07), sat(q.y * 26.0 + 0.2));
    wood *= 0.85 + 0.3 * noise(q * vec2(60.0, 500.0));
    wood += vec3(0.55, 0.62, 0.80) * 0.45 * (1.0 - smoothstep(0.0, 0.004, abs(hull + 0.002))) * step(0.02, q.y);
    o = vec4(wood, fill(hull));
  }
  if (abs(q.x) < 0.0022 && q.y > 0.025 && q.y < 0.200) o = vec4(0.20, 0.14, 0.10, 1.0);
  float belly = sin(sat((q.y - 0.040) / 0.155) * 3.1416) * (0.012 + 0.003 * sin(uTime * 1.7));
  float main_ = tri(q - vec2(belly, 0.0), vec2(0.004, 0.196), vec2(0.004, 0.042), vec2(0.066, 0.046));
  if (main_ > 0.0) o = vec4(mix(vec3(0.62, 0.66, 0.74), vec3(0.95, 0.93, 0.88), sat(1.0 - q.x * 14.0)), 1.0);
  float jib = tri(q + vec2(belly * 0.5, 0.0), vec2(-0.004, 0.170), vec2(-0.052, 0.042), vec2(-0.004, 0.042));
  if (jib > 0.0) o = vec4(vec3(0.82, 0.40, 0.18) * (0.75 + q.y * 1.6), 1.0);
  return o;
}

void main() {
  vec2 fc = FlutterFragCoord().xy;
  vec2 s = (fc - 0.5 * uSize) / uSize.y;
  s.y = -s.y;
  float c = cos(uLean), sn = sin(uLean);
  vec2 p = vec2(c * s.x + sn * (s.y - HZ), HZ - sn * s.x + c * (s.y - HZ));

  vec3 d = normalize(vec3(p.x, p.y - HZ, 1.0));
  vec3 col;
  vec3 n = vec3(0.0, 1.0, 0.0);
  if (d.y >= -0.001) {
    col = sky(d);
    if (p.x < 0.02) {
      float ridge = HZ - 0.003 + (0.012 + 0.030 * fbm(vec2(p.x * 7.0, 3.0))) * smoothstep(-0.02, 0.20, -p.x);
      col = mix(col, vec3(0.012, 0.022, 0.045), fill(p.y - ridge));
    }
  } else {
    float t = 1.0 / -d.y;
    vec2 w = d.xz * t;
    float e = 0.012 + t * 0.002;
    float h = waves(w);
    float far = 1.0 / (1.0 + t * t * 0.004);
    n = normalize(vec3(-(waves(w + vec2(e, 0.0)) - h) / e * far, 1.0,
                       -(waves(w + vec2(0.0, e)) - h) / e * far));
    vec3 r = reflect(d, n);
    r.y = abs(r.y);
    float fres = 0.04 + 0.96 * pow(1.0 - sat(dot(-d, n)), 4.0);
    vec3 deep = mix(vec3(0.004, 0.028, 0.055), vec3(0.015, 0.095, 0.135), sat(h * 14.0 + 0.4));
    col = mix(deep, sky(r), sat(fres + 0.12));
    vec3 m = normalize(vec3(uMoon.x, uMoon.y - HZ, 1.0));
    float spec = max(dot(r, m), 0.0);
    col += vec3(0.95, 0.96, 0.88) * (pow(spec, 900.0) * 1.7 + pow(spec, 70.0) * 0.13);
    // foam
    float a = w.x - uBoatX * 3.3 - 0.18;
    float b = w.y - 3.3;
    if (a > 0.0) {
      float trail = exp(-b * b / (0.012 + a * 0.07)) * exp(-a * 0.9) * smoothstep(0.0, 0.1, a);
      if (trail > 0.004) {
        float foam = smoothstep(0.28, 0.68, noise(vec2(w.x * 16.0 - uTime * 0.4, w.y * 26.0)));
        col = mix(col, vec3(0.55, 0.66, 0.80), sat(trail * (0.25 + foam)));
      }
    }
    col = mix(col, vec3(0.075, 0.140, 0.245), sat(1.0 - exp(-t * 0.035)));
  }

  /* ---------- wooden tide-gauge post ---------- */
  float wl = mix(-0.205, -0.085, uTide) + waves(vec2(-0.55, 2.7)) * 0.22;
  float px = p.x + 0.175;
  float mirror = p.y < wl ? 1.0 : 0.0;
  float py = mirror > 0.0 ? 2.0 * wl - p.y : p.y;
  float wob = mirror * (n.x * 0.09);
  float post = max(abs(px + wob) - 0.022, py - 0.145);
  if (post < 0.0015) {
    float nx = clamp((px + wob) / 0.022, -1.0, 1.0);
    vec3 wood = vec3(0.17, 0.10, 0.055) * (0.55 + 0.75 * noise(vec2(px * 260.0, py * 28.0)));
    wood *= 0.45 + 0.75 * sqrt(1.0 - nx * nx * 0.9);
    wood += vec3(0.35, 0.45, 0.70) * 0.30 * smoothstep(0.55, 1.0, nx);
    wood = mix(wood, wood * 0.45 + vec3(0.0, 0.035, 0.025), 1.0 - smoothstep(-0.088, -0.070, py));
    float mark = fill(abs(fract((py + 0.205) / 0.030) - 0.5) * 0.030 - 0.0016) * step(px, 0.0);
    wood = mix(wood, vec3(0.85, 0.82, 0.70), mark * 0.75);
    col = mix(col, wood, fill(post) * (mirror > 0.0 ? 0.45 * exp(-(wl - p.y) * 7.0) : 1.0));
  }
  col += vec3(0.6, 0.75, 0.9) * 0.45 * (1.0 - smoothstep(0.001, 0.005, abs(p.y - wl))) * (1.0 - smoothstep(0.018, 0.040, abs(px)));

  /* ---------- boat ---------- */
  // slow, heavy heave and pitch
  vec2 bw = vec2(uBoatX * 3.3, 3.3);
  float heave = 0.0065 * sin(uTime * 1.25) + 0.0028 * sin(uTime * 2.05 + 1.3)
              + ripples(bw) * 0.45;
  float tiltB = 0.060 * sin(uTime * 1.25 + 1.45) + 0.025 * sin(uTime * 0.83)
              + (ripples(bw + vec2(0.3, 0.0)) - ripples(bw - vec2(0.3, 0.0))) * 1.6;
  vec2 foot = vec2(uBoatX, HZ - 1.0 / bw.y + heave);
  float cb = cos(tiltB), sb = sin(tiltB);
  vec2 rel = p - foot;
  vec2 q = vec2(cb * rel.x + sb * rel.y, -sb * rel.x + cb * rel.y);
  vec2 lamp = foot + vec2(-sb, cb) * 0.052 + vec2(cb, sb) * -0.040;
  if (rel.y < -0.004) {
    vec4 rf = boat(vec2(q.x + n.x * 0.10, -q.y * 1.1 + n.z * 0.05));
    col = mix(col, rf.rgb * 0.55, rf.a * 0.55 * exp(rel.y * 8.0));
    float below = foot.y * 2.0 - lamp.y - p.y;
    float streak = exp(-pow((p.x - lamp.x + n.x * 0.16) / 0.012, 2.0)) * exp(-below * below * 90.0);
    col += vec3(1.0, 0.55, 0.16) * streak * 0.55;
  }
  vec4 b = boat(q);
  float lampDist = length(p - lamp);
  b.rgb += vec3(1.0, 0.55, 0.18) * 0.35 * exp(-lampDist * 26.0);
  col = mix(col, b.rgb, b.a);
  if (lampDist < 0.35) {
    float flick = 0.92 + 0.08 * noise(vec2(uTime * 8.0, 1.0));
    col += vec3(1.0, 0.56, 0.17) * flick * (0.0021 / (lampDist + 0.008)) * 0.55;
    col = mix(col, vec3(1.0, 0.90, 0.62), fill(lampDist - 0.0062));
  }

  col *= 1.0 - 0.45 * smoothstep(0.30, 0.75, length(s * vec2(1.2, 0.8)));
  col = col / (1.0 + col * 0.20) * 1.14;
  col += (hash(fc + fract(uTime) * 100.0) - 0.5) * 0.022;
  col *= smoothstep(0.0, 1.0, uTime);
  fragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
}
