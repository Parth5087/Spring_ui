// AA FILE tools/gen.py BANAVE CHE (tools/classic.src mathi). Hathe na badlo.
// ignore_for_file: non_constant_identifier_names, prefer_final_locals
part of 'classic.dart';

class _Art extends Pen {
  int hiCol() {
  return dark ? 0xe9e9ec : 0x1c1e27;
  }

  int onHi() {
  return dark ? 0x111113 : 0xffffff;
  }

  int inkCol() {
  return dark ? 0xf4f4f6 : 0x14161c;
  }

  int mutedCol() {
  return dark ? 0x8b8b90 : 0x6d707a;
  }

  int trackCol() {
  return dark ? 0x252527 : 0xe4e5ea;
  }

  int edgeCol() {
  return dark ? 0x404043 : 0xc6c8d1;
  }

  void shell(num x, num y, num wd, num ht, num r) {
  blur(5); box(x + 2, y + 5, wd - 4, ht - 2, r, 0x000000, dark ? 0.35 : 0.1); blur(0);
  box(x, y, wd, ht, r, trackCol(), 1);
  boxLine(x + 0.5, y + 0.5, wd - 1, ht - 1, r, edgeCol(), 0.9, 1);
  }

  void raised(num x, num y, num wd, num ht, num r, num a) {
  blur(4); box(x + 1, y + 3, wd - 2, ht, r, 0x000000, (dark ? 0.55 : 0.28) * a); blur(0);
  lg(0, y, 0, y + ht, [dark ? 0xffffff : 0x3b3e4a, dark ? 0xc9c9ce : 0x15171e], [a, a], [0, 1]);
  box(x, y, wd, ht, r, -1, 1);
  }

  void knob(num x, num y, num r, int top, int bot) {
  blur(4); circle(x, y + 4, r, 0x000000, 0.4); blur(0);
  rg(x - r * 0.35, y - r * 0.4, r * 2, [top, bot], [1, 1], [0, 1]); circle(x, y, r, -1, 1);
  ring(x, y, r - 0.5, 0xffffff, 0.35, 1);
  }

  void caption(String s, num x, num y) {
  sans(s, x, y, 9, mutedCol(), 1, 1);
  }

  void icon(int kind, num x, num y, int col, num a) {
  if (kind == 0) {
    for (var i = 0; i < 4; i++) { boxLine(x - 8 + (i % 2) * 10, y - 8 + floor(i / 2) * 10, 6.5, 6.5, 1.5, col, a, 1.6); }
  }
  if (kind == 1) {
    poly2([x - 9, y - 6, x - 3, y - 6, x - 1, y - 3, x + 9, y - 3, x + 9, y + 7, x - 9, y + 7, x - 9, y - 6], col, a, 1.6);
  }
  if (kind == 2) {
    line(x - 6, y + 7, x - 6, y + 2, col, a, 2.6); line(x, y + 7, x, y - 3, col, a, 2.6); line(x + 6, y + 7, x + 6, y - 8, col, a, 2.6);
  }
  if (kind == 3) { ring(x, y, 8, col, a, 1.6); circle(x, y, 2.5, col, a); }
  if (kind == 4) {
    for (var i = 0; i < 3; i++) { circle(x - 8, y - 6 + i * 6, 1.4, col, a); line(x - 3, y - 6 + i * 6, x + 9, y - 6 + i * 6, col, a, 1.7); }
  }
  }

  void title(String s, String sub) {
  sans(s, 100, 14, 9, mutedCol(), 1, 1);
  sans(sub, 100, 156, 9.5, mutedCol(), 1, 0);
  }

  void number(num x, num y, num size, int col) {
  var r = ease(np);
  save(); clipBox(x - 40, y - size * 0.72, 80, size * 1.44, 0);
  if (np < 1) { sans(str(old), x, y - dir * r * size, size, col, 1 - r, 1); }
  sans(str(val), x, y + dir * (1 - easeBack(np)) * size, size, col, r, 1);
  restore();
  }

  String join2(num a, String b) => '$a$b';

