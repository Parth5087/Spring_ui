// AA FILE tools/gen.py BANAVE CHE (tools/premium.src mathi). Hathe na badlo.
// ignore_for_file: non_constant_identifier_names, prefer_final_locals
part of 'premium_toggle.dart';

class _Art extends Pen {
  void frame(int top, int bot, int inner) {
  blur(12); box(10, 44, 280, 130, 65, 0x000000, dark ? 0.55 : 0.22); blur(0);
  lg(0, 34, 0, 164, [top, bot], [1, 1], [0, 1]); box(10, 34, 280, 130, 65, -1, 1);
  boxLine(11, 35, 278, 128, 64, 0xffffff, 0.28, 1.4);
  box(23, 47, 254, 104, 52, inner, 1);
  }

  void recess() {
  save(); clipBox(23, 47, 254, 104, 52);
  blur(6); boxLine(21, 49, 258, 110, 55, 0x000000, 0.5, 9); blur(0);
  restore();
  boxLine(23, 47, 254, 104, 52, 0x000000, 0.3, 1);
  }

  void chrome(num x, num y, num r) {
  lg(x, y - r, x, y + r, [0xf4f6fb, 0x8b93a6, 0x14161e, 0x3a4152, 0xaab6cf], [1, 1, 1, 1, 1], [0, 0.28, 0.54, 0.72, 1]);
  }

  double shapeX(int kind, int i) {
  if (kind == 0) { return moonX(i); }
  if (kind == 1) { return riseX(i); }
  return sunX(i);
  }

  double shapeY(int kind, int i) {
  if (kind == 0) { return moonY(i); }
  if (kind == 1) { return riseY(i); }
  return sunY(i);
  }

  double moonX(int i) {
  var n = 0;
  for (var y = 0 - 4; y <= 4; y++) { for (var x = 0 - 4; x <= 4; x++) {
    if (x * x + y * y <= 19 && (x - 2) * (x - 2) + (y + 2) * (y + 2) > 12) { if (n == i % 34) { return (x * 4.6 - 3).toDouble(); } n++; }
  } }
  return (i % 2 == 0 ? 14 + (i % 3 - 1) * 4 : 14).toDouble();
  }

  double moonY(int i) {
  var n = 0;
  for (var y = 0 - 4; y <= 4; y++) { for (var x = 0 - 4; x <= 4; x++) {
    if (x * x + y * y <= 19 && (x - 2) * (x - 2) + (y + 2) * (y + 2) > 12) { if (n == i % 34) { return (y * 4.6 + 2).toDouble(); } n++; }
  } }
  return (i % 2 == 0 ? -14 : -14 + (i % 3 - 1) * 4).toDouble();
  }

  double riseX(int i) {
  if (i < 27) { var row = floor(i / 9); return (i % 9 - 4) * 4.6 * (row == 0 ? 0.6 : (row == 1 ? 0.85 : 1.0)); }
  if (i < 36) { return (i - 31) * 5.4; }
  var a = pi + ((i - 36) % 5) * pi / 4;
  return cos(a) * (i < 41 ? 21 : 26);
  }

  double riseY(int i) {
  if (i < 27) { return (floor(i / 9) - 2) * 4.6 + 2; }
  if (i < 36) { return 12.0; }
  var a = pi + ((i - 36) % 5) * pi / 4;
  return sin(a) * (i < 41 ? 21 : 26) + 2;
  }

  double sunX(int i) {
  if (i % 33 < 9) { return (i % 33 % 3 - 1) * 4.8; }
  var j = i % 33 - 9;
  return cos(floor(j / 3) * pi / 4) * (13 + (j % 3) * 5.4);
  }

  double sunY(int i) {
  if (i % 33 < 9) { return (floor(i % 33 / 3) - 1) * 4.8; }
  var j = i % 33 - 9;
  return sin(floor(j / 3) * pi / 4) * (13 + (j % 3) * 5.4);
  }

  void explorer(num x, num y, num run, num hat, num idol, num lean) {
  save(); move(x, y); turn(lean);
  var sw = sin(run) * 7;
  line(0, 0 - 6, 0 - 3 - sw, 9, 0x4a2c18, 1, 4.5); line(0, 0 - 6, 3 + sw, 9, 0x5a3820, 1, 4.5);
  box(0 - 3.5 - sw - 2, 7, 8, 4, 2, 0x24150c, 1); box(0 + sw, 7, 8, 4, 2, 0x24150c, 1);
  line(0, 0 - 20, 0, 0 - 5, 0xc99a5f, 1, 9);
  line(0, 0 - 17, 0 - 8 + sw * 0.6, 0 - 9, 0xc99a5f, 1, 3.6); line(0, 0 - 17, 8 - sw * 0.6, idol > 0 ? 0 - 27 : 0 - 9, 0xc99a5f, 1, 3.6);
  circle(0, 0 - 27, 5.6, 0xd9a878, 1);
  if (hat > 0) { box(0 - 10, 0 - 33.5, 20, 3.4, 1.7, 0x7a4a24, 1); box(0 - 5.5, 0 - 39, 11, 7, 3, 0x8a5830, 1); }
  if (idol > 0) { blur(5); circle(10, 0 - 33, 8, 0xffd25a, 0.8); blur(0); circle(10, 0 - 35, 3.6, 0xffd25a, 1); box(7, 0 - 33, 6, 8, 2, 0xe8aa2c, 1); }
  restore();
  }

  double waveY(num x, num t, num level, num k, num amp) {
  var d = (x - k) / 30;
  return 0.0 + level + sin(x * 0.045 + t * 2.2) * 3 + sin(x * 0.09 - t * 3.1) * 1.6 - amp * pow2(2.718, 0 - d * d) * 44 + amp * pow2(2.718, 0 - (d - 1.7) * (d - 1.7)) * 12;
  }

  void neon(int col, num a) {
  blur(9); boxLine(32, 56, 236, 86, 43, col, 0.9 * a, 7); blur(3); boxLine(32, 56, 236, 86, 43, col, a, 4); blur(0);
  boxLine(32, 56, 236, 86, 43, mix(col, 0xffffff, 0.55), a, 2);
  }

  void tube(num x, int col, num a) {
  blur(10); ring(x, 99, 36, col, 0.95 * a, 8); blur(3); ring(x, 99, 36, col, a, 4.5); blur(0);
  ring(x, 99, 36, mix(col, 0xffffff, 0.6), a, 2);
  }

