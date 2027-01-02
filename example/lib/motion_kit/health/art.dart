// AA FILE tools/gen.py BANAVE CHE (tools/health.src mathi). Hathe na badlo.
// ignore_for_file: non_constant_identifier_names, prefer_final_locals
part of 'health.dart';

class _HealthArt extends Pen {
  String t1 = '', t2 = '', t3 = '';

  int ink() {
  return dark ? 0xf4f4f6 : 0x1b1b1e;
  }

  int soft() {
  return dark ? 0x93949b : 0x84848a;
  }

  int face() {
  return dark ? 0x222328 : 0xeeedeb;
  }

  int rim() {
  return dark ? 0x3b3c44 : 0xffffff;
  }

  double pop(num u) {
  return u <= 0 ? 0.0 : (u >= 1 ? 1.0 : easeBack(u));
  }

  void card(num x, num y, num wd, num ht, num r, num a) {
  blur(9); box(x + 4, y + 10, wd - 8, ht - 4, r, 0x000000, (dark ? 0.5 : 0.14) * a); blur(0);
  lg(0, y, 0, y + ht, [dark ? 0x2a2b31 : 0xf7f6f4, face()], [a, a], [0, 1]);
  box(x, y, wd, ht, r, -1, 1);
  boxLine(x + 1.5, y + 1.5, wd - 3, ht - 3, r - 1.5, rim(), 0.95 * a, 3);
  }

  void disc(num x, num y, num r, num a) {
  blur(3); circle(x, y + 3, r, 0x000000, (dark ? 0.4 : 0.14) * a); blur(0);
  circle(x, y, r, dark ? 0x34353c : 0xfbfbfa, a);
  }

  void tick(num x, num y, num r, num u) {
  var k = pop(u * 2);
  circle(x, y, r * k, 0x1f9655, 1);
  var v = cl(u * 2 - 0.6, 0, 1);
  if (v > 0) {
    var m = min(1, v * 2.2);
    line(x - r * 0.42, y + r * 0.02, x - r * 0.42 + r * 0.3 * m, y + r * 0.02 + r * 0.3 * m, 0xffffff, 1, r * 0.17);
    if (v > 0.45) {
      var n = (v - 0.45) / 0.55;
      line(x - r * 0.12, y + r * 0.32, x - r * 0.12 + r * 0.55 * n, y + r * 0.32 - r * 0.6 * n, 0xffffff, 1, r * 0.17);
    }
  }
  }

  void heart(num x, num y, num r, int col, num a, num fill) {
  var pts = [];
  for (var i = 0; i < 26; i++) {
    var an = i * pi * 2 / 26;
    var sn = sin(an);
    push(pts, x + r * sn * sn * sn);
    push(pts, y - r * (13 * cos(an) - 5 * cos(2 * an) - 2 * cos(3 * an) - cos(4 * an)) / 16);
  }
  if (fill > 0) { poly(pts, col, a); }
  push(pts, pts[0]); push(pts, pts[1]);
  poly2(pts, col, a, 2);
  }

  void message(num y) {
  sans(t3, 120, y, 11, soft(), 1, 0);
  }

  double phase(num period) {
  return mod(t, period);
  }

  double ecg(num u) {
  var v = mod(u, 1.0);
  if (v > 0.16 && v < 0.28) { return 0 - sin((v - 0.16) / 0.12 * pi) * 0.14; }
  if (v >= 0.38 && v < 0.43) { return (v - 0.38) / 0.05 * 0.22; }
  if (v >= 0.43 && v < 0.49) { return lerp(0.22, 0 - 1, (v - 0.43) / 0.06); }
  if (v >= 0.49 && v < 0.55) { return lerp(0 - 1, 0.4, (v - 0.49) / 0.06); }
  if (v >= 0.55 && v < 0.6) { return lerp(0.4, 0, (v - 0.55) / 0.05); }
  if (v > 0.68 && v < 0.86) { return 0 - sin((v - 0.68) / 0.18 * pi) * 0.22; }
  return 0.0;
  }