  void d_elastic() {
  var q = on ? p : 1 - p;
  var lead = easeBack(q / 0.72);
  var tail = ease((q - 0.08) / 0.8);
  var from = on ? 65.0 : 135.0;
  var span = on ? 70.0 : 0 - 70.0;
  var a = from + span * lead;
  var b = from + span * tail;
  var left = min(a, b);
  var right = max(a, b);
  var f = ease(p);
  shell(38, 14, 124, 54, 27);
  box(38, 14, 124, 54, 27, dark ? 0xd6d6d8 : 0x23252f, f);
  var squash = min(5, (right - left) * 0.09);
  blur(4); box(left - 21, 24 + squash, right - left + 42, 42 - squash * 2, 21, 0x000000, 0.45); blur(0);
  lg(0, 20 + squash, 0, 62 - squash, [0xffffff, 0xc4c4c9], [1, 1], [0, 1]);
  box(left - 21, 20 + squash, right - left + 42, 42 - squash * 2, 21, -1, 1);
  caption(on ? 'ON' : 'OFF', 100, 86);
  }

  void d_morph() {
  var q = on ? p : 1 - p;
  var from = on ? 58.0 : 142.0;
  var to = on ? 142.0 : 58.0;
  var a = lerp(from, to, easeBack(q / 0.68));
  var b = lerp(from, to, ease((q - 0.14) / 0.72));
  var far = abs(a - b);
  var rb = 18 - min(4, far * 0.06);
  var body = dark ? 0xf4f4f6 : 0x1c1e27;
  shell(32, 15, 136, 52, 26);
  if (far > 1) {
    lg(0, 23, 0, 59, [body, body], [1, 1], [0, 1]);
    neckShape(min(a, b), max(a, b), 41, 15, max(3, 16 - far * 0.19), (a + b) / 2);
    circle(b, 41, rb, body, 1);
  }
  circle(a, 41, 18, body, 1);
  circle(a, 41, 5 + sin(p * pi) * 1.5, trackCol(), 1);
  caption(on ? 'ACTIVE' : 'IDLE', 100, 86);
  }

  void d_daynight() {
  var e = ease(p);
  var sky = mix(dark ? 0xb4b4b9 : 0xaed4f4, 0x1d2132, e);
  blur(5); box(32, 14, 136, 62, 31, 0x000000, dark ? 0.35 : 0.14); blur(0);
  box(30, 9, 140, 62, 31, sky, 1);
  boxLine(30.5, 9.5, 139, 61, 31, mix(0xc6c8d1, 0x3a3f55, e), 1, 1);
  save(); clipBox(30, 9, 140, 62, 31);
  for (var i = 0; i < 7; i++) {
    var sx = 40 + rnd(i) * 66;
    var sy = 17 + rnd(i + 20) * 44;
    circle(sx, sy + (1 - e) * 26, 0.8 + rnd(i + 5), 0xffffff, e * (0.45 + 0.55 * abs(sin(t * 1.7 + i))));
  }
  var drift = sin(t * 0.8) * 3;
  for (var j = 0; j < 3; j++) {
    circle(112 + j * 17 + drift, 74 - (j % 2) * 7 + e * 30, 14 - j, 0xffffff, 0.8 * (1 - e));
  }
  restore();
  var x = lerp(61, 139, easeBack(p));
  ring(x, 40, 31, 0xffffff, 0.1 * sin(p * pi), 6);
  knob(x, 40, 25, 0xffffff, 0xd4d4db);
  save(); move(x, 40); turn(e * pi * 2);
  circle(0, 0, 10, 0x1d2132, e); circle(5, 0 - 4, 8.5, 0xebebf0, e);
  ring(0, 0, 5.5, 0x23252f, 1 - e, 2);
  for (var k = 0; k < 8; k++) {
    var an = k * pi / 4;
    line(cos(an) * 9, sin(an) * 9, cos(an) * 12, sin(an) * 12, 0x23252f, 1 - e, 1.8);
  }
  restore();
  caption(on ? 'DARK MODE' : 'LIGHT MODE', 100, 87);
  }