  void reactor(num x, num power, num spin, int core, num tri) {
  blur(13); circle(x, 99, 40, core, 0.75 * power); blur(0);
  lg(x - 40, 59, x + 40, 139, [0xf6d889, 0x9c6b1f, 0x5a3a10, 0xd9a94a], [1, 1, 1, 1], [0, 0.4, 0.7, 1]); circle(x, 99, 44, -1, 1);
  circle(x, 99, 37, 0x171014, 1);
  for (var i = 0; i < 8; i++) {
    var a = spin + i * pi / 4;
    arc(x, 99, 28, a, pi / 4 - 0.52, mix(0x5a3a16, mix(core, 0xffffff, 0.6), power), 1, 11);
  }
  for (var i = 0; i < 4; i++) { circle(x + cos(i * pi / 2 + pi / 4) * 40.5, 99 + sin(i * pi / 2 + pi / 4) * 40.5, 1.8, 0x4a3008, 1); }
  ring(x, 99, 20, 0x8a5c1c, 1, 4);
  circle(x, 99, 17, 0x120a0e, 1);
  blur(7); circle(x, 99, 9, core, power); blur(0);
  circle(x, 99, 9, mix(0x2a2024, mix(core, 0xffffff, 0.75), power), 1);
  save(); move(x, 99); turn(tri);
  poly2([0 - 8, 0 - 5, 8, 0 - 5, 0, 10, 0 - 8, 0 - 5], mix(0x7a5a2a, 0xffffff, power), 1, 1.8);
  restore();
  }

  void crane(num x, num y, num s, num flap, int col) {
  save(); move(x, y); zoom(s, s);
  var w = sin(flap) * 16;
  poly([0 - 4, 2, 0 - 44, 0 - 20 - w, 0 - 12, 10], mix(col, 0x000000, 0.08), 1);
  poly([0 - 2, 2, 4, 0 - 40 - w, 12, 6], mix(col, 0xffffff, 0.28), 1);
  poly([4, 2, 44, 0 - 24 - w, 14, 12], col, 1);
  poly([0 - 12, 4, 4, 0, 20, 8, 2, 22], mix(col, 0xffffff, 0.12), 1);
  poly([4, 0, 20, 8, 2, 22], mix(col, 0x000000, 0.14), 1);
  poly([44, 0 - 24 - w, 54, 0 - 20 - w, 42, 0 - 19 - w], mix(col, 0x000000, 0.3), 1);
  restore();
  }

  void t_symbiote() {
  var rim = dark ? 0xd9d8df : 0xfbfbfd;
  frame(rim, dark ? 0x9c9aa8 : 0xd5d3de, dark ? 0xb9b7c4 : 0xe4e3ea);
  recess();
  var k = lerp(75, 225, ease((p - 0.25) / 0.5));
  var cover = on ? cl(sin(p * pi) * 1.5, 0, 1) : 0.0;
  if (p < 0.55 || !on) {
    var wx = on ? k : 75.0;
    var wa = on ? 1.0 : cl(1 - p * 1.6, 0, 1);
    blur(7); circle(wx + 3, 106, 44, 0x000000, 0.25 * wa); blur(0);
    rg(wx - 14, 82, 70, [0xffffff, 0xd9d7e2], [wa, wa], [0, 1]); circle(wx, 99, 45, -1, 1);
  }
  if (!on && p > 0.02) {
    var fall = 1 - p;
    var dx = 225.0;
    var dy = 99 + fall * fall * 92;
    var r = 46 * cl(p * 1.25, 0, 1);
    circle(dx, dy, r, 0x07070d, 1);
    smooth([dx - r * 0.5, dy + r * 0.7, dx, dy + r * 1.1 + 24 * sin(p * pi), dx + r * 0.5, dy + r * 0.7, dx, dy], 0x07070d, 1);
    ring(dx, dy, r - 3, 0x6a5cff, 0.35, 2);
    oval(dx - r * 0.3, dy - r * 0.45, r * 0.28, r * 0.14, 0xffffff, 0.5);
  }
  if (on && p > 0.02) {
    var solid = cl((p - 0.55) / 0.35, 0, 1);
    var bx = lerp(75, 225, ease(p * 1.4));
    if (cover > 0.03) {
      var pts = [];
      for (var i = 0; i < 22; i++) {
        var a = i * pi * 2 / 22;
        var spike = 1 + 0.16 * sin(a * 7 + t * 9) * cover + (i % 4 == 0 ? 0.14 * cover : 0.0);
        push(pts, lerp(bx, 150, cover) + cos(a) * lerp(46, 146, cover) * spike);
        push(pts, 99 + sin(a) * lerp(46, 70, cover) * spike);
      }
      smooth(pts, 0x06060c, 1);
      blur(5); oval(150, 99 - 42 * cover, 86 * cover, 7 * cover, 0x9a98c8, 0.5 * cover); blur(0);
      oval(150 - 46 * cover, 99 - 44 * cover, 22 * cover, 3 * cover, 0xffffff, 0.75 * cover);
      blur(3); arc(150, 99 - 14 * cover, 60 * cover, 0.5, 1.5, 0x35d6a8, 0.45 * cover, 3); arc(150, 99 - 14 * cover, 74 * cover, 1.9, 0.8, 0x6a5cff, 0.55 * cover, 3); blur(0);
      ring(225, 99, 34 * cover, 0x8f8cff, 0.22 * cover, 1.5);
      for (var j = 0; j < 6; j++) {
        var y0 = 68 + j * 12;
        var x0 = 40 + rnd(j) * 30;
        var reach = (90 + rnd(j + 9) * 80) * cover;
        var w1 = sin(t * 5 + j) * 7;
        curve(x0, y0, x0 + reach * 0.35, y0 - 14 + w1, x0 + reach * 0.65, y0 + 16 - w1, x0 + reach, 99 + (j - 2.5) * 5, 0x8f8cff, 0.28 * cover, 4.5 - j % 3);
        curve(x0, y0 - 2, x0 + reach * 0.35, y0 - 16 + w1, x0 + reach * 0.65, y0 + 14 - w1, x0 + reach, 97 + (j - 2.5) * 5, 0xffffff, 0.4 * cover, 1);
      }
    }
    if (solid > 0) {
      var sway = sin(t * 2) * 1.5;
      circle(225, 99, 46 * solid, 0x07070d, 1);
      smooth([212, 135, 222 + sway, 160 + sway * 3, 232, 137, 224, 120], 0x07070d, solid);
      circle(223 + sway, 160 + sway * 3, 5 * solid, 0x07070d, 1);
      ring(225, 99, 43 * solid, 0x35d6a8, 0.25, 1.5);
      ring(225, 99, 45 * solid, 0x6a5cff, 0.45, 1.5);
      oval(210, 76, 14 * solid, 7 * solid, 0xffffff, 0.55);
    }
  }
  }

