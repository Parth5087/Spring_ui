// Spring UI liquid glass — original fragment shader.
//
// One glass body is a rounded-rect signed distance field. The
// bevel is treated as a hemisphere: its height field gives a
// surface normal, and the backdrop is sampled through Snell-style
// refraction along that normal, so content bends only near the
// rim and stays clear in the centre — the liquid-glass look.
// A second rounded rect can be smooth-min merged into the field
// (metaball neck) so a lens melts into its bar, a dock tile into
// its dock, and so on; the neck concavity is shaded so the join
// reads as one continuous sheet of glass, corners included.
// Pressing dents the surface under the finger: the dent is an
// elliptical dimple stretched along the drag direction, with a
// bright meniscus ring, a specular spot toward the key light and
// extra bend on the leading edge; on release the spring
// overshoot (negative press) briefly bulges the surface back.
// Directional glint, counter-glint, dark contour, inner bevel
// shadow, chromatic dispersion at the rim and a saturation lift
// complete the material. All coordinates are device pixels from
// the screen origin, matching FlutterFragCoord for backdrop
// filters. No copied package code; written from scratch.
#version 460 core
#include <flutter/runtime_effect.glsl>

precision highp float;

// Set by the engine: backdrop size in device px.
uniform vec2 uSize;
// Glass body rect: x, y, width, height (device px, screen origin).
uniform vec4 uRect;
// radius, bezel width, refraction strength, dark theme (0/1).
uniform vec4 uParams;
// Tint rgb and amount (palette/override colour only, never accent).
uniform vec4 uTint;
// Touch x, touch y (device px), press amount, glint strength.
// Press is spring-driven: 0..1.25 while held, briefly negative
// during the release overshoot bulge.
uniform vec4 uPress;
// Merge body centre x, y and half width, half height (device px).
uniform vec4 uMerge;
// Merge radius, merge strength 0..1, frost amount, saturation lift.
uniform vec4 uMergeParams;
// Drag velocity x, y (device px/s, smoothed), anisotropic stretch
// amount 0..1, reserved (kept 0).
uniform vec4 uMotion;

uniform sampler2D uBackdrop;

out vec4 fragColor;

float sdRoundBox(vec2 p, vec2 halfSize, float radius) {
  vec2 q = abs(p) - halfSize + radius;
  return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
}

// Polynomial smooth-min: two fields melt into one with a neck
// whose width grows with k. Also reports the blend factor h so
// the neck concavity can be shaded (corner/join continuity).
float smin(float a, float b, float k, out float h) {
  h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
  return mix(b, a, h) - k * h * (1.0 - h);
}

// Combined field plus neck factor: 1 in the middle of the merge
// join, 0 on either body alone.
float field(vec2 px, out float neck) {
  vec2 centre = uRect.xy + uRect.zw * 0.5;
  float radius = min(uParams.x, min(uRect.z, uRect.w) * 0.5);
  float d = sdRoundBox(px - centre, uRect.zw * 0.5, radius);
  neck = 0.0;
  if (uMergeParams.y > 0.001) {
    float mergeRadius = min(uMergeParams.x, min(uMerge.z, uMerge.w));
    float other = sdRoundBox(px - uMerge.xy, uMerge.zw, mergeRadius);
    float k = mix(2.0, uParams.y * 1.6, uMergeParams.y);
    float h;
    d = smin(d, other, k, h);
    // Only shade the neck where the join is actually near the
    // surface; deep inside either body h is meaningless.
    neck = 4.0 * h * (1.0 - h) * (1.0 - smoothstep(0.0, k, abs(d)));
  }
  return d;
}