  void d_rocker() {
  var q = ease(p);
  blur(6); box(30, 14, 140, 72, 13, 0x000000, dark ? 0.45 : 0.16); blur(0);
  box(28, 8, 144, 72, 12, dark ? 0x0b0b0c : 0xb9bbc6, 1);
  boxLine(28.5, 8.5, 143, 71, 12, edgeCol(), 1, 1);
  for (var i = 0; i < 2; i++) {
    var lift = i == 0 ? 1 - q : q;
    var x = 36 + i * 66;
    var y = 22 - lift * 8;
    var ins = (1 - lift) * 2.5;
    box(x, y + 7, 62, 50, 7, dark ? 0x202022 : 0x9a9daa, 1);
    lg(0, y, 0, y + 49, [mix(dark ? 0x2b2b2d : 0xd6d8df, dark ? 0xc6c6ca : 0xffffff, lift), mix(dark ? 0x333336 : 0xe8e9ee, dark ? 0x67676b : 0xd3d6de, lift)], [1, 1], [0, 1]);
    poly([x + ins + 4, y, x + 58 - ins, y, x + 62, y + 45, x + 58, y + 49, x + 4, y + 49, x, y + 45], -1, 1);
    line(x + ins + 6, y + 1, x + 56 - ins, y + 1, 0xffffff, 0.15 + 0.6 * lift, 1.2);
    var mc = dark ? mix(0x8b8b90, 0xffffff, lift) : mix(0x8b8e99, 0x14161c, lift);
    if (i == 0) { ring(x + 31, y + 25, 7, mc, 1, 1.7); }
    if (i == 1) { line(x + 31, y + 17, x + 31, y + 33, mc, 1, 2); }
  }
  }

  void d_view() {
  var q = on ? p : 1 - p;
  var fast = ease(q / 0.65);
  var slow = ease((q - 0.3) / 0.7);
  var from = on ? 33.0 : 101.0;
  var span = on ? 68.0 : 0 - 68.0;
  var a = from + span * fast;
  var b = from + span * slow;
  var left = min(a, b);
  var wd = max(a, b) + 66 - left;
  shell(30, 12, 140, 58, 12);
  icon(0, 66, 41, mutedCol(), 1); icon(4, 134, 41, mutedCol(), 1);
  raised(left, 16, wd, 50, 9, 1);
  save(); clipBox(left, 16, wd, 50, 9);
  icon(0, 66, 41, onHi(), 1); icon(4, 134, 41, onHi(), 1);
  restore();
  caption(on ? 'LIST VIEW' : 'GRID VIEW', 100, 86);
  }

  void d_lock() {
  var q = ease(p);
  var press = sin(p * pi);
  shell(28, 12, 144, 60, 14);
  save(); move(58, 42); zoom(1 - press * 0.12, 1 - press * 0.12);
  blur(4); box(0 - 23, 0 - 20, 46, 46, 11, 0x000000, 0.4); blur(0);
  lg(0, 0 - 23, 0, 23, [mix(dark ? 0x454548 : 0xffffff, dark ? 0xffffff : 0x3b3e4a, q), mix(dark ? 0x2a2a2c : 0xd5d7df, dark ? 0xc6c6cb : 0x15171e, q)], [1, 1], [0, 1]);
  box(0 - 23, 0 - 23, 46, 46, 11, -1, 1);
  var col = mix(inkCol(), onHi(), q);
  var lift = (1 - easeBack(p)) * 6;
  arc(0, 0 - 5 - lift, 6.5, pi, pi, col, 1, 2.4);
  line(6.5, 0 - 5 - lift, 6.5, 0, col, 1, 2.4);
  line(0 - 6.5, 0 - 5 - lift, 0 - 6.5, 0 - lift * 1.4, col, 1, 2.4);
  boxLine(0 - 10, 0, 20, 14, 3.5, col, 1, 2.2);
  circle(0, 6, 1.8, col, 1); line(0, 6, 0, 9.5, col, 1, 1.8);
  restore();
  var up = (1 - q) * 10;
  sans('Locked', 124, 35 + up, 13, inkCol(), ease(q * 2 - 1), 1);
  sans('Secure', 124, 51 + up, 9, mutedCol(), ease(q * 2 - 1), 0);
  sans('Unlocked', 124, 35 - q * 10, 13, inkCol(), ease(1 - q * 2), 1);
  sans('Access open', 124, 51 - q * 10, 9, mutedCol(), ease(1 - q * 2), 0);
  }