  void t_snowglobe() {
  var e = ease(p);
  frame(mix(0xf3eee8, 0x3a3b52, e), mix(0xc9beb2, 0x1d1e30, e), 0x6fb4e8);
  save(); clipBox(23, 47, 254, 104, 52);
  var dusk = cl(1 - abs(p - 0.5) * 2.6, 0, 1);
  var skyTop = mix(mix(0x5aa4e6, 0x141a48, e), 0x6a3f86, dusk);
  var skyBot = mix(mix(0xbfe4fb, 0x2d3a78, e), 0xffa24a, dusk);
  lg(0, 47, 0, 135, [skyTop, skyBot], [1, 1], [0, 1]); rect(23, 47, 254, 104, -1, 1);
  if (p > 0.6) {
    for (var i = 0; i < 26; i++) {
      var tw = 0.5 + 0.5 * sin(t * 3 + i * 2);
      rect(30 + rnd(i) * 240, 50 + rnd(i + 40) * 50, 2, 2, 0xffffff, (p - 0.6) * 2.5 * tw);
    }
  }
  var sunx = lerp(236, 190, e * 2);
  var suny = lerp(64, 150, cl(p * 1.35, 0, 1));
  blur(7); circle(sunx, suny, 14, 0xffd27a, 1 - cl((p - 0.6) * 3, 0, 1)); blur(0);
  rect(sunx - 6, suny - 8, 12, 16, 0xffd978, 1 - e); rect(sunx - 8, suny - 6, 16, 12, 0xffd978, 1 - e);
  var moon = cl((p - 0.55) * 2.4, 0, 1);
  var my = lerp(100, 62, ease(moon));
  blur(8); circle(52, my, 13, 0xcfd8ff, 0.7 * moon); blur(0);
  rect(46, my - 8, 12, 16, 0xf4f1de, moon); rect(44, my - 6, 16, 12, 0xf4f1de, moon);
  if (p < 0.4) {
    var cx = 150 + sin(t * 0.4) * 14;
    rect(cx, 62, 22, 5, 0xffffff, 0.9 - p * 2); rect(cx + 5, 58, 11, 4, 0xffffff, 0.9 - p * 2);
  }
  var hill = mix(mix(0x8fa8d8, 0x28306a, e), 0xa4608e, dusk);
  for (var i = 0; i < 52; i++) {
    var hx = 23 + i * 5;
    var hh = 112 - abs(sin(i * 0.19)) * 17 - abs(sin(i * 0.47)) * 6;
    rect(hx, floor(hh / 3) * 3, 5.6, 60, hill, 1);
  }
  var grass = mix(mix(0x68b24a, 0x232a52, e), 0xc08a34, dusk);
  rect(23, 128, 254, 30, grass, 1);
  for (var i = 0; i < 40; i++) {
    rect(26 + rnd(i + 3) * 246, 130 + rnd(i + 5) * 18, 2.5, 2.5, i % 3 == 0 ? 0xffe9a8 : mix(grass, 0x000000, 0.25), 1);
  }
  var wall = mix(0xf1e3c8, 0x555a86, e);
  var roof = mix(0x3f66b8, 0x2b3166, e);
  rect(46, 102, 44, 30, wall, 1);
  for (var i = 0; i < 4; i++) { rect(46, 107 + i * 7, 44, 1.5, mix(wall, 0x000000, 0.18), 1); }
  for (var i = 0; i < 8; i++) { rect(62 - i * 4, 78 + i * 3, 12 + i * 8, 3.4, mix(roof, 0xffffff, i % 2 == 0 ? 0.12 : 0.0), 1); }
  rect(78, 74, 7, 15, 0xb5543c, 1);
  rect(63, 114, 11, 18, roof, 1);
  var lit = mix(0x4a78c8, 0xffd873, cl((p - 0.45) * 2.5, 0, 1));
  rect(50, 110, 9, 9, lit, 1); rect(78, 110, 9, 9, lit, 1);
  if (p > 0.6) { blur(6); rect(48, 108, 13, 13, 0xffd873, 0.5); rect(76, 108, 13, 13, 0xffd873, 0.5); blur(0); }
  var leaf = mix(mix(0x3f8f3a, 0x1b3a44, e), 0x9c8420, dusk);
  rect(234, 112, 6, 22, 0x6b4327, 1);
  circle(237, 98, 17, leaf, 1); circle(226, 106, 11, leaf, 1); circle(248, 105, 12, leaf, 1);
  for (var i = 0; i < 14; i++) { rect(224 + rnd(i + 8) * 24, 86 + rnd(i + 18) * 24, 3, 3, mix(leaf, 0xffffff, 0.25), 1); }
  for (var i = 0; i < 6; i++) { rect(118 + i * 10, 124, 2.5, 10, mix(0x9a6b42, 0x3a3560, e), 1); }
  rect(118, 127, 52, 2, mix(0x9a6b42, 0x3a3560, e), 1);
  if (dusk > 0.2) {
    for (var i = 0; i < 4; i++) {
      var bx = 150 + i * 22 + sin(t + i) * 8 + p * 30;
      var by = 62 + (i % 2) * 9;
      var flap = sin(t * 9 + i) * 3;
      poly2([bx - 5, by - flap, bx, by, bx + 5, by - flap], 0x3a2342, dusk, 1.6);
    }
  }
  restore();
  recess();
  var k = lerp(75, 225, easeBack(p));
  var shake = sin(p * pi);
  blur(8); oval(k, 143, 38, 7, 0x000000, 0.35); blur(0);
  rg(k - 16, 80, 80, [0xffffff, 0xffffff], [0.22, 0.04], [0, 1]); circle(k, 99, 46, -1, 1);
  save(); clipCircle(k, 99, 44);
  for (var i = 0; i < 34; i++) {
    var sx = k - 42 + mod(rnd(i) * 84 + sin(t * 1.3 + i) * 5 + shake * 30 * sin(i + t * 6), 84);
    var sy = 56 + mod(rnd(i + 70) * 86 + t * (9 + rnd(i) * 14) - shake * 34 * rnd(i + 2), 86);
    circle(sx, sy, 0.9 + rnd(i + 5) * 1.3, 0xffffff, 0.35 + 0.5 * shake);
  }
  restore();
  ring(k, 99, 45, 0xffffff, 0.75, 1.6);
  arc(k, 99, 38, pi * 1.05, pi * 0.42, 0xffffff, 0.9, 3.5);
  arc(k, 99, 38, pi * 0.12, pi * 0.3, 0xffffff, 0.45, 2);
  circle(k - 25, 76, 3, 0xffffff, 0.9);
  }