  void capsule(num x, num y, num ang, num k, num a) {
  save(); move(x, y); turn(ang);
  blur(2); box(0 - 8 * k, 0 - 13 * k, 16 * k, 31 * k, 8 * k, 0x000000, 0.16 * a); blur(0);
  box(0 - 8 * k, 0 - 15 * k, 16 * k, 30 * k, 8 * k, 0xfbfaf8, a);
  save(); clipBox(0 - 8 * k, 0 - 15 * k, 16 * k, 19 * k, 0);
  lg(0 - 8 * k, 0, 8 * k, 0, [0xfb7f3c, 0xee4d12], [a, a], [0, 1]);
  box(0 - 8 * k, 0 - 15 * k, 16 * k, 30 * k, 8 * k, -1, 1);
  restore();
  line(0 - 4 * k, 0 - 9 * k, 0 - 4 * k, 5 * k, 0xffffff, 0.55 * a, 2.4 * k);
  restore();
  }

  void rays(num x, num y, num r, num u, num count) {
  if (u > 0 && u < 1) {
    for (var i = 0; i < count; i++) {
      var an = i * pi * 2 / count + pi / count;
      var r1 = r + ease(u) * 10;
      var r2 = r1 + 9 * sin(u * pi);
      line(x + cos(an) * r1, y + sin(an) * r1, x + cos(an) * r2, y + sin(an) * r2, 0xee5327, 1 - u * u, 2);
    }
  }
  }

  void foot(num x, num y, num side, num a) {
  oval(x, y + 3, 4.6, 10, 0xf4621f, a);
  oval(x, y + 12, 3.4, 4, 0xf4621f, a);
  for (var i = 0; i < 4; i++) { circle(x - side * (3 - i * 2.2), y - 10 - (i == 1 || i == 2 ? 1.4 : 0.0), 1.4, 0xf4621f, a); }
  }

  void knob(num x, num y, num r) {
  blur(3); circle(x, y + 3, r, 0x000000, 0.25); blur(0);
  rg(x - r * 0.35, y - r * 0.4, r * 1.8, [0xffffff, 0xcfccc7], [1, 1], [0, 1]); circle(x, y, r, -1, 1);
  }

  void d_heart() {
  card(28, 40, 184, 148, 22, 1);
  box(39, 51, 162, 94, 11, 0x1e1a1f, 1);
  save(); clipBox(39, 51, 162, 94, 11);
  for (var i = 1; i < 9; i++) { line(39 + i * 19, 51, 39 + i * 19, 145, 0xffffff, 0.05, 1); }
  for (var j = 1; j < 5; j++) { line(39, 51 + j * 19, 201, 51 + j * 19, 0xffffff, 0.05, 1); }
  var head = mod(t * val / 150.0, 1.0);
  for (var k = 0; k < 80; k++) {
    var u1 = head - k / 110;
    var u2 = head - (k + 1) / 110;
    if (u2 < 0) { u1 += 1; u2 += 1; }
    if (u1 >= 1) { u1 -= 1; u2 -= 1; }
    if (u2 >= 0) { line(46 + u1 * 148, 106 + ecg(u1 * 2) * 36, 46 + u2 * 148, 106 + ecg(u2 * 2) * 36, 0xf4621f, 1 - k / 80, 2.2); }
  }
  var hx = 46 + head * 148;
  var hy = 106 + ecg(head * 2) * 36;
  blur(5); circle(hx, hy, 7, 0xf4621f, 0.9); blur(0);
  circle(hx, hy, 3, 0xffffff, 1);
  restore();
  var beat = sin(cl(mod(t * val / 60.0, 1.0) / 0.3, 0, 1) * pi);
  heart(55, 166, 8 * (1 + beat * 0.25), 0xee5327, 1, 1);
  left(str(val), 72, 166, 16, ink(), 1, 1);
  left('BPM', 94, 167, 9, soft(), 1, 1);
  line(150, 166, 174, 166, soft(), 0.35, 4);
  circle(182, 166, 2.6, 0xee5327, 0.4 + 0.6 * beat);
  disc(195, 166, 6, 1);
  message(214);
  }

