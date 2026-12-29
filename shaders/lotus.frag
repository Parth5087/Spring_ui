#version 460 core
#include <flutter/runtime_effect.glsl>
precision highp float;

uniform vec2 uSize;
uniform float uTime;
uniform float uBloom;
uniform float uYaw;
uniform float uPitch;
uniform vec3 uRip[6];
out vec4 fragColor;

const vec3 SUN = vec3(-0.45, 0.55, -0.70);
const float H = 0.24; // flower height above the water

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
  vec2 i = floor(p), f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
             mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float sat(float x) { return clamp(x, 0.0, 1.0); }

// one petal: x = distance, y = length (0..1), z = width (-1..1)
vec3 petal(vec3 p, float el, float len, float wid, float curl) {
  float c = cos(el), s = sin(el);
  float u = c * p.x + s * p.y;
  float v = -s * p.x + c * p.y;
  float t = sat(u / len);
  float wd = wid * pow(max(sin(3.14159 * pow(t, 1.18)), 0.0), 0.62) + 0.006 * (1.0 - t);
  float wn = p.z / wd;
  v -= curl * t * t * len + 0.62 * p.z * p.z / wid - 0.035 * sin(t * 3.14159);
  float side = max(abs(p.z) - wd, 0.0);
  float end = max(max(-u, u - len), 0.0);
  float d = sqrt(side * side + v * v + end * end) - 0.007 * (1.0 - t * 0.6);
  return vec3(d * 0.55, t, clamp(wn, -1.0, 1.0));
}

// circular petal arrangement
vec3 ringOf(vec3 p, float n, float off, float el, float len, float wid, float curl, float y) {
  float seg_ = 6.28318 / n;
  float a = atan(p.z, p.x) - off;
  float id = floor(a / seg_ + 0.5);
  float near = a - id * seg_ >= 0.0 ? 1.0 : -1.0;
  float r = length(p.xz);
  vec3 best = vec3(1e3, 0.0, 0.0);
  for (int i = 0; i < 2; i++) {
    float k = id + float(i) * near;
    float da = a - k * seg_;
    float jitter = hash(vec2(mod(k, n), n));
    vec3 q = vec3(r * cos(da) - 0.09, p.y - y, r * sin(da));
    vec3 h = petal(q, el + (jitter - 0.5) * 0.13, len * (0.93 + 0.12 * jitter), wid, curl);
    if (h.x < best.x) best = h;
  }
  return best;
}

// x = distance, y = t, z = w, w = material
vec4 map(vec3 p) {
  p.y -= H;
  float b = uBloom;
  float breathe = 0.012 * sin(uTime * 1.3);
  vec3 h = ringOf(p, 8.0, 0.0, mix(1.24, 0.16, b) + breathe, 0.90, 0.265, mix(0.38, 0.24, b), 0.07);
  vec4 res = vec4(h, 1.0);
  h = ringOf(p, 8.0, 0.39, mix(1.35, 0.56, b) + breathe, 0.79, 0.230, mix(0.33, 0.24, b), 0.11);
  if (h.x < res.x) res = vec4(h, 2.0);
  h = ringOf(p, 7.0, 0.11, mix(1.46, 1.00, b), 0.65, 0.175, mix(0.22, 0.20, b), 0.15);
  if (h.x < res.x) res = vec4(h, 3.0);

  // central pod
  float r = length(p.xz);
  float pod = max(r - mix(0.08, 0.17, sat((p.y - 0.14) / 0.22)), abs(p.y - 0.26) - 0.10) - 0.012;
  if (pod < res.x) res = vec4(pod, p.y, r, 4.0);

  // stamens
  float s = 6.28318 / 26.0;
  float a = atan(p.z, p.x);
  float da = a - floor(a / s + 0.5) * s;
  vec3 q = vec3(r * cos(da), p.y, r * sin(da));
  vec3 A = vec3(0.14, 0.18, 0.0), B = vec3(mix(0.18, 0.33, b), 0.45, 0.0);
  vec3 pa = q - A, ba = B - A;
  float k = sat(dot(pa, ba) / dot(ba, ba));
  float st = length(pa - ba * k) - mix(0.005, 0.014, smoothstep(0.75, 1.0, k));
  if (st < res.x) res = vec4(st * 0.8, k, 0.0, 5.0);
  return res;
}