  void t_mercury() {
  frame(dark ? 0x4a4e5a : 0x6b7080, dark ? 0x1c1e26 : 0x2c2f3a, 0x0b0c12);
  var e = ease(p);
  save(); clipBox(23, 47, 254, 104, 52);
  blur(22); circle(262, 99, 58, 0x1f7fe0, 0.75 * e); blur(0);
  lg(0, 47, 0, 85, [0xffffff, 0xffffff], [0.09, 0], [0, 1]); box(44, 52, 212, 30, 15, -1, 1);
  restore();
  recess();
  var lead = on ? lerp(75, 225, ease(p / 0.6)) : lerp(75, 225, ease((p - 0.4) / 0.6));
  var tail = on ? lerp(75, 225, ease((p - 0.4) / 0.6)) : lerp(75, 225, ease(p / 0.6));
  var x1 = min(lead, tail);
  var x2 = max(lead, tail);
  var d = x2 - x1;
  var r1 = 44 - d * 0.075 + sin(t * 3) * 0.6;
  var r2 = 44 - d * 0.075 - sin(t * 3) * 0.6;
  var neck = max(12, 40 - d * 0.19);
  blur(9); oval((x1 + x2) / 2, 142, d / 2 + 34, 8, 0x000000, 0.6); blur(0);
  chrome((x1 + x2) / 2, 99, 44);
  if (d > 6) {
    var m = (x1 + x2) / 2;
    neckShape(x1, x2, 99, r1 * 0.82, neck, m);
  }
  circle(x1, 99, r1, -1, 1);
  circle(x2, 99, r2, -1, 1);
  oval(x1 - r1 * 0.28, 99 - r1 * 0.55, r1 * 0.34, r1 * 0.16, 0xffffff, 0.92);
  oval(x2 - r2 * 0.28, 99 - r2 * 0.55, r2 * 0.34, r2 * 0.16, 0xffffff, 0.92);
  if (d > 30) {
    line(x1 + 24, 99 - neck * 0.45, x2 - 24, 99 - neck * 0.45, 0xffffff, 0.65, 3);
    line(x1 + 24, 99 + neck * 0.5, x2 - 24, 99 + neck * 0.5, 0x6fb4ff, 0.55, 2.5);
  }
  arc(x2, 99, r2 - 2, 0 - 0.9, 1.8, 0x6fb4ff, 0.7 * e, 2);
  if (d < 8) { circle(p < 0.5 ? 225 : 75, 99, 2.5, 0xffffff, 0.12); }
  }

  void t_dotmatrix() {
  var day = cl((p - 0.6) / 0.35, 0, 1);
  frame(mix(dark ? 0x34323e : 0x4a4757, 0xffffff, day), mix(0x17161e, 0xd9d6e0, day), mix(0x0d0b12, 0xdedce4, day));
  recess();
  var mid = cl(1 - abs(p - 0.5) * 2.2, 0, 1);
  blur(24); box(23, 47, 254, 104, 52, 0x8a5aa0, 0.4 * mid); blur(0);
  var k = lerp(75, 225, ease(p));
  var glowCol = mix(mix(0x5b7cff, 0xc77dff, cl(p * 2, 0, 1)), 0xffa63d, cl(p * 2 - 1, 0, 1));
  blur(13); ring(k, 99, 45, glowCol, 0.9, 6); blur(0);
  rg(k - 12, 80, 74, [mix(0x3a3748, 0xffffff, day), mix(0x16141e, 0xeeecf4, day)], [1, 1], [0, 1]); circle(k, 99, 45, -1, 1);
  arc(k, 99, 44, pi * 0.15, pi * 0.85, glowCol, 1, 2.2);
  arc(k, 99, 44, pi * 1.15, pi * 0.7, 0xffffff, 0.35, 1.2);
  var from = p < 0.5 ? 0 : 1;
  var f = p < 0.5 ? p * 2 : p * 2 - 1;
  var m = ease((f - 0.2) / 0.6);
  var scatter = sin(cl(f, 0, 1) * pi);
  var dotCol = mix(mix(0xeef2ff, 0xffcf9a, cl(p * 2, 0, 1)), 0x14121a, day);
  for (var i = 0; i < 46; i++) {
    var ax = shapeX(from, i);
    var ay = shapeY(from, i);
    var bx = shapeX(from + 1, i);
    var by = shapeY(from + 1, i);
    var px = k + lerp(ax, bx, m) + (rnd(i) - 0.5) * 30 * scatter + sin(t * 6 + i) * 2 * scatter;
    var py = 99 + lerp(ay, by, m) + (rnd(i + 50) - 0.5) * 30 * scatter + cos(t * 5 + i) * 2 * scatter;
    var tw = 0.85 + 0.15 * sin(t * 4 + i * 1.7);
    circle(px, py, 2.0 - scatter * 0.7, dotCol, tw);
  }
  }