  void d_pills() {
  var c = phase(7.4);
  var refill = ease((c - 6.6) / 0.5);
  blur(8); oval(120, 190, 88, 6, 0x000000, dark ? 0.5 : 0.18); blur(0);
  card(34, 40, 86, 148, 14, 1);
  var landed = 0;
  for (var i = 0; i < 6; i++) {
    var col = i < 3 ? 1 : 0;
    var row = i % 3;
    var x = 59 + col * 36;
    var y = 72 + row * 42;
    var start = 0.5 + i * 0.85;
    box(x - 13, y - 19, 26, 38, 13, dark ? 0x1a1b1f : 0xdedbd5, 1);
    if (c < start) { capsule(x, y, 0, 1, 1); }
    else {
      poly2([x - 6, y - 1, x - 2, y + 2, x + 2, y - 1, x + 6, y + 2], soft(), 0.7, 1.4);
      if (refill > 0) { capsule(x, y, 0, refill, refill); }
      if (c >= start + 0.7) { landed += 1; }
    }
  }
  var keep = 1 - refill;
  oval(167, 128, 33, 7, dark ? 0x4a4b52 : 0xd9d6d0, 1);
  for (var m = 0; m < landed; m++) { capsule(148 + mod(m * 17, 40), 128 - floor(m / 3) * 4, 1.2 + rnd(m) * 0.8, 0.85, keep); }
  lg(134, 0, 200, 0, [0xffffff, 0xe4e2de], [1, 1], [0, 1]);
  poly([134, 128, 200, 128, 193, 186, 187, 189, 147, 189, 141, 186], -1, 1);
  poly([136.2, 146, 197.8, 146, 196.2, 160, 137.8, 160], 0xf4621f, 1);
  for (var j = 0; j < 6; j++) {
    var start2 = 0.5 + j * 0.85;
    var u = (c - start2) / 0.7;
    if (u > 0 && u < 1) {
      var fx = 59 + (j < 3 ? 36 : 0);
      var fy = 72 + (j % 3) * 42;
      capsule(lerp(fx, 165, u), lerp(fy, 124, u * u) - sin(u * pi) * 44, u * (3.6 + rnd(j)), 1, 1);
    }
  }
  message(214);
  }

  void d_dna() {
  rg(120, 112, 84, [0xf4621f, 0xf4621f], [0.14, 0.0], [0, 1]); circle(120, 112, 84, -1, 1);
  oval(120, 196, 38, 7, rim(), 1);
  for (var i = 0; i < 11; i++) {
    var ph = t * 2.1 + i * 0.56;
    var y = 40 + i * 13.6;
    var dx = sin(ph) * 47;
    var z = cos(ph);
    var swap = (i + 2) % 12 < 6;
    var ca = swap ? 0xf4621f : ink();
    var cb = swap ? ink() : 0xf4621f;
    line(120 - dx, y, 120 + dx, y, soft(), 0.4, 2);
    if (z > 0) {
      circle(120 - dx, y, 5 - z * 2, cb, 0.75 - z * 0.25);
      circle(120 + dx, y, 5 + z * 2.6, ca, 1);
    } else {
      circle(120 + dx, y, 5 + z * 2, ca, 0.75 + z * 0.25);
      circle(120 - dx, y, 5 - z * 2.6, cb, 1);
    }
  }
  message(218);
  }