  void d_sound() {
  var q = ease(p);
  shell(25, 12, 150, 58, 29);
  var press = 1 - sin(p * pi) * 0.14;
  ring(54, 41, 24 + 14 * ease(p), inkCol(), on ? 0.35 * (1 - p) : 0.0, 1.5);
  knob(54, 41, 23 * press, mix(dark ? 0x454548 : 0xffffff, dark ? 0xffffff : 0x3b3e4a, q), mix(dark ? 0x2a2a2c : 0xd5d7df, dark ? 0xc6c6cb : 0x15171e, q));
  var col = mix(inkCol(), onHi(), q);
  poly([43, 37, 48, 37, 55, 31, 55, 51, 48, 45, 43, 45], col, 1);
  arc(55, 41, 5 + q * 1, 0 - 0.85, 1.7, col, q, 1.8);
  arc(55, 41, 9.5 + q * 1, 0 - 0.85, 1.7, col, ease(p * 2 - 1), 1.8);
  line(59, 37, 67, 45, col, 1 - q, 1.8); line(67, 37, 59, 45, col, 1 - q, 1.8);
  for (var i = 0; i < 13; i++) {
    var wave = abs(sin(t * 7 + i * 0.9) * 0.6 + sin(t * 3.1 + i * 2.3) * 0.4);
    var grow = ease(p * 2.2 - i * 0.08);
    var h = 0.4 + grow * (4 + 20 * wave * (1 - abs(i - 6) * 0.07));
    line(88 + i * 6, 41 - h / 2, 88 + i * 6, 41 + h / 2, mix(mutedCol(), inkCol(), grow), 1, 2.6);
  }
  caption(on ? 'SOUND ON' : 'MUTED', 100, 86);
  }

  void d_power() {
  var q = ease(p);
  blur(7); circle(82, 52, 39, 0x000000, dark ? 0.5 : 0.18); blur(0);
  circle(82, 46, 41, dark ? 0x0c0c0d : 0xd6d8e0, 1);
  ring(82, 46, 40.5, edgeCol(), 1, 1);
  knob(82, 46, 27, dark ? 0x4a4a4e : 0xffffff, dark ? 0x1f1f21 : 0xd3d5de);
  ring(82, 46, 22, dark ? 0x000000 : 0xaeb1bd, 0.3, 1.2);
  var start = pi * 0.8;
  var sweep = 0.02 + pi * 1.5 * q;
  blur(4); arc(82, 46, 34, start, sweep, inkCol(), 0.55 * q, 4); blur(0);
  arc(82, 46, 34, start, sweep, inkCol(), 0.95, 2.4);
  circle(82 + cos(start + sweep) * 34, 46 + sin(start + sweep) * 34, 3.4, inkCol(), 1);
  ring(82, 46, 41 + 14 * p, inkCol(), on ? 0.3 * (1 - p) : 0.0, 1.5);
  var col = mix(mutedCol(), inkCol(), q);
  arc(82, 46, 10, 0 - pi / 2 + 0.65, pi * 2 - 1.3, col, 1, 2.4);
  line(82, 33, 82, 44, col, 1, 2.4);
  sans(on ? 'ON' : 'OFF', 144, 46, 10, mix(mutedCol(), inkCol(), q), 1, 1);
  }

  void d_underline() {
  line(20, 52, 320, 52, edgeCol(), 0.8, 1);
  for (var i = 0; i < 3; i++) {
    var s = i == 0 ? 'Overview' : (i == 1 ? 'Projects' : 'Settings');
    sans(s, 70 + i * 100, 34, 14, mix(mutedCol(), inkCol(), w[i]), 1, 1);
  }
  var a = 46 + 100 * xl;
  var b = 46 + 100 * (xr - 1) + 48;
  blur(4); box(a, 49.5, b - a, 4, 2, inkCol(), 0.45); blur(0);
  box(a, 50.5, b - a, 3, 1.5, inkCol(), 1);
  }