  void t_boulder() {
  frame(0xa9774a, 0x4a2d18, 0x2a170e);
  save(); clipBox(23, 47, 254, 104, 52);
  for (var row = 0; row < 9; row++) {
    for (var c = 0; c < 10; c++) {
      var bx = 16 + c * 30 - (row % 2) * 15;
      box(bx, 47 + row * 12, 28.5, 10.5, 2, mix(0x5a3822, 0x3a2416, rnd(row * 13 + c)), 1);
    }
  }
  box(137, 80, 27, 52, 13, 0x0c0604, 1); rect(135, 112, 31, 4, 0x6b4426, 1);
  for (var i = 0; i < 2; i++) {
    var fx = i == 0 ? 78.0 : 214.0;
    var fl = 1 + 0.2 * sin(t * 13 + i * 3) + 0.1 * sin(t * 23);
    blur(14); circle(fx, 82, 18 * fl, 0xff8a2a, 0.45); blur(0);
    rect(fx - 1.5, 86, 3, 12, 0x3a2010, 1);
    oval(fx, 82, 3.5, 6.5 * fl, 0xffb13d, 1); oval(fx, 84, 1.8, 3.4 * fl, 0xfff0b0, 1);
  }
  rect(23, 138, 254, 16, 0x1c0f08, 1);
  var roll = on ? ease((p - 0.12) / 0.72) : ease((p - 0.1) / 0.6);
  var k = lerp(75, 225, roll);
  blur(8); oval(k, 141, 42, 6, 0x000000, 0.6); blur(0);
  if (on && p > 0.02 && p < 0.86) {
    var mx = lerp(150, 300, ease(p / 0.8));
    mx = max(mx, k + 40);
    explorer(mx, 128, t * 17, 1, 1, p < 0.1 ? 0.0 : 0.35);
  }
  save(); move(k, 96); turn((k - 75) / 46);
  rg(0 - 16, 0 - 18, 78, [0x9a744f, 0x2a1a10], [1, 1], [0, 1]); circle(0, 0, 46, -1, 1);
  for (var i = 0; i < 11; i++) {
    var a = rnd(i) * pi * 2;
    var rr = rnd(i + 30) * 34;
    circle(cos(a) * rr, sin(a) * rr, 2.5 + rnd(i + 11) * 5, 0x000000, 0.26);
    circle(cos(a) * rr - 1, sin(a) * rr - 1.5, 1.5 + rnd(i + 11) * 3, 0xc79a70, 0.13);
  }
  restore();
  ring(k, 96, 45.5, 0x000000, 0.35, 1);
  if (on && roll > 0.05 && roll < 0.99) {
    for (var i = 0; i < 9; i++) { circle(k - 36 - rnd(i) * 44, 138 - rnd(i + 4) * 9, 3 + rnd(i + 2) * 5, 0xa8825c, 0.22 * sin(roll * pi)); }
  }
  if (on && p > 0.86) {
    var h = cl((p - 0.86) / 0.14, 0, 1);
    var hy = lerp(52, 76, h);
    var hx = 236 + sin(h * 9) * 6 * (1 - h);
    box(hx - 11, hy, 22, 4, 2, 0x7a4a24, 1); box(hx - 6, hy - 6, 12, 8, 3, 0x8a5830, 1);
  }
  if (!on) {
    if (p > 0.55) {
      var peek = cl((p - 0.55) / 0.45, 0, 1);
      box(225 - 11, 46, 22, 4, 2, 0x7a4a24, peek);
      explorer(lerp(262, 286, peek), 132, 0, 0, 0, 0 - 1.2);
    } else if (p > 0.04) {
      explorer(k + 52, 130, t * 10, 1, 0, 0 - 0.55);
    } else {
      explorer(150, 128, 0, 1, 1, 0);
    }
  }
  restore();
  recess();
  var scene = on ? 1 : 2;
  for (var i = 0; i < 4; i++) { poly([46 + i * 6, 22, 50 + i * 6, 22, 44 + i * 6, 31, 40 + i * 6, 31], 0xf2ead8, 1); }
  text(on ? 'SCENE 1' : 'SCENE 2', 94, 26.5, 9.5, 0xf2a93b, 1, 1);
  text(on ? 'THE IDOL' : 'THE SEQUEL', 156, 26.5, 9.5, dark ? 0x9a8674 : 0x6e5a48, 1, 0);
  }

  void t_tide() {
  var e = ease(p);
  frame(mix(0xf4f7f9, 0x2c3f66, e), mix(0xbfd2da, 0x0e1a34, e), 0xdcebf0);
  save(); clipBox(23, 47, 254, 104, 52);
  lg(0, 47, 0, 151, [mix(0xe9f3f6, 0x0f1c3c, e), mix(0xcbe3e9, 0x1a2c58, e)], [1, 1], [0, 1]); rect(23, 47, 254, 104, -1, 1);
  var k = lerp(75, 225, ease(p));
  var amp = sin(p * pi) * (on ? 1.0 : 0.85);
  var back = on ? k - 18 : k + 18;
  var pts = [];
  for (var x = 23; x <= 279; x += 4) { push(pts, x); push(pts, waveY(x, t, 101, back, amp)); }
  push(pts, 279); push(pts, 156); push(pts, 23); push(pts, 156);
  lg(0, 90, 0, 151, [mix(0x3aa7b8, 0x1f56b0, e), mix(0x14798e, 0x0b2766, e)], [1, 1], [0, 1]); poly(pts, -1, 1);
  var crest = [];
  for (var x = 23; x <= 279; x += 4) { push(crest, x); push(crest, waveY(x, t, 101, back, amp)); }
  poly2(crest, 0xffffff, 0.75, 1.8);
  for (var i = 0; i < 6; i++) {
    var rx = 40 + i * 42 + sin(t * 0.7 + i) * 6;
    poly([rx, 108, rx + 9, 108, rx - 6, 151, rx - 20, 151], 0xffffff, 0.07);
  }
  for (var j = 0; j < 3; j++) {
    var wl = [];
    for (var x = 23; x <= 279; x += 6) { push(wl, x); push(wl, 130 + j * 7 + sin(x * 0.09 + t * 2 + j * 2) * 2.2); }
    poly2(wl, 0x9fd8ff, 0.2, 1);
  }
  for (var i = 0; i < 9; i++) {
    var by = 148 - mod(t * (10 + rnd(i) * 16) + rnd(i + 3) * 40, 40);
    ring(34 + rnd(i + 12) * 232, by, 1.4 + rnd(i) * 1.8, 0xffffff, 0.45, 0.8);
  }
  if (amp > 0.25) {
    for (var i = 0; i < 16; i++) {
      var sx = back + (rnd(i) - 0.5) * 90;
      var sy = 92 - amp * 40 * rnd(i + 9) + sin(t * 8 + i) * 3;
      circle(sx, sy, 1 + rnd(i + 2) * 2.4, 0xffffff, amp * 0.85);
    }
  }
  var fx = k + sin(t * 1.6) * 8;
  var fy = 112 + sin(t * 2.4) * 3 - amp * 46;
  save(); move(fx, fy); turn(amp * (on ? 0 - 1.0 : 1.0));
  zoom(on ? 1 : (p > 0.05 ? 0 - 1 : 1), 1);
  oval(0, 0, 8, 5.5, 0xff8a2a, 1);
  poly([0 - 6, 0, 0 - 13, 0 - 5, 0 - 13, 5], 0xff6a1a, 1);
  rect(0 - 1, 0 - 4.5, 2.5, 9, 0xffc07a, 1);
  circle(4, 0 - 1.5, 1.3, 0x1a1008, 1);
  restore();
  restore();
  recess();
  rg(k - 16, 78, 82, [0xffffff, 0xffffff], [0.34, 0.07], [0, 1]); circle(k, 99, 45, -1, 1);
  ring(k, 99, 44.5, 0xffffff, 0.8, 1.6);
  oval(k - 17, 74, 11, 6, 0xffffff, 0.92);
  circle(k - 1, 67, 2.8, 0xffffff, 0.8);
  arc(k, 99, 37, pi * 0.12, pi * 0.5, 0xffffff, 0.45, 2.2);
  }