  void d_syringe() {
  var c = phase(3.8);
  var f = p >= 0 ? p : (c < 1.7 ? ease(c / 1.5) : 1 - ease((c - 2.2) / 1.0));
  blur(8); oval(120, 190, 78, 6, 0x000000, dark ? 0.5 : 0.16); blur(0);
  save(); move(124, 112); turn(0 - 0.52); move(0, sin(t * 2) * 1.5);
  var stop = 46 - 84 * f - 8;
  var end = stop - 64;
  line(stop, 0, end, 0, dark ? 0x9a9ba2 : 0xd8d6d2, 1, 7);
  box(end - 5, 0 - 16, 8, 32, 4, 0xf4621f, 1);
  box(0 - 52, 0 - 15, 100, 30, 7, dark ? 0x2b2d34 : 0xfbfaf8, 0.92);
  boxLine(0 - 52, 0 - 15, 100, 30, 7, dark ? 0x5a5c66 : 0xd4d2ce, 1, 1.4);
  if (f > 0.01) {
    lg(0, 0 - 11, 0, 11, [0xfb8a45, 0xec4a10], [1, 1], [0, 1]);
    box(46 - 84 * f, 0 - 11, 84 * f, 22, 3, -1, 1);
    line(49 - 84 * f, 0 - 6, 42, 0 - 6, 0xffffff, 0.45 * cl(f * 4, 0, 1), 2.4);
  }
  box(stop, 0 - 12, 8, 24, 2.5, 0x1d1b1f, 1);
  for (var i = 0; i < 12; i++) { line(0 - 40 + i * 7, 0 - 15, 0 - 40 + i * 7, i % 3 == 0 ? 0 - 7 : 0 - 10, soft(), 0.8, 1); }
  box(0 - 58, 0 - 24, 8, 48, 4, dark ? 0xe9e9ec : 0xffffff, 1);
  poly([48, 0 - 10, 58, 0 - 4, 58, 4, 48, 10], dark ? 0xd0d1d6 : 0xe4e2de, 1);
  line(58, 0, 100, 0, 0x9a9ca4, 1, 2);
  var drop = (c - 2.4) / 0.9;
  if (p < 0 && drop > 0 && drop < 1) { circle(103 + drop * 5, drop * drop * 26, 3.4 * (1 - drop * 0.4), 0xf4621f, 1 - drop); }
  restore();
  message(214);
  }

  void d_thermo() {
  var c = phase(4.4);
  var f = p >= 0 ? p : (c < 3 ? ease(c / 1.8) : 1 - ease((c - 3) / 1.1));
  blur(9); oval(112, 188, 30, 7, 0x000000, dark ? 0.55 : 0.18); blur(0);
  card(100, 30, 40, 156, 20, 1);
  var top = 158 - 108 * max(0.04, f);
  rg(118, 164, 30, [0xf4621f, 0xf4621f], [0.35 * f, 0.0], [0, 1]); circle(118, 164, 30, -1, 1);
  box(113, 42, 10, 120, 5, dark ? 0x17181c : 0xe8e6e2, 1);
  lg(113, 0, 123, 0, [0xfb8a45, 0xec4a10], [1, 1], [0, 1]);
  box(114.5, top, 7, 164 - top, 3.5, -1, 1);
  rg(114, 160, 22, [0xfb8a45, 0xec4a10], [1, 1], [0, 1]); circle(118, 165, 13, -1, 1);
  for (var i = 0; i < 13; i++) { line(i % 5 == 0 ? 127 : 130, 48 + i * 8, 136, 48 + i * 8, i % 5 == 0 ? ink() : soft(), i % 5 == 0 ? 0.9 : 0.6, 1.4); }
  var show = p >= 0 ? cl((p - 0.96) * 25, 0, 1) : cl((c - 1.8) / 0.4, 0, 1) * (1 - cl((c - 2.9) / 0.2, 0, 1));
  if (show > 0) {
    var k = pop(show);
    save(); move(178, 62); zoom(k, k);
    box(0 - 24, 0 - 13, 52, 26, 13, dark ? 0xf1f1f3 : 0x1d1b1e, 1);
    poly([0 - 23, 0 - 5, 0 - 31, 0, 0 - 23, 5], dark ? 0xf1f1f3 : 0x1d1b1e, 1);
    sans(t1, 2, 0, 12, dark ? 0x1d1b1e : 0xffffff, 1, 1);
    restore();
    rays(180, 62, 34, p >= 0 ? 0.0 : (c - 1.9) / 0.8, 7);
  }
  message(214);
  }