  void d_pill() {
  shell(10, 12, 320, 48, 24);
  for (var i = 0; i < 3; i++) {
    var s = i == 0 ? 'Overview' : (i == 1 ? 'Activity' : 'Reports');
    sans(s, 66 + i * 104, 36, 13.5, mutedCol(), 1, 1);
  }
  var a = 14 + 104 * xl;
  var wd = 104 * (xr - xl);
  var thin = min(5, abs(xr - xl - 1) * 7);
  raised(a, 16 + thin, wd, 40 - thin * 2, 20, 1);
  save(); clipBox(a, 16 + thin, wd, 40 - thin * 2, 20);
  for (var j = 0; j < 3; j++) {
    var s2 = j == 0 ? 'Overview' : (j == 1 ? 'Activity' : 'Reports');
    sans(s2, 66 + j * 104, 36, 13.5, onHi(), 1, 1);
  }
  restore();
  }

  void d_elasticTabs() {
  shell(16, 13, 308, 46, 9);
  var a = 20 + 100 * xl;
  var wd = 100 * (xr - xl);
  blur(4); box(a + 1, 20, wd - 2, 38, 7, 0x000000, dark ? 0.4 : 0.14); blur(0);
  box(a, 17, wd, 38, 7, dark ? 0x3b3b3f : 0xffffff, 1);
  boxLine(a + 0.5, 17.5, wd - 1, 37, 7, 0xffffff, dark ? 0.08 : 0.9, 1);
  for (var i = 0; i < 3; i++) {
    var s = i == 0 ? 'Design' : (i == 1 ? 'Prototype' : 'Inspect');
    sans(s, 70 + i * 100, 36, 13.5, mix(mutedCol(), inkCol(), w[i]), 1, 1);
  }
  }

  void d_segmented() {
  shell(36, 14, 268, 44, 11);
  var a = 40 + 86.67 * xl;
  var wd = 86.67 * (xr - xl);
  blur(4); box(a + 1, 21, wd - 2, 36, 8, 0x000000, dark ? 0.45 : 0.16); blur(0);
  lg(0, 18, 0, 54, [dark ? 0x58585d : 0xffffff, dark ? 0x3e3e42 : 0xf4f5f8], [1, 1], [0, 1]);
  box(a, 18, wd, 36, 8, -1, 1);
  for (var i = 0; i < 2; i++) { line(126.67 + i * 86.67, 27, 126.67 + i * 86.67, 45, edgeCol(), cl(abs(xl - i - 0.5) - 0.5, 0, 1), 1); }
  for (var j = 0; j < 3; j++) {
    var s = j == 0 ? 'Day' : (j == 1 ? 'Week' : 'Month');
    sans(s, 83.33 + j * 86.67, 36, 13.5, mix(mutedCol(), inkCol(), w[j]), 1, 1);
  }
  }

  void d_expanding() {
  var total = 0.0;
  for (var i = 0; i < 4; i++) { total += 46 + 68 * w[i]; }
  var x = 170 - total / 2;
  shell(x - 5, 11, total + 10, 50, 25);
  for (var j = 0; j < 4; j++) {
    var wd = 46 + 68 * w[j];
    var s = j == 0 ? 'Home' : (j == 1 ? 'Projects' : (j == 2 ? 'Insights' : 'Focus'));
    if (w[j] > 0.01) { raised(x + 1, 16, wd - 2, 40, 20, w[j]); }
    var col = mix(mutedCol(), onHi(), w[j]);
    var ix = x + 23 + 2 * w[j];
    icon(j, ix, 36, col, 1);
    save(); clipBox(x, 16, wd - 6, 40, 20);
    sans(s, ix + 42, 36, 13, col, ease(w[j] * 2.2 - 1.2), 1);
    restore();
    x += wd;
  }
  }