  void t_neon() {
  var e = ease(p);
  var col = mix(0x2f8cff, 0xff2f8e, e);
  blur(26); box(16, 40, 268, 118, 59, col, 0.35); blur(0);
  frame(0x343846, 0x12141c, 0x171922);
  recess();
  var flick = (p > 0.3 && p < 0.7) ? (sin(t * 70) > 0.3 ? 0.55 : 1.0) : 1.0;
  neon(col, flick);
  var onA = cl((p - 0.15) / 0.6, 0, 1);
  var offA = 1 - cl((p - 0.25) / 0.5, 0, 1);
  blur(8); script('on', 93, 97, 40, col, onA * flick); blur(0);
  script('on', 93, 97, 40, mix(0x565a6e, mix(col, 0xffffff, 0.75), onA), max(0.3 * sin(cl(p, 0, 1) * pi), onA) * flick);
  blur(8); script('off', 205, 97, 40, col, offA * flick); blur(0);
  script('off', 205, 97, 40, mix(0x565a6e, mix(col, 0xffffff, 0.75), offA), max(0.3 * sin(cl(p, 0, 1) * pi), offA) * flick);
  var k = lerp(75, 225, easeBack(p));
  circle(k, 99, 33, 0x171922, 0.75);
  tube(k, col, flick);
  for (var i = 0; i < 3; i++) {
    box(94 + i * 52, 49, 7, 13, 2, 0x0a0b10, 1); box(94 + i * 52, 136, 7, 13, 2, 0x0a0b10, 1);
  }
  var spark = cl(1 - abs(p - 0.5) * 6, 0, 1);
  if (spark > 0) {
    blur(6); circle(150, 50, 9, 0xffd9a0, spark); blur(0);
    for (var i = 0; i < 9; i++) {
      var a = pi + rnd(i) * pi;
      var l = 8 + rnd(i + 5) * 22 * spark;
      line(150 + cos(a) * 5, 50 + sin(a) * 5, 150 + cos(a) * l, 50 + sin(a) * l, 0xffd9a0, spark, 1.6);
    }
  }
  }

  void t_arc() {
  frame(0x565a66, 0x1e2028, 0x2a0c0c);
  var charge = cl((p - 0.14) / 0.6, 0, 1);
  var live = cl((p - 0.74) / 0.08, 0, 1);
  var k = p < 0.5 ? lerp(75, 150, ease(p / 0.14)) : lerp(150, 225, ease((p - 0.76) / 0.2));
  var core = on ? mix(0xffb52a, 0x6fe3ff, live) : mix(0xff3a3a, 0x6fe3ff, live);
  var power = on ? charge : charge;
  save(); clipBox(23, 47, 254, 104, 52);
  for (var i = 0; i < 9; i++) {
    var x = 23 + i * 29;
    var open = sin(cl(p, 0, 1) * pi) * 5 + power * 6;
    var lift = open * (i % 2 == 0 ? 1.0 : 0.7);
    lg(x, 47, x + 27, 99, [0xb8302a, 0x5e1210], [1, 1], [0, 1]); box(x, 44 - lift * 0.4, 27, 50, 3, -1, 1);
    lg(x, 104, x + 27, 151, [0xa02822, 0x4a0e0c], [1, 1], [0, 1]); box(x, 104 + lift * 0.4, 27, 50, 3, -1, 1);
    rect(x, 93 - lift * 0.4, 27, 2.5, 0xe0ac48, 1); rect(x, 103 + lift * 0.4, 27, 2.5, 0xe0ac48, 1);
  }
  if (live > 0) {
    blur(10); rect(23, 87, k - 23, 24, 0x3ad0ff, 0.75 * live); blur(0);
    rect(23, 97, k - 23, 4, 0xe6fbff, live);
    for (var i = 0; i < 4; i++) {
      var dx = 30 + mod(t * 70 + i * 48, max(10, k - 70));
      blur(5); circle(dx, 99, 8, 0x8be9ff, live); blur(0); circle(dx, 99, 3.5, 0xffffff, live);
    }
  }
  restore();
  recess();
  boxLine(27, 51, 246, 96, 48, 0xe8c066, 0.9, 1.6);
  for (var i = 0; i < 7; i++) { circle(70 + i * 27, 40.5, 1.6, 0x8a8f9c, 1); circle(70 + i * 27, 157.5, 1.6, 0x8a8f9c, 1); }
  if (charge > 0 && live < 1) {
    for (var s = 0; s < 2; s++) {
      var bolt = [];
      var dir = s == 0 ? 0 - 1 : 1;
      for (var i = 0; i < 9; i++) {
        push(bolt, k + dir * (38 + i * 9));
        push(bolt, 99 + (rnd(floor(t * 22) * 7 + i + s * 40) - 0.5) * 30 * (i == 0 ? 0 : 1));
      }
      blur(3); poly2(bolt, core, charge * (1 - live), 3); blur(0);
      poly2(bolt, 0xfff4d8, charge * (1 - live), 1.1);
    }
    arc(k, 99, 50, 0 - pi / 2, pi * 2 * charge, core, 0.95 * (1 - live), 2.6);
  }
  reactor(k, max(power, live), t * (0.3 + charge * 7), core, p < 0.8 ? t * charge * 5 : 0 - pi / 2);
  var burst = cl(1 - abs(p - 0.8) * 7, 0, 1);
  if (burst > 0) {
    ring(k, 99, 48 + (p - 0.74) * 130, 0xbff2ff, burst, 2);
    for (var i = 0; i < 36; i++) {
      var a = i * pi / 18;
      var r0 = 50 + (p - 0.74) * 90;
      line(k + cos(a) * r0, 99 + sin(a) * r0, k + cos(a) * (r0 + 5 + rnd(i) * 12), 99 + sin(a) * (r0 + 5 + rnd(i) * 12), 0xdff8ff, burst, 1.2);
    }
  }
  var moving = p > 0.02 && p < 0.98;
  if (moving) {
    var pct = floor((on ? charge : 1 - charge) * 100);
    text(join(on ? 'CHARGING  ' : 'POWER DOWN  ', pct), 150, 22, 10, on ? 0xffb860 : 0xff5a4a, 1 - live * 0.6, 1);
  }
  }