  void d_doctor() {
  card(62, 16, 116, 180, 20, 1);
  box(108, 22, 24, 4, 2, soft(), 0.35);
  for (var i = 0; i < 3; i++) {
    var v = mod(t * 0.55 + i / 3, 1.0);
    ring(120, 76, 31 + v * 24, 0xf4621f, 0.55 * (1 - v), 1.4);
  }
  circle(120, 76, 31, 0xfdd9c1, 1);
  save(); clipCircle(120, 76, 31);
  var nod = sin(t * 1.6) * 1.2;
  oval(120, 113, 28, 24, 0xfbfaf8, 1);
  poly([111, 90, 129, 90, 120, 104], 0xe2e0dc, 1);
  curve(108, 91, 108, 104, 112, 108, 114, 112, 0xee5327, 1, 2.4);
  curve(132, 91, 132, 104, 128, 108, 126, 112, 0xee5327, 1, 2.4);
  box(115, 82 + nod, 10, 11, 4, 0xe29a72, 1);
  oval(120, 72 + nod, 13, 15, 0xedab82, 1);
  smooth([106, 68 + nod, 108, 57 + nod, 120, 53 + nod, 134, 56 + nod, 134, 68 + nod, 128, 63 + nod, 116, 64 + nod, 108, 63 + nod], 0x231d1c, 1);
  circle(115, 73 + nod, 1.3, 0x231d1c, mod(t, 3.2) > 3.05 ? 0.15 : 1.0);
  circle(125, 73 + nod, 1.3, 0x231d1c, mod(t, 3.2) > 3.05 ? 0.15 : 1.0);
  restore();
  sans(t1, 120, 124, 12.5, ink(), 1, 1);
  sans(t2, 120, 140, 9.5, soft(), 1, 0);
  for (var d = 0; d < 3; d++) { circle(112 + d * 8, 154, 2.2, 0xf4621f, 0.25 + 0.75 * (floor(mod(t * 2.5, 3.0)) == d ? 1 : 0)); }
  var beat = 0.5 + 0.5 * sin(t * 4);
  blur(8); circle(120, 173, 16 + beat * 4, 0xf4621f, 0.45); blur(0);
  rg(116, 168, 24, [0xfb8a45, 0xec4a10], [1, 1], [0, 1]); circle(120, 173, 14, -1, 1);
  box(113, 168.5, 10, 9, 2, 0xffffff, 1); poly([123.5, 171, 128, 168.5, 128, 177.5, 123.5, 175], 0xffffff, 1);
  message(214);
  }

  void d_centrifuge() {
  blur(9); oval(120, 184, 62, 7, 0x000000, dark ? 0.5 : 0.16); blur(0);
  card(46, 34, 148, 148, 40, 1);
  circle(120, 108, 58, 0x1d1b1e, 1);
  ring(120, 108, 58, dark ? 0x55565e : 0x1d1b1e, 1, 1);
  circle(120, 108, 50, dark ? 0x2c2d33 : 0xe6e2dc, 1);
  var angle = t * 5.5 - cos(t * 1.25) * 4.4;
  var speed = 5.5 + 5.5 * sin(t * 1.25);
  var smear = cl((speed - 5) / 6, 0, 1);
  for (var i = 0; i < 6; i++) {
    var an = angle + i * pi / 3;
    if (smear > 0) { arc(120, 108, 39, an - smear * 0.75, smear * 0.75, 0xf4621f, 0.38 * smear, 10); }
    save(); move(120, 108); turn(an);
    line(8, 0, 30, 0, 0xffffff, 0.9, 9);
    box(16, 0 - 5, 17, 10, 4, 0xfb8a45, 1);
    rg(38, 0 - 3, 14, [0xfb8a45, 0xec4a10], [1, 1], [0, 1]); circle(41, 0, 7, -1, 1);
    restore();
  }
  knob(120, 108, 13);
  circle(176, 52, 3.4, 0xf4621f, 0.35 + 0.65 * abs(sin(t * (1 + speed * 0.4))));
  message(214);
  }

  void d_cross() {
  blur(9); oval(120, 184, 58, 7, 0x000000, dark ? 0.5 : 0.16); blur(0);
  card(52, 40, 136, 136, 34, 1);
  lg(0, 52, 0, 164, [dark ? 0x17181c : 0xe3e0da, dark ? 0x26272d : 0xfbfaf8], [1, 1], [0, 1]);
  box(64, 52, 112, 112, 22, -1, 1);
  var c = phase(2.8);
  var join = ease((c - 0.5) / 0.6) * (1 - ease((c - 2.0) / 0.55));
  var turnBy = ease((c - 0.4) / 0.75) * pi / 2;
  var d = lerp(36, 28, join);
  var glow = cl((c - 1.05) / 0.25, 0, 1) * (1 - cl((c - 1.8) / 0.3, 0, 1));
  if (glow > 0) { rg(120, 108, 62, [0xf4621f, 0xf4621f], [0.45 * glow, 0.0], [0, 1]); circle(120, 108, 62, -1, 1); }
  save(); move(120, 108); turn(turnBy);
  for (var i = 0; i < 4; i++) {
    var an = i * pi / 2;
    var x = cos(an) * d;
    var y = sin(an) * d;
    lg(x - 14, y - 14, x + 14, y + 14, [0xfb8a45, 0xec4a10], [1, 1], [0, 1]);
    box(x - 14, y - 14, 28, 28, lerp(8, 5, join), -1, 1);
  }
  if (join > 0.5) { box(0 - 15, 0 - 15, 30, 30, 2, 0xf4621f, cl(join * 2 - 1, 0, 1)); }
  restore();
  rays(120, 108, 70, (c - 1.1) / 0.6, 8);
  message(214);
  }