vec4 march(vec3 ro, vec3 rd, int steps, out float dist, out float edgeT, out float edgeR) {
  dist = -1.0;
  edgeT = -1.0;
  edgeR = 1.0;
  vec3 oc = ro - vec3(0.0, 0.35 + H, 0.0);
  float bb = dot(oc, rd);
  float cc = dot(oc, oc) - 1.21;
  float disc = bb * bb - cc;
  if (disc < 0.0) return vec4(0.0);
  float t = max(-bb - sqrt(disc), 0.0);
  float tmax = -bb + sqrt(disc);
  for (int i = 0; i < 96; i++) {
    if (i >= steps || t > tmax) break;
    vec4 h = map(ro + rd * t);
    if (h.x < 0.0008 * t) { dist = t; return h; }
    if (h.x / max(t, 0.1) < edgeR) { edgeR = h.x / max(t, 0.1); edgeT = t; }
    t += h.x;
  }
  return vec4(0.0);
}

vec3 sky(vec3 d) {
  vec3 sun = normalize(SUN);
  float up = sat(d.y * 1.4 + 0.25);
  vec3 col = mix(vec3(0.050, 0.105, 0.095), vec3(0.008, 0.022, 0.038), up);
  float sd = max(dot(d, sun), 0.0);
  col += vec3(1.0, 0.55, 0.26) * (pow(sd, 6.0) * 0.30 + pow(sd, 40.0) * 0.45);
  // distant trees and bokeh
  vec2 g = vec2(atan(d.z, d.x) * 7.0, d.y * 11.0);
  for (int i = 0; i < 2; i++) {
    vec2 gg = g * (1.0 + float(i) * 0.7) + float(i) * 3.7;
    vec2 cell = floor(gg);
    if (hash(cell) <= 0.62) continue;
    float rr = 0.18 + 0.28 * hash(cell + 3.0);
    vec2 cen = 0.5 + (vec2(hash(cell + 1.0), hash(cell + 2.0)) - 0.5) * 0.35;
    float disc = smoothstep(rr, rr * 0.65, length(fract(gg) - cen));
    vec3 tint = hash(cell + 5.0) < 0.6 ? vec3(0.45, 0.80, 0.50) : vec3(1.0, 0.72, 0.36);
    col += tint * disc * 0.11 * (1.0 - sat(d.y * 1.8)) * (0.8 + 0.2 * sin(uTime + hash(cell) * 20.0));
  }
  return col;
}