  void t_origami() {
  var e = ease(p);
  var paper = 0xc09464;
  var coral = 0xec8f73;
  frame(mix(0xe9d3b4, 0xf4b9a4, e), mix(0xbd9a72, 0xc9745c, e), paper);
  save(); clipBox(23, 47, 254, 104, 52);
  var sweep = 23 + 254 * ease((p - 0.2) / 0.6);
  lg(0, 47, 0, 151, [0xc99d6e, 0xa87c50], [1, 1], [0, 1]); rect(23, 47, 254, 104, -1, 1);
  lg(0, 47, 0, 151, [0xf0a088, 0xd97760], [1, 1], [0, 1]); rect(23, 47, sweep - 23, 104, -1, 1);
  rect(23, 99, 254, 52, 0x000000, 0.06);
  line(23, 99, 277, 99, 0x000000, 0.16, 1); line(150, 47, 150, 151, 0x000000, 0.14, 1); line(151, 47, 151, 151, 0xffffff, 0.2, 1);
  for (var i = 0; i < 90; i++) { rect(23 + rnd(i) * 254, 47 + rnd(i + 100) * 104, 1.2, 1.2, 0xffffff, 0.14); }
  restore();
  recess();
  var fold = cl(p / 0.2, 0, 1);
  var land = cl((p - 0.8) / 0.2, 0, 1);
  if (fold < 1) {
    save(); move(75, 99); zoom(1 - fold * 0.75, 1 + fold * 0.1); turn(fold * 0.5);
    blur(7); circle(3, 7, 44, 0x000000, 0.3); blur(0);
    rg(0 - 12, 0 - 16, 70, [0xf8ecdf, 0xdcc7b0], [1, 1], [0, 1]); circle(0, 0, 45, -1, 1);
    poly([0 - 17, 0 - 9, 0 - 3, 4, 0 - 7, 7], 0x9c4a34, 1);
    poly([0 - 7, 5, 2, 0 - 18, 7, 7, 0, 13], 0x9c4a34, 1);
    poly([2, 0 - 18, 7, 7, 0, 13], 0xc0664a, 1);
    poly([4, 6, 18, 0 - 6, 9, 11], 0xb0583e, 1);
    restore();
  }
  if (fold >= 1 && land < 0.6) {
    var f = cl((p - 0.2) / 0.6, 0, 1);
    var cx = lerp(75, 225, ease(f));
    var cy = 99 - sin(f * pi) * 34;
    var s = (0.85 + sin(f * pi) * 0.55) * (1 - land * 1.5);
    blur(8); oval(cx, 132, 22 * s, 5, 0x000000, 0.25); blur(0);
    crane(cx, cy, s, t * 11, on ? 0xf1e3d0 : 0xee7d60);
  }
  if (land > 0.4) {
    var g = easeBack((land - 0.4) / 0.6);
    save(); move(225, 99); zoom(g, g);
    blur(7); circle(3, 7, 44, 0x000000, 0.3); blur(0);
    rg(0 - 12, 0 - 16, 70, [0xf78b6c, 0xdc5c3e], [1, 1], [0, 1]); circle(0, 0, 45, -1, 1);
    var star = [];
    for (var i = 0; i < 10; i++) {
      var a = 0 - pi / 2 + i * pi / 5;
      var rr = i % 2 == 0 ? 21 : 9;
      push(star, cos(a) * rr); push(star, sin(a) * rr);
    }
    poly(star, 0xf9e6d4, 1);
    for (var i = 0; i < 5; i++) {
      var a = 0 - pi / 2 + i * pi * 2 / 5;
      poly([0, 0, cos(a) * 21, sin(a) * 21, cos(a + pi / 5) * 9, sin(a + pi / 5) * 9], 0xd9a88c, 0.55);
    }
    restore();
  }
  }

  void t_eclipse() {
  frame(dark ? 0x3c404e : 0x565b6e, dark ? 0x14161f : 0x23262f, 0x2a2e55);
  var sx = lerp(75, 225, ease((p - 0.35) / 0.65));
  var meet = ease(p / 0.45);
  var mx = lerp(225, sx, meet) + (1 - ease((p - 0.45) / 0.55)) * 17 * meet;
  var my = 99 - sin(cl(p, 0, 1) * pi) * 8;
  var total = cl((p - 0.82) / 0.16, 0, 1);
  var sunset = sin(cl(p, 0, 1) * pi);
  save(); clipBox(23, 47, 254, 104, 52);
  lg(0, 47, 0, 151, [mix(mix(0x4a5396, 0x15131f, p), 0x2c2350, sunset), mix(mix(0x8f93b8, 0x17151f, p), 0xc9762f, sunset)], [1, 1], [0, 1]); rect(23, 47, 254, 104, -1, 1);
  for (var i = 0; i < 55; i++) {
    var tw = 0.5 + 0.5 * sin(t * 2.5 + i * 3);
    circle(26 + rnd(i) * 248, 50 + rnd(i + 60) * 98, 0.5 + rnd(i + 7) * 0.9, 0xffffff, cl(p * 1.4 - 0.3, 0, 1) * tw);
  }
  if (p < 0.8) {
    for (var i = 0; i < 16; i++) {
      var a = i * pi / 8 + t * 0.12;
      var l = 66 + 22 * rnd(i) + sin(t * 2 + i) * 4;
      poly([sx + cos(a - 0.07) * 40, 99 + sin(a - 0.07) * 40, sx + cos(a) * l, 99 + sin(a) * l, sx + cos(a + 0.07) * 40, 99 + sin(a + 0.07) * 40], 0xfff0d0, 0.2 * (1 - p));
    }
  }
  blur(16); circle(sx, 99, 46, 0xffa030, 0.85 * (1 - total)); blur(0);
  rg(sx - 8, 90, 56, [0xfffbe8, 0xffd35a, 0xff7a12], [1, 1, 1], [0, 0.55, 1]); circle(sx, 99, 40, -1, 1 - total * 0.9);
  restore();
  recess();
  if (total > 0) {
    blur(18); circle(225, 99, 52, 0x9fb4ff, 0.75 * total); blur(0);
    for (var i = 0; i < 72; i++) {
      var a = i * pi / 36;
      var l = 46 + rnd(i) * 11 + sin(t * 3 + i) * 2;
      line(225 + cos(a) * 41, 99 + sin(a) * 41, 225 + cos(a) * l, 99 + sin(a) * l, 0xe8edff, total * (0.35 + 0.5 * rnd(i + 3)), 1.1);
    }
    ring(225, 99, 42, 0xffffff, total, 2);
  }
  var shadow = cl(meet * 1.6, 0, 1);
  var moonCol = mix(0x2c2f42, 0x050308, shadow);
  blur(6); circle(mx + 2, my + 4, 41, 0x000000, 0.45 * (1 - total)); blur(0);
  circle(mx, my, 41, moonCol, 1);
  if (shadow < 1) {
    circle(mx - 13, my - 9, 9, 0x1c1f2e, 1 - shadow); circle(mx + 14, my + 8, 7, 0x1c1f2e, 1 - shadow);
    circle(mx - 4, my + 17, 5, 0x1c1f2e, 1 - shadow); circle(mx + 10, my - 18, 4, 0x1c1f2e, 1 - shadow);
  }
  var diamond = max(cl(1 - abs(p - 0.82) * 11, 0, 1), 0);
  if (diamond > 0) {
    var dx = mx - 30;
    var dy = my - 28;
    blur(9); circle(dx, dy, 12, 0xffffff, diamond); blur(0);
    line(dx - 44 * diamond, dy, dx + 44 * diamond, dy, 0xffffff, diamond, 1.4);
    line(dx, dy - 26 * diamond, dx, dy + 26 * diamond, 0xffffff, diamond, 1.4);
    circle(dx, dy, 4, 0xffffff, diamond);
  }
  }

