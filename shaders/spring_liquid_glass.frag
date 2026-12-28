// Spring UI liquid glass — original fragment shader.
//
// One glass body is a rounded-rect signed distance field. The
// bevel is treated as a hemisphere: its height field gives a
// surface normal, and the backdrop is sampled through Snell-style
// refraction along that normal, so content bends only near the
// rim and stays clear in the centre — the liquid-glass look.
// A second rounded rect can be smooth-min merged into the field
// (metaball neck) so a lens melts into its bar, a dock tile into
// its dock, and so on. Directional glint, counter-glint, dark
// contour, inner bevel shadow, chromatic dispersion at the rim,
// saturation lift and a press dent at the touch point complete
// the material. All coordinates are device pixels from the
// screen origin, matching FlutterFragCoord for backdrop filters.
#version 460 core
#include <flutter/runtime_effect.glsl>

precision highp float;

// Set by the engine: backdrop size in device px.
uniform vec2 uSize;
// Glass body rect: x, y, width, height (device px, screen origin).
uniform vec4 uRect;
// radius, bezel width, refraction strength, dark theme (0/1).
uniform vec4 uParams;
// Tint rgb and amount (primary colour only, never accent).
uniform vec4 uTint;
// Touch x, touch y (device px), press amount 0..1, glint strength.
uniform vec4 uPress;
// Merge body centre x, y and half width, half height (device px).
uniform vec4 uMerge;
// Merge radius, merge strength 0..1, frost amount, saturation lift.
uniform vec4 uMergeParams;

uniform sampler2D uBackdrop;

out vec4 fragColor;

float sdRoundBox(vec2 p, vec2 halfSize, float radius) {
  vec2 q = abs(p) - halfSize + radius;
  return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
}

// Polynomial smooth-min: two fields melt into one with a neck
// whose width grows with k.
float smin(float a, float b, float k) {
  float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
  return mix(b, a, h) - k * h * (1.0 - h);
}

float field(vec2 px) {
  vec2 centre = uRect.xy + uRect.zw * 0.5;
  float radius = min(uParams.x, min(uRect.z, uRect.w) * 0.5);
  float d = sdRoundBox(px - centre, uRect.zw * 0.5, radius);
  if (uMergeParams.y > 0.001) {
    float mergeRadius = min(uMergeParams.x, min(uMerge.z, uMerge.w));
    float other = sdRoundBox(px - uMerge.xy, uMerge.zw, mergeRadius);
    float neck = mix(2.0, uParams.y * 1.6, uMergeParams.y);
    d = smin(d, other, neck);
  }
  return d;
}

vec3 tex(vec2 px) {
  vec2 uv = clamp(px / uSize, 0.0, 1.0);
#ifdef IMPELLER_TARGET_OPENGLES
  uv.y = 1.0 - uv.y;
#endif
  return texture(uBackdrop, uv).rgb;
}

void main() {
  vec2 px = FlutterFragCoord().xy;
  vec3 back = tex(px);
  float d = field(px);

  // Outside the glass the backdrop passes through untouched, so
  // the filter can cover a padded area (merge neck, press dent)
  // without greying what surrounds the body.
  if (d > 1.5) {
    fragColor = vec4(back, 1.0);
    return;
  }

  float bezel = max(uParams.y, 1.0);
  float dark = uParams.w;

  // Field gradient = outward surface direction of the bevel.
  vec2 e = vec2(1.0, 0.0);
  vec2 grad = vec2(
    field(px + e.xy) - field(px - e.xy),
    field(px + e.yx) - field(px - e.yx)
  );
  vec2 normal2d = grad / max(length(grad), 0.0001);

  // Hemisphere bevel profile: height rises from the rim to full
  // thickness across the bezel; the slope (and so the bend) is
  // strongest at the rim and zero in the flat centre.
  float depth = clamp(-d / bezel, 0.0, 1.0);
  float slope = sqrt(max(1.0 - depth * depth, 0.0));
  float bend = slope * slope * uParams.z;

  // Press dent: the surface dips under the finger, bending the
  // backdrop locally and catching extra light.
  vec2 toTouch = px - uPress.xy;
  float touchDist = length(toTouch);
  float dentRadius = bezel * 3.2;
  float dent = uPress.z * exp(-touchDist * touchDist /
      (dentRadius * dentRadius));
  vec2 dentDir = touchDist > 0.001 ? toTouch / touchDist : vec2(0.0);

  vec2 offset = -normal2d * bend + dentDir * dent * bezel * 0.35;

  // Chromatic dispersion only where the bend is strong (rim).
  float dispersion = 0.06 * clamp(bend / max(uParams.z, 0.001), 0.0, 1.0);
  vec3 bent = vec3(
    tex(px + offset * (1.0 - dispersion)).r,
    tex(px + offset).g,
    tex(px + offset * (1.0 + dispersion)).b
  );

  // Light frost: a small cross blur mixed by the frost amount.
  float frost = uMergeParams.z;
  if (frost > 0.001) {
    float stepPx = 1.5 + frost * 2.5;
    vec3 blur = (
      tex(px + offset + vec2(stepPx, 0.0)) +
      tex(px + offset - vec2(stepPx, 0.0)) +
      tex(px + offset + vec2(0.0, stepPx)) +
      tex(px + offset - vec2(0.0, stepPx))
    ) * 0.25;
    bent = mix(bent, blur, frost * 0.55);
  }

  // Saturation lift so colours stay alive through the glass.
  float luma = dot(bent, vec3(0.299, 0.587, 0.114));
  bent = mix(vec3(luma), bent, 1.0 + uMergeParams.w);

  // Primary-only tint.
  bent = mix(bent, uTint.rgb, uTint.a);

  // Lighting. Key light from the top-left, counter-light from the
  // bottom-right, dark contour on the unlit flanks.
  vec2 keyLight = normalize(vec2(-1.0, -1.0));
  float facing = dot(normal2d, keyLight);
  float rim = 1.0 - smoothstep(0.0, 2.2, -d);
  float bevelLight = (1.0 - depth) * slope;

  float glint = uPress.w;
  bent += glint * rim * (0.55 + 0.65 * max(facing, 0.0)) *
      mix(0.75, 1.0, dark);
  bent += glint * bevelLight * max(facing, 0.0) * 0.22;
  bent += glint * bevelLight * max(-facing, 0.0) * 0.10;

  // Dark contour where neither light reaches, plus the inner
  // bevel shadow that gives the sheet thickness.
  float contour = rim * (1.0 - abs(facing));
  bent *= 1.0 - contour * mix(0.16, 0.30, dark);
  float innerShadow = smoothstep(0.0, 0.45, depth) *
      (1.0 - smoothstep(0.45, 1.0, depth));
  bent *= 1.0 - innerShadow * bevelLight * mix(0.05, 0.12, dark);

  // Press glow blooming under the finger.
  bent += dent * mix(0.20, 0.30, dark);

  // Antialiased edge into the untouched backdrop.
  float coverage = clamp(0.5 - d, 0.0, 1.0);
  fragColor = vec4(mix(back, bent, coverage), 1.0);
}