vec3 shade(vec3 pos, vec3 rd, vec4 h) {
  vec2 e = vec2(0.0035, -0.0035);
  vec3 n = normalize(e.xyy * map(pos + e.xyy).x + e.yyx * map(pos + e.yyx).x +
                     e.yxy * map(pos + e.yxy).x + e.xxx * map(pos + e.xxx).x);
  if (dot(n, rd) > 0.0) n = -n;
  vec3 sun = normalize(SUN);
  float t = h.y, w = h.z;
  vec3 base;
  float thin = 0.0, gloss = 0.25;
  if (h.w < 3.5) {
    float tipStart = 0.36 + (h.w - 1.0) * 0.05;
    base = mix(vec3(1.0, 0.82, 0.80), vec3(0.99, 0.45, 0.62), smoothstep(tipStart - 0.20, tipStart + 0.38, t));
    base = mix(base, vec3(0.86, 0.14, 0.42), smoothstep(0.74, 1.0, t));
    float veins = abs(sin(w * 17.0 + noise(vec2(w * 6.0, t * 5.0)) * 1.5));
    base *= 0.88 + 0.12 * smoothstep(0.0, 0.55, veins);
    base = mix(base, vec3(1.0, 0.85, 0.50), (1.0 - smoothstep(0.02, 0.20, t)) * 0.7);
    base *= 0.93 + 0.12 * noise(vec2(w * 40.0, t * 70.0));
    thin = 1.0;
  } else if (h.w < 4.5) {
    base = vec3(0.78, 0.66, 0.10);
    if (n.y > 0.6) {
      vec2 g = fract(pos.xz * 17.0) - 0.5;
      base = mix(base, vec3(0.30, 0.34, 0.04), 1.0 - smoothstep(0.16, 0.26, length(g)));
    }
  } else {
    base = mix(vec3(0.95, 0.80, 0.30), vec3(1.0, 0.62, 0.05), t);
    gloss = 0.1;
  }
  float ao = sat(0.66 + 0.45 * smoothstep(0.05, 0.62, length(pos - vec3(0.0, 0.10 + H, 0.0))));
  ao *= 0.65 + 0.35 * sat(map(pos + n * 0.09).x / 0.055);
  float dif = sat(dot(n, sun) * 0.65 + 0.35);
  float fillL = sat(dot(n, normalize(vec3(0.6, 0.45, 0.65))));
  vec3 col = base * (vec3(1.0, 0.80, 0.62) * dif * 0.80 + vec3(0.80, 0.62, 0.66) * fillL * 0.40
                     + vec3(0.30, 0.21, 0.22) * (0.6 + 0.4 * n.y)) * ao;
  // light through the petals
  col += base * vec3(0.20, 0.09, 0.10) * thin;
  float back = pow(sat(dot(rd, sun) * 0.5 + 0.5), 2.0);
  col += base * vec3(1.0, 0.42, 0.34) * back * thin * 0.34 * smoothstep(0.1, 0.9, t);
  float fres = pow(1.0 - sat(dot(n, -rd)), 3.0);
  col += vec3(1.0, 0.72, 0.66) * fres * 0.28 * ao * thin;
  col += vec3(1.0, 0.92, 0.82) * pow(sat(dot(reflect(rd, n), sun)), 40.0) * gloss;
  // dew drops
  if (thin > 0.0) {
    vec2 g = vec2(w * 4.0, t * 9.0) + h.w * 7.0;
    vec2 cell = floor(g);
    vec2 f = fract(g) - 0.5 - (vec2(hash(cell), hash(cell + 9.0)) - 0.5) * 0.5;
    float drop = step(0.80, hash(cell + 4.0));
    float l = length(f);
    col *= 1.0 - drop * 0.16 * (1.0 - smoothstep(0.13, 0.20, l));
    col += vec3(1.0, 0.97, 0.94) * drop * (1.0 - smoothstep(0.015, 0.060, length(f - vec2(-0.05, 0.05))))
           * (0.8 + 0.2 * sin(uTime * 3.0 + hash(cell) * 30.0));
  }
  return col;
}

float ripple(vec2 p) {
  float h = 0.0022 * sin(dot(p, vec2(3.1, 5.3)) + uTime * 1.1 + noise(p * 2.0) * 3.0);
  h += 0.006 * noise(p * 2.4 + vec2(uTime * 0.12, -uTime * 0.09));
  float rp = length(p);
  h += 0.0022 * sin((rp - uTime * 0.22) * 22.0) * exp(-rp * 1.3);
  for (int i = 0; i < 6; i++) {
    float age = uTime - uRip[i].z;
    if (age > 0.0 && age < 4.0) {
      float d = length(p - uRip[i].xy) - age * 0.75;
      if (d * d < 0.25) {
        h += 0.018 * sin(d * 30.0) * exp(-age * 1.0) * exp(-d * d * 22.0);
      }
    }
  }
  return h;
}

// lotus leaves: raised paraboloid bowls on stems
float leafHit(vec3 ro, vec3 rd, vec2 c, float y, float k, out vec2 q) {
  vec2 o = ro.xz - c;
  float A = k * dot(rd.xz, rd.xz) + 1e-5;
  float B = 2.0 * k * dot(o, rd.xz) - rd.y;
  float C = k * dot(o, o) + y - ro.y;
  float D = B * B - 4.0 * A * C;
  q = vec2(0.0);
  if (D < 0.0) return -1.0;
  float t = (-B - sqrt(D)) / (2.0 * A);
  if (t < 0.0) t = (-B + sqrt(D)) / (2.0 * A);
  q = o + rd.xz * t;
  return t;
}

// vertical stem: x = ray distance, y = t
vec2 stem(vec3 ro, vec3 rd, vec2 c, float top) {
  vec2 o = c - ro.xz;
  float t = dot(o, rd.xz) / max(dot(rd.xz, rd.xz), 1e-5);
  float y = ro.y + rd.y * t;
  if (t < 0.0 || y < 0.0 || y > top) return vec2(1.0, -1.0);
  vec2 bend = vec2(0.030, 0.018) * sin(y / top * 3.14159);
  return vec2(length(o + bend - rd.xz * t), t);
}