  void t_blob() {
  var e = ease(p);
  var tone = p < 0.4 ? mix(0xb6a6e2, 0xe9a3c4, p / 0.4) : mix(0xe9a3c4, 0xffb088, (p - 0.4) / 0.5);
  var rim = mix(tone, 0xffffff, 0.62);
  frame(dark ? mix(rim, 0x000000, 0.18) : rim, mix(tone, 0x000000, dark ? 0.22 : 0.02), tone);
  recess();
  var jump = cl((p - 0.62) / 0.34, 0, 1);
  var yawn = sin(cl((p - 0.18) / 0.34, 0, 1) * pi);
  var squat = sin(cl((p - 0.5) / 0.14, 0, 1) * pi);
  var bounce = sin(cl((p - 0.96) / 0.04, 0, 1) * pi);
  var x = lerp(75, 225, ease(jump));
  var hop = sin(jump * pi) * 38;
  var breathe = sin(t * 2.2) * (p < 0.05 ? 0.035 : (p > 0.95 ? 0.02 : 0.0));
  var sx = 1 - 0.16 * yawn + 0.16 * squat + 0.1 * bounce - breathe * 0.6;
  var sy = 1 + 0.34 * yawn - 0.2 * squat - 0.1 * bounce + breathe + 0.12 * sin(jump * pi);
  blur(8); oval(x, 143, 34 * (1 - hop / 90), 6, 0x4a2a60, 0.3); blur(0);
  save(); move(x, 142 - hop); zoom(sx, sy);
  if (yawn > 0.05) {
    for (var s = 0; s < 2; s++) {
      var d = s == 0 ? 0 - 1 : 1;
      line(d * 36, 0 - 40, d * (38 + 20 * yawn), 0 - 42 - 24 * yawn, 0xe6d8e8, 1, 13);
    }
  }
  rg(0 - 14, 0 - 62, 80, [0xffffff, 0xf2e4ee, 0xcdb6d8], [1, 1, 1], [0, 0.55, 1]); oval(0, 0 - 43, 42, 43, -1, 1);
  var ink = 0x3a2038;
  var ey = 0 - 45;
  if (p < 0.08) {
    arc(0 - 15, ey - 3, 7, 0.35, pi - 0.7, ink, 1, 2.6); arc(15, ey - 3, 7, 0.35, pi - 0.7, ink, 1, 2.6);
  } else if (p < 0.2) {
    line(0 - 22, ey, 0 - 9, ey, ink, 1, 3); circle(0 - 14, ey + 2, 3, ink, 1); arc(15, ey - 3, 7, 0.35, pi - 0.7, ink, 1, 2.6);
  } else if (p < 0.5) {
    poly2([0 - 21, ey - 6, 0 - 11, ey, 0 - 21, ey + 6], ink, 1, 3); poly2([21, ey - 6, 11, ey, 21, ey + 6], ink, 1, 3);
    oval(0, ey + 17, 5 + 2 * yawn, 3 + 10 * yawn, 0x5a1f33, 1);
    circle(24, ey - 2 + yawn * 8, 2, 0x8fd0ff, yawn);
  } else if (p < 0.66) {
    line(0 - 21, ey + 2, 0 - 10, ey + 2, ink, 1, 2.8); line(10, ey + 2, 21, ey + 2, ink, 1, 2.8); circle(0, ey + 13, 2.5, ink, 1);
  } else {
    var blink = mod(t, 3.2) < 0.12 ? 0.15 : 1.0;
    oval(0 - 14, ey, 4.6, 6.5 * blink, ink, 1); oval(14, ey, 4.6, 6.5 * blink, ink, 1);
    circle(0 - 15.5, ey - 2.5, 1.6, 0xffffff, blink); circle(12.5, ey - 2.5, 1.6, 0xffffff, blink);
    arc(0, ey + 6, 6, 0.4, pi - 0.8, ink, 1, 2.4);
    blur(3); oval(0 - 25, ey + 11, 8, 4.5, 0xff7a92, 0.7); oval(25, ey + 11, 8, 4.5, 0xff7a92, 0.7); blur(0);
  }
  restore();
  if (p < 0.08) {
    for (var i = 0; i < 3; i++) {
      var f = mod(t * 0.45 + i / 3, 1);
      text('z', 108 + f * 30, 58 - f * 36, 9 + f * 8, dark ? 0xd9ccff : 0x8a74c4, sin(f * pi), 1);
    }
  }
  if (p > 0.95) {
    for (var i = 0; i < 6; i++) {
      var a = rnd(i) * pi + pi;
      var tw = max(0, sin(t * 4 + i * 1.9));
      sparkle(x + cos(a) * (54 + rnd(i + 3) * 18), 92 + sin(a) * (44 + rnd(i + 5) * 14), 5 * tw, 0xfff2b8, tw);
    }
  }
  }

  void draw(String key) {
    switch (key) {
      case 'symbiote':
        t_symbiote();
      case 'snowglobe':
        t_snowglobe();
      case 'mercury':
        t_mercury();
      case 'dotmatrix':
        t_dotmatrix();
      case 'boulder':
        t_boulder();
      case 'tide':
        t_tide();
      case 'neon':
        t_neon();
      case 'arc':
        t_arc();
      case 'origami':
        t_origami();
      case 'eclipse':
        t_eclipse();
      case 'blob':
        t_blob();
    }
  }
}