  void d_iconMorph() {
  shell(46, 7, 248, 58, 12);
  for (var i = 0; i < 3; i++) {
    var cx = 92 + i * 78;
    var k = w[i];
    box(cx - 30 * k, 36 - 25 * k, 60 * k, 50 * k, 9, dark ? 0x3b3b3f : 0xffffff, k);
    var s = i == 0 ? 'Home' : (i == 1 ? 'Work' : 'Stats');
    save(); move(cx, 36 - 8 * easeBack(k)); zoom(1 + 0.08 * sin(k * pi), 1 + 0.08 * sin(k * pi));
    icon(i, 0, 0, mix(mutedCol(), inkCol(), k), 1);
    restore();
    sans(s, cx, 56 - 9 * k, 10, inkCol(), ease(k * 2 - 1), 1);
  }
  var a = 82 + 78 * xl;
  var b = 82 + 78 * (xr - 1) + 20;
  box(a, 58, b - a, 2.5, 1.2, inkCol(), 1);
  }

  void d_stepper() {
  title('QUANTITY', 'Tap to adjust');
  shell(14, 52, 172, 66, 18);
  for (var i = 0; i < 2; i++) {
    var down = hit == i + 1 ? sin(min(1, pp) * pi) : 0.0;
    var cx = 44 + i * 112;
    save(); move(cx, 85 + down * 3); zoom(1 - down * 0.12, 1 - down * 0.12);
    if (i == 0) { knob(0, 0, 21, dark ? 0x4a4a4e : 0xffffff, dark ? 0x29292c : 0xdadce4); line(0 - 7, 0, 7, 0, inkCol(), val > 1 ? 1 : 0.3, 2.4); }
    if (i == 1) { knob(0, 0, 21, dark ? 0xffffff : 0x3b3e4a, dark ? 0xc6c6cb : 0x15171e); line(0 - 7, 0, 7, 0, onHi(), 1, 2.4); line(0, 0 - 7, 0, 7, onHi(), 1, 2.4); }
    restore();
    if (down > 0) { ring(cx, 85, 21 + 14 * pp, inkCol(), 0.35 * (1 - pp), 1.4); }
  }
  number(100, 85, 30, inkCol());
  }

  void d_wheel() {
  title('QUANTITY', 'Swipe to select');
  shell(48, 30, 104, 110, 18);
  box(54, 68, 92, 34, 10, dark ? 0x3b3b3f : 0xffffff, 1);
  save(); clipBox(48, 31, 104, 108, 17);
  var base = floor(pos);
  for (var i = 0 - 2; i < 4; i++) {
    var n = base + i;
    if (n >= 1 && n <= 20) {
      var off = n - pos;
      var far = min(1, abs(off) / 2);
      save(); move(100, 85 + sin(cl(off * 0.62, 0 - 1.5, 1.5)) * 52);
      zoom(1 - far * 0.2, max(0.2, cos(cl(off * 0.62, 0 - 1.5, 1.5))));
      sans(str(n), 0, 0, 26 - 6 * min(1, abs(off)), mix(inkCol(), mutedCol(), min(1, abs(off))), 1 - far * 0.7, 1);
      restore();
    }
  }
  restore();
  }

  void d_presets() {
  title('PACK SIZE', join2(val, val == 1 ? ' unit selected' : ' units selected'));
  shell(12, 60, 176, 50, 15);
  var a = 16 + 42 * xl;
  var wd = 42 * (xr - xl);
  raised(a, 64, wd, 42, 11, 1);
  for (var i = 0; i < 4; i++) {
    var s = i == 0 ? '1' : (i == 1 ? '3' : (i == 2 ? '6' : '12'));
    sans(s, 37 + i * 42, 85, 15 + 2 * w[i], mix(mutedCol(), onHi(), w[i]), 1, 1);
  }
  }