void plants(vec3 ro, vec3 rd, inout vec3 col, inout float best, float px) {
  vec3 sun = normalize(SUN);
  vec2 sf = stem(ro, rd, vec2(0.0), H + 0.12);
  if (sf.y > 0.0 && sf.y < best && sf.x < 0.040) {
    float x = sf.x / 0.040;
    vec3 g = vec3(0.10, 0.25, 0.06) * (0.45 + 0.75 * sqrt(max(1.0 - x * x, 0.0)));
    col = mix(col, g, 1.0 - smoothstep(0.040 - px * sf.y, 0.040, sf.x));
    best = sf.y;
  }
  for (int i = 0; i < 5; i++) {
    float f = float(i);
    float a = f * 1.2566 + 0.62;
    float R = 0.40 + 0.20 * hash(vec2(f, 2.0));
    vec2 c = vec2(cos(a), sin(a)) * (1.22 + 0.45 * hash(vec2(f, 7.0)));
    c += vec2(sin(uTime * 0.5 + f), cos(uTime * 0.4 + f * 2.0)) * 0.012;
    float y = 0.05 + 0.22 * hash(vec2(f, 11.0));
    float k = 0.30 + 0.25 * hash(vec2(f, 5.0));
    vec2 st = stem(ro, rd, c, y);
    if (st.y > 0.0 && st.y < best && st.x < 0.022) {
      col = mix(col, vec3(0.06, 0.16, 0.05), 1.0 - smoothstep(0.022 - px * st.y, 0.022, st.x));
      best = st.y;
    }
    vec2 q;
    float t = leafHit(ro, rd, c, y, k, q);
    if (t < 0.0 || t > best) continue;
    float r = length(q);
    float ang = atan(q.y, q.x) + f;
    float edge = R * (1.0 + 0.035 * sin(ang * 6.0 + f) + 0.012 * sin(ang * 17.0));
    float aa = px * t * 1.6;
    float cover = 1.0 - smoothstep(edge - aa, edge + aa, r);
    if (cover <= 0.0) continue;
    float u = r / edge;
    vec3 n = normalize(vec3(-2.0 * k * q.x, 1.0, -2.0 * k * q.y));
    vec3 leaf = mix(vec3(0.050, 0.180, 0.095), vec3(0.150, 0.340, 0.140), u * 0.7 + noise(q * 9.0 + f) * 0.45);
    float vein = abs(fract((ang + noise(q * 7.0) * 0.10) * 3.5014) - 0.5);
    leaf += vec3(0.09, 0.15, 0.06) * (1.0 - smoothstep(0.0, 0.05 / (0.15 + u), vein)) * (1.0 - u * 0.6);
    leaf += vec3(0.10, 0.14, 0.07) * (1.0 - smoothstep(0.0, 0.09, u));
    leaf *= 0.88 + 0.24 * noise(q * 45.0);
    if (dot(n, rd) > 0.0) { leaf *= 0.50; n = -n; } // underside of the leaf
    leaf *= 0.85 + 0.55 * sat(dot(n, sun));
    leaf += vec3(0.50, 0.62, 0.60) * pow(1.0 - sat(dot(n, -rd)), 3.0) * 0.22;
    leaf += vec3(1.0, 0.66, 0.38) * pow(sat(dot(reflect(rd, n), sun)), 6.0) * 0.20;
    leaf *= 1.0 - 0.18 * smoothstep(0.90, 1.0, u);
    // water pearls
    for (int j = 0; j < 3; j++) {
      float g = float(j);
      vec2 dc = vec2(cos(g * 2.3 + f), sin(g * 2.3 + f)) * R * (0.12 + 0.40 * hash(vec2(f, g)));
      vec2 v = (q - dc) / (0.018 + 0.024 * hash(vec2(g, f)));
      float l = length(v);
      if (l > 2.2) continue;
      leaf *= 1.0 - 0.32 * (1.0 - smoothstep(1.0, 1.6, length(v - vec2(0.35))));
      if (l < 1.0) {
        leaf = leaf * (1.15 + 0.5 * dot(v, vec2(0.7))) + vec3(0.30, 0.42, 0.46) * l * l * l;
        leaf += vec3(1.0) * (1.0 - smoothstep(0.10, 0.30, length(v + vec2(0.36))));
      }
    }
    col = mix(col, leaf, cover);
    best = t;
  }
}