  void d_breathe() {
  var b = p >= 0 ? p : 0.5 - 0.5 * cos(t * 1.15);
  blur(10); oval(120, 188, 60, 7, 0x000000, dark ? 0.45 : 0.13); blur(0);
  card(44, 34, 152, 152, 76, 1);
  lg(0, 44, 0, 176, [dark ? 0x1a1b1f : 0xe6e3de, dark ? 0x27282e : 0xfcfbf9], [1, 1], [0, 1]);
  circle(120, 110, 66, -1, 1);
  ring(120, 110, 25 + 36 * b, 0xf4621f, 0.35, 1.2);
  for (var i = 0; i < 6; i++) {
    var an = i * pi / 3 + t * 0.25 + b * 0.9 - pi / 2;
    circle(120 + cos(an) * (7 + 20 * b), 110 + sin(an) * (7 + 20 * b), 13 + 13 * b, 0xf4792f, 0.4);
  }
  circle(120, 110, 7 + 2 * b, 0xffffff, 1);
  var rising = sin(t * 1.15) >= 0;
  sans(t3 != '' ? t3 : (rising ? 'Breathe in' : 'Breathe out'), 120, 214, 12, soft(), 1, 0);
  }

  void d_watch() {
  var c = phase(4.2);
  var f = p >= 0 ? p : ease((c - 0.3) / 2.5);
  var strap = dark ? 0x3b3a3d : 0xdcd6cf;
  blur(9); oval(126, 188, 44, 8, 0x000000, dark ? 0.5 : 0.14); blur(0);
  box(98, 8, 44, 62, 8, strap, 1); box(98, 150, 44, 54, 8, strap, 1);
  circle(120, 194, 2.4, soft(), 0.7);
  box(164, 84, 8, 24, 4, 0xf4621f, 1); box(164, 116, 6, 16, 3, soft(), 0.6);
  card(72, 52, 96, 112, 30, 1);
  box(81, 61, 78, 94, 22, 0x1e1b20, 1);
  ring(120, 108, 28, 0xffffff, 0.1, 6);
  var start = 0 - pi / 2;
  if (f > 0.005) {
    lg(120, 80, 120, 136, [0xfb9a55, 0xec4a10], [1, 1], [0, 1]);
    arc(120, 108, 28, start, pi * 2 * min(f, 0.999), -1, 1, 6);
    circle(120 + cos(start + pi * 2 * f) * 28, 108 + sin(start + pi * 2 * f) * 28, 2.6, 0xffffff, 1);
  }
  var full = f >= 0.995;
  if (!full) {
    var step = floor(mod(t * 2.4, 2.0));
    foot(114, 104, 0 - 1, step == 0 ? 1.0 : 0.4);
    foot(127, 106, 1, step == 1 ? 1.0 : 0.4);
  } else {
    tick(120, 108, 14, p >= 0 ? 1.0 : cl((c - 2.9) / 0.6, 0, 1));
  }
  rays(120, 108, 30, p >= 0 ? 0.0 : (c - 2.8) / 0.7, 8);
  message(220);
  }

  void draw(String key) {
    switch (key) {
      case 'heart':
        d_heart();
      case 'pills':
        d_pills();
      case 'dna':
        d_dna();
      case 'syringe':
        d_syringe();
      case 'thermo':
        d_thermo();
      case 'doctor':
        d_doctor();
      case 'centrifuge':
        d_centrifuge();
      case 'cross':
        d_cross();
      case 'breathe':
        d_breathe();
      case 'watch':
        d_watch();
    }
  }
}