float fieldOnly(vec2 px) {
  float neck;
  return field(px, neck);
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
  float neck;
  float d = field(px, neck);

  // Outside the glass the backdrop passes through untouched, so
  // the filter can cover a padded area (merge neck, press dent)
  // without greying what surrounds the body.
  if (d > 1.5) {
    fragColor = vec4(back, 1.0);
    return;
  }

  float bezel = max(uParams.y, 1.0);
  float dark = uParams.w;
  float press = uPress.z;
  float pressIn = clamp(press, 0.0, 1.25);
  float bulge = clamp(-press, 0.0, 0.4);

  // Field gradient = outward surface direction of the bevel.
  // The epsilon scales with the bezel so the normal sweeps
  // smoothly around corners instead of kinking at the arc joins.
  float eps = clamp(bezel * 0.12, 1.0, 3.0);
  vec2 e = vec2(eps, 0.0);
  vec2 grad = vec2(
    fieldOnly(px + e.xy) - fieldOnly(px - e.xy),
    fieldOnly(px + e.yx) - fieldOnly(px - e.yx)
  );
  vec2 normal2d = grad / max(length(grad), 0.0001);

  // Hemisphere bevel profile: height rises from the rim to full
  // thickness across the bezel; the slope (and so the bend) is
  // strongest at the rim and zero in the flat centre.
  float depth = clamp(-d / bezel, 0.0, 1.0);
  float slope = sqrt(max(1.0 - depth * depth, 0.0));
  float bend = slope * slope * uParams.z;

  // Press dent: an elliptical dimple under the finger, stretched
  // along the drag velocity (anisotropic), so a sliding finger
  // pulls the surface with it. The release overshoot flips the
  // dimple into a shallow bulge with the opposite bend.
  vec2 vel = uMotion.xy;
  float speed = length(vel);
  vec2 dragDir = speed > 1.0 ? vel / speed : vec2(1.0, 0.0);
  vec2 dragPerp = vec2(-dragDir.y, dragDir.x);
  float stretchAmt = clamp(uMotion.z, 0.0, 1.0);
  vec2 toTouch = px - uPress.xy;
  float along = dot(toTouch, dragDir);
  float across = dot(toTouch, dragPerp);
  float dentRadius = bezel * 3.2;
  float rAlong = dentRadius * (1.0 + 0.55 * stretchAmt);
  float rAcross = dentRadius * (1.0 - 0.18 * stretchAmt);
  float q = (along * along) / (rAlong * rAlong) +
      (across * across) / (rAcross * rAcross);
  float dimple = exp(-q);
  float dent = pressIn * dimple;
  float bulgeAmt = bulge * dimple;
  float touchDist = length(toTouch);
  vec2 dentDir = touchDist > 0.001 ? toTouch / touchDist : vec2(0.0);
  // Meniscus ring: the raised lip around the dimple catches light.
  float ring = pressIn * q * exp(1.0 - q) * 0.5;
  // Leading edge: glass ahead of a moving finger bends harder.
  float lead = stretchAmt * pressIn *
      clamp(along / max(rAlong, 1.0), 0.0, 1.0) * dimple;

  vec2 offset = -normal2d * bend * (1.0 + 0.35 * lead + 0.5 * bulgeAmt)
      + dentDir * (dent - bulgeAmt * 1.6) * bezel * 0.38
      - dragDir * lead * bezel * 0.22;

  // Chromatic dispersion only where the bend is strong (rim/dent).
  float bendAmt = clamp(bend / max(uParams.z, 0.001), 0.0, 1.0);
  float dispersion = 0.06 * max(bendAmt, dent * 0.7);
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

  // Palette/override tint only.
  bent = mix(bent, uTint.rgb, uTint.a);

  // Lighting. Key light from the top-left, counter-light from the
  // bottom-right, dark contour on the unlit flanks.
  vec2 keyLight = normalize(vec2(-1.0, -1.0));
  float facing = dot(normal2d, keyLight);
  float rim = 1.0 - smoothstep(0.0, 2.2, -d);
  float bevelLight = (1.0 - depth) * slope;

  // The rim nearest the finger brightens while pressed, as if the
  // dent tilts that edge toward the light.
  float rimNearTouch = rim * pressIn *
      exp(-touchDist * touchDist / (dentRadius * dentRadius * 2.2));

  float glint = uPress.w;
  bent += glint * rim * (0.55 + 0.65 * max(facing, 0.0)) *
      mix(0.75, 1.0, dark);
  bent += glint * bevelLight * max(facing, 0.0) * 0.22;
  bent += glint * bevelLight * max(-facing, 0.0) * 0.10;
  bent += glint * rimNearTouch * 0.35;

  // Dark contour where neither light reaches, plus the inner
  // bevel shadow that gives the sheet thickness. The merge neck
  // gets its own soft shadow in the concavity so two bodies read
  // as one continuous sheet, not two shapes overlapping.
  float contour = rim * (1.0 - abs(facing));
  bent *= 1.0 - contour * mix(0.16, 0.30, dark);
  float innerShadow = smoothstep(0.0, 0.45, depth) *
      (1.0 - smoothstep(0.45, 1.0, depth));
  bent *= 1.0 - innerShadow * bevelLight * mix(0.05, 0.12, dark);
  bent *= 1.0 - neck * bevelLight * mix(0.10, 0.20, dark);
  bent += glint * neck * rim * max(facing, 0.0) * 0.18;

  // Press glow blooming under the finger, meniscus ring light,
  // and a specular spot offset toward the key light. The bulge
  // glows faintly too, so the overshoot is visible, not just felt.
  bent += dent * mix(0.20, 0.30, dark);
  bent += ring * mix(0.10, 0.16, dark);
  vec2 specCentre = uPress.xy + keyLight * dentRadius * 0.45;
  float specDist = length(px - specCentre);
  bent += pressIn * exp(-specDist * specDist /
      (dentRadius * dentRadius * 0.35)) * mix(0.16, 0.24, dark);
  bent += bulgeAmt * mix(0.10, 0.16, dark);

  // Antialiased edge into the untouched backdrop.
  float coverage = clamp(0.5 - d, 0.0, 1.0);
  fragColor = vec4(mix(back, bent, coverage), 1.0);
}