  void d_entry() {
  var o = ease(open);
  var y = lerp(66, 24, o);
  sans('QUANTITY', 100, y - 12, 9, mutedCol(), 1, 1);
  sans('Enter your quantity', 100, 118, 9.5, mutedCol(), 1 - o, 0);
  shell(26, y, 148, 36, 10);
  boxLine(26, y, 148, 36, 10, inkCol(), o, 1.5);
  sans(entry, 62, y + 18, 18, inkCol(), 1, 1);
  if (open > 0.5 && sin(t * 7) > 0) { box(84, y + 9, 1.8, 18, 0.9, inkCol(), 1); }
  sans('PCS', 152, y + 18, 9, mutedCol(), 1, 1);
  for (var i = 0; i < 12; i++) {
    var rowi = floor(i / 3);
    var k = ease(open * 2 - rowi * 0.2);
    var bx = 30 + (i % 3) * 48;
    var by = 66 + rowi * 26 + (1 - k) * 14;
    var down = hit == i + 10 ? sin(min(1, pp) * pi) : 0.0;
    if (k > 0.01) {
      box(bx, by, 44, 22, 7, down > 0.1 ? hiCol() : trackCol(), k);
      boxLine(bx + 0.5, by + 0.5, 43, 21, 7, edgeCol(), k, 1);
      var s = i < 9 ? str(i + 1) : (i == 9 ? 'DEL' : (i == 10 ? '0' : 'OK'));
      sans(s, bx + 22, by + 11, i == 9 || i == 11 ? 9 : 13, down > 0.1 ? onHi() : inkCol(), k, 1);
    }
  }
  }

  void d_stock() {
  title('8 AVAILABLE', join2(val, ' selected · 8 available'));
  shell(10, 70, 180, 58, 14);
  for (var i = 0; i < 8; i++) {
    var k = w[i];
    var x = 17 + i * 21;
    box(x, 78, 19, 42, 5, dark ? 0x343437 : 0xd2d4dd, 1);
    if (k > 0.01) {
      var h = 42 * easeBack(k);
      lg(0, 78, 0, 120, [dark ? 0xffffff : 0x3b3e4a, dark ? 0xb9b9be : 0x15171e], [1, 1], [0, 1]);
      box(x, 120 - h, 19, h, 5, -1, 1);
    }
  }
  var bx = cl(17 + (pos - 1) * 21 + 9.5, 26, 174);
  raised(bx - 17, 34, 34, 25, 8, 1);
  poly([bx - 5, 58, bx + 5, 58, bx, 64], dark ? 0xc9c9ce : 0x15171e, 1);
  number(bx, 46, 14, onHi());
  }

  void d_unit() {
  title('ORDER UNIT', join2(idx == 0 ? val : val * 12, ' pieces · 12 per case'));
  shell(30, 30, 140, 40, 12);
  var a = 34 + 66 * xl;
  var wd = 66 * (xr - xl);
  raised(a, 34, wd, 32, 9, 1);
  for (var i = 0; i < 2; i++) { sans(i == 0 ? 'Pieces' : 'Cases', 67 + i * 66, 50, 12, mix(mutedCol(), onHi(), w[i]), 1, 1); }
  shell(30, 84, 140, 52, 12);
  number(84, 110, 26, inkCol());
  sans(idx == 0 ? 'PCS' : 'CASES', 116, 112, 9, mutedCol(), 1, 1);
  for (var j = 0; j < 2; j++) {
    var down = hit == j + 1 ? sin(min(1, pp) * pi) : 0.0;
    var by = 96 + j * 27;
    circle(150, by, 11 - down * 2, hiCol(), 0.12 + down * 0.3);
    line(146, by, 154, by, inkCol(), 1, 1.8);
    if (j == 0) { line(150, by - 4, 150, by + 4, inkCol(), 1, 1.8); }
  }
  }

  void draw(String key) {
    switch (key) {
      case 'elastic':
        d_elastic();
      case 'morph':
        d_morph();
      case 'daynight':
        d_daynight();
      case 'rocker':
        d_rocker();
      case 'view':
        d_view();
      case 'lock':
        d_lock();
      case 'sound':
        d_sound();
      case 'power':
        d_power();
      case 'underline':
        d_underline();
      case 'pill':
        d_pill();
      case 'elasticTabs':
        d_elasticTabs();
      case 'segmented':
        d_segmented();
      case 'expanding':
        d_expanding();
      case 'iconMorph':
        d_iconMorph();
      case 'stepper':
        d_stepper();
      case 'wheel':
        d_wheel();
      case 'presets':
        d_presets();
      case 'entry':
        d_entry();
      case 'stock':
        d_stock();
      case 'unit':
        d_unit();
    }
  }
}