void main() {
  vec2 fc = FlutterFragCoord().xy;
  vec2 s = (fc - 0.5 * uSize) / uSize.y;
  s.y = -s.y;

  vec3 target = vec3(0.0, 0.38, 0.0);
  vec3 ro = target + 4.1 * vec3(sin(uYaw) * cos(uPitch), sin(uPitch), cos(uYaw) * cos(uPitch));
  vec3 fw = normalize(target - ro);
  vec3 rt = normalize(cross(fw, vec3(0.0, 1.0, 0.0)));
  vec3 up = cross(rt, fw);
  vec3 rd = normalize(fw * 1.17 + rt * s.x + up * s.y);

  float px = 1.0 / (uSize.y * 1.17);
  vec3 col = sky(rd);
  float td, eT, eR;
  vec4 hit = march(ro, rd, 96, td, eT, eR);

  float tw = rd.y < 0.0 ? -ro.y / rd.y : -1.0;
  float best = 1e4;
  if (tw > 0.0 && (td < 0.0 || tw < td)) {
    best = tw;
    vec3 wp = ro + rd * tw;
    vec2 p = wp.xz;
    float e = 0.012;
    float h = ripple(p);
    vec3 n = normalize(vec3(-(ripple(p + vec2(e, 0.0)) - h) / e, 1.0,
                            -(ripple(p + vec2(0.0, e)) - h) / e));
    vec3 r = reflect(rd, n);
    r.y = abs(r.y);
    vec3 from = wp + vec3(0.0, 0.004, 0.0);
    vec3 refl = sky(r);
    float rtd, a1, a2;
    vec4 rh = march(from, r, 44, rtd, a1, a2);
    if (rtd > 0.0) refl = shade(from + r * rtd, r, rh);
    float far = rtd > 0.0 ? rtd : 1e4;
    float before = far;
    plants(from, r, refl, far, px * 3.0);
    float fres = 0.22 + 0.78 * pow(1.0 - sat(-rd.y), 4.0);
    col = vec3(0.004, 0.022, 0.020) + refl * (fres + (rtd > 0.0 || far < before ? 0.30 : 0.10));
    col += vec3(1.0, 0.66, 0.36) * pow(sat(dot(r, normalize(SUN))), 30.0) * 0.55;
    col *= 1.0 - 0.40 * exp(-dot(p, p) * 9.0);
    col = mix(col, sky(vec3(rd.x, 0.02, rd.z)), smoothstep(3.5, 12.0, length(p)));
  } else if (td > 0.0) {
    best = td;
    col = shade(ro + rd * td, rd, hit);
  }
  // soften the petal edge
  if (td < 0.0 && eT > 0.0 && eR < px * 1.6 && eT < best) {
    vec3 ep = ro + rd * eT;
    col = mix(col, shade(ep, rd, map(ep)), 1.0 - smoothstep(px * 0.2, px * 1.6, eR));
    best = eT;
  }
  plants(ro, rd, col, best, px);

  // fireflies
  for (int i = 0; i < 16; i++) {
    float f = float(i);
    vec2 c = vec2(sin(uTime * (0.10 + 0.05 * hash(vec2(f, 1.0))) + f * 2.4) * 0.30,
                  sin(uTime * 0.14 + f * 1.7) * 0.22 + (hash(vec2(f, 3.0)) - 0.5) * 0.5);
    float fd = dot(s - c, s - c);
    if (fd > 0.01) continue;
    float tw_ = pow(sat(0.5 + 0.5 * sin(uTime * 1.6 + f * 4.0)), 3.0);
    col += vec3(1.0, 0.84, 0.40) * tw_ * (0.0000035 / (fd + 0.000012)) * 0.7;
  }

  col += vec3(1.0, 0.52, 0.28) * 0.05 * smoothstep(0.6, 0.0, length(s - vec2(-0.2, 0.35)));
  col *= 1.0 - 0.50 * smoothstep(0.28, 0.75, length(s * vec2(1.2, 0.85)));
  col = col * 1.12 / (1.0 + col * 0.22);
  col = pow(max(col, 0.0), vec3(0.95));
  col += (hash(fc + fract(uTime) * 100.0) - 0.5) * 0.018;
  col *= smoothstep(0.0, 1.0, uTime);
  fragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
}
