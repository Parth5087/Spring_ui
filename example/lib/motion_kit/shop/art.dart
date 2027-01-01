// AA FILE tools/gen.py BANAVE CHE (tools/shop.src mathi). Hathe na badlo.
// ignore_for_file: non_constant_identifier_names, prefer_final_locals
part of 'shop.dart';

class _ShopArt extends Pen {
  double s = 0;
  String t1 = '', t2 = '', t3 = '';
  String join2(num a, String b) => '$a$b';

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

  void burst(num x, num y, num r, num u) {
  if (u > 0 && u < 1) {
    for (var i = 0; i < 16; i++) {
      var an = i * pi / 8 + rnd(i);
      var d = r + ease(u) * (14 + rnd(i + 3) * 20);
      var col = i % 3 == 0 ? 0x1f9655 : (i % 3 == 1 ? 0xee5327 : 0xffb199);
      circle(x + cos(an) * d, y + sin(an) * d + u * u * 10, 2.2 * (1 - u), col, 1);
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

  void cartIcon(num x, num y, num k, int col, num a) {
  poly2([x - 10 * k, y - 8 * k, x - 6 * k, y - 8 * k, x - 3 * k, y + 3 * k, x + 7 * k, y + 3 * k, x + 9 * k, y - 5 * k, x - 5 * k, y - 5 * k], col, a, 1.8 * k);
  circle(x - 2 * k, y + 8 * k, 1.7 * k, col, a); circle(x + 6 * k, y + 8 * k, 1.7 * k, col, a);
  }

  void phones(num x, num y, num k, num a) {
  arc(x, y, 11 * k, pi, pi, 0x1d1d20, a, 3 * k);
  arc(x, y, 11 * k, pi, pi, dark ? 0xd8d8dc : 0x1d1d20, a, 3 * k);
  box(x - 14 * k, y - 1 * k, 7 * k, 12 * k, 3.5 * k, 0xee5327, a);
  box(x + 7 * k, y - 1 * k, 7 * k, 12 * k, 3.5 * k, 0xee5327, a);
  box(x - 10 * k, y - 1 * k, 3 * k, 12 * k, 1.5 * k, 0x222226, a);
  box(x + 7 * k, y - 1 * k, 3 * k, 12 * k, 1.5 * k, 0x222226, a);
  }

  void watchIcon(num x, num y) {
  box(x - 5, y - 16, 10, 8, 2, 0xee5327, 1); box(x - 5, y + 8, 10, 8, 2, 0xee5327, 1);
  box(x - 9, y - 11, 18, 22, 6, 0x1d1d20, 1);
  boxLine(x - 9, y - 11, 18, 22, 6, 0x77787f, dark ? 0.8 : 0.0, 1);
  arc(x, y, 5, 0 - pi / 2, pi * 1.5, 0xee5327, 1, 2);
  }

  void parcel(num x, num y, num k, num a) {
  box(x - 20 * k, y - 18 * k, 40 * k, 36 * k, 4 * k, 0xc98f55, a);
  box(x - 20 * k, y - 18 * k, 40 * k, 9 * k, 4 * k, 0xdca76c, a);
  box(x - 4 * k, y - 18 * k, 8 * k, 36 * k, 1, 0xecc99a, a * 0.85);
  box(x + 7 * k, y + 6 * k, 10 * k, 7 * k, 1.5, 0xfff7ec, a);
  }

  void pin(num x, num y, int col) {
  circle(x, y - 16, 10, col, 1);
  poly([x - 8.5, y - 11, x + 8.5, y - 11, x, y + 2], col, 1);
  circle(x, y - 16, 4, 0xffffff, 1);
  }

  void trail(List<dynamic> pts, num u, int col, num a, num lw) {
  var total = 0.0;
  var n = floor(pts.length / 2);
  for (var i = 0; i < n - 1; i++) { total += hyp(pts[i * 2 + 2] - pts[i * 2], pts[i * 2 + 3] - pts[i * 2 + 1]); }
  var remain = total * cl(u, 0, 1);
  var out = [pts[0], pts[1]];
  for (var j = 0; j < n - 1; j++) {
    var seg = hyp(pts[j * 2 + 2] - pts[j * 2], pts[j * 2 + 3] - pts[j * 2 + 1]);
    if (remain > 0 && seg > 0) {
      var f = min(1, remain / seg);
      push(out, lerp(pts[j * 2], pts[j * 2 + 2], f));
      push(out, lerp(pts[j * 2 + 1], pts[j * 2 + 3], f));
      remain -= seg;
    }
  }
  if (out.length >= 4) { poly2(out, col, a, lw); }
  }

  double endAt(List<dynamic> pts, num u, int axis) {
  var total = 0.0;
  var n = floor(pts.length / 2);
  for (var i = 0; i < n - 1; i++) { total += hyp(pts[i * 2 + 2] - pts[i * 2], pts[i * 2 + 3] - pts[i * 2 + 1]); }
  var remain = total * cl(u, 0, 1);
  for (var j = 0; j < n - 1; j++) {
    var seg = hyp(pts[j * 2 + 2] - pts[j * 2], pts[j * 2 + 3] - pts[j * 2 + 1]);
    if (remain <= seg && seg > 0) { return lerp(pts[j * 2 + axis], pts[j * 2 + 2 + axis], remain / seg); }
    remain -= seg;
  }
  return lerp(pts[n * 2 - 2 + axis], pts[n * 2 - 2 + axis], 0);
  }

  void chip(num y, String a1, String a2, num u, num done) {
  var k = pop(u);
  if (u > 0) {
    var wd = max(wid(a1, 11.5, 1), wid(a2, 9.5, 0)) + 56;
    var x = 150 - wd / 2;
    var yy = y + (1 - k) * 14;
    card(x, yy, wd, 34, 17, min(1, u * 2));
    if (done > 0) { tick(x + 19, yy + 17, 10, done); }
    if (done <= 0) { arc(x + 19, yy + 17, 7, t * 5, 4.4, 0xee5327, 1, 2); }
    left(a1, x + 36, yy + 12, 11.5, ink(), min(1, u * 2), 1);
    left(a2, x + 36, yy + 25, 9.5, done > 0 ? 0x1f9655 : soft(), min(1, u * 2), 0);
  }
  }

  void d_cart() {
  var go = on ? s : 0.0;
  var press = sin(cl(go / 0.3, 0, 1) * pi);
  card(45, 110, 210, 52, 26, 1);
  disc(72, 136, 19, 1); phones(72, 135, 0.95, 1);
  var added = cl((go - 0.85) / 0.2, 0, 1);
  left(t1, 100, 128, 13, ink(), 1, 1);
  left(t2, 100, 145 - added * 8, 10.5, soft(), cl(1 - added * 2, 0, 1), 0);
  left('Added to cart', 100, 153 - added * 8, 10.5, 0x1f9655, cl(added * 2 - 1, 0, 1), 1);
  var r = 19 * (1 - press * 0.14);
  circle(229, 136, r, dark ? 0xf1f1f3 : 0x1d1b1e, 1);
  if (added <= 0) { cartIcon(229, 136, 1 - press * 0.14, dark ? 0x1d1b1e : 0xffffff, 1); }
  if (added > 0) { tick(229, 136, r, cl((go - 0.85) / 0.6, 0, 1)); }
  var show = pop((go - 0.15) / 0.3);
  if (show > 0) {
    var bump = sin(cl((go - 0.9) / 0.3, 0, 1) * pi) * 0.25;
    save(); move(226, 60); zoom(show + bump, show + bump);
    disc(0, 0, 18, 1); cartIcon(0, 0, 1, ink(), 1);
    restore();
    var badge = pop((go - 0.9) / 0.35);
    if (badge > 0) { circle(240, 46, 9 * badge, 0xee5327, 1); sans('1', 240, 46, 10 * badge, 0xffffff, 1, 1); }
  }
  var fly = cl((go - 0.25) / 0.65, 0, 1);
  if (fly > 0 && fly < 1) {
    var e = ease(fly);
    var fx = lerp(72, 226, e);
    var fy = lerp(136, 60, e) - sin(e * pi) * 58;
    var k = 1 - e * 0.5;
    disc(fx, fy, 17 * k, 1); phones(fx, fy - 1, 0.85 * k, 1);
  }
  }

  void d_wishlist() {
  var go = on ? s : 0.0;
  var k = on ? pop(go / 0.45) : 1.0;
  card(42, 110, 216, 52, 26, 1);
  disc(69, 136, 19, 1);
  var size = on ? 10 * max(0.35, k) : 10.0;
  heart(69, 137, size, on ? 0xee5327 : ink(), 1, on ? 1 : 0);
  left(on ? 'Saved to wishlist' : 'Save for later', 97, 129, 12.5, ink(), 1, 1);
  left(t1, 97, 145, 10, soft(), 1, 0);
  var n = val + (on ? 1 : 0);
  var roll = on ? ease(go / 0.35) : 1.0;
  sans(str(n), 236, 136 + (1 - roll) * 12, 11, on ? 0xee5327 : soft(), roll, 1);
  if (on && go < 1.4) {
    var u = cl(go / 0.55, 0, 1);
    ring(69, 136, 14 + ease(u) * 30, 0xee5327, 0.8 * (1 - u), 3 * (1 - u));
    for (var i = 0; i < 5; i++) {
      var v = cl((go - 0.1 - i * 0.06) / 0.95, 0, 1);
      if (v > 0 && v < 1) { heart(69 + (rnd(i) - 0.5) * 60 + sin(v * 6 + i) * 5, 118 - v * (45 + rnd(i + 2) * 35), 3.5 + rnd(i + 4) * 3, 0xee5327, 1 - v, 1); }
    }
  }
  }

  void d_checkout() {
  var go = on ? s : 0.0;
  var load = cl((go - 0.25) / 1.9, 0, 1);
  var prog = ease(load);
  var done = cl((go - 2.2) / 0.6, 0, 1);
  var press = 1 - sin(cl(go / 0.3, 0, 1) * pi) * 0.04;
  save(); move(150, 136); zoom(press, press); move(0 - 150, 0 - 136);
  card(55, 110, 190, 52, 26, 1);
  save(); clipBox(55, 110, 190, 52, 26);
  rect(55, 110, 190 * prog, 52, 0xee5327, 0.22);
  restore();
  boxLine(56.5, 111.5, 187, 49, 24.5, rim(), 0.9, 3);
  var shut = cl(go / 0.3, 0, 1);
  if (done <= 0) {
    disc(82, 136, 18, 1);
    arc(82, 133 - (1 - shut) * 3, 5.5, pi, pi, ink(), 1, 2.4);
    line(76.5, 133 - (1 - shut) * 3, 76.5, 136 - (1 - shut) * 6, ink(), 1, 2.4);
    line(87.5, 133 - (1 - shut) * 3, 87.5, 136, ink(), 1, 2.4);
    box(74, 135, 16, 12, 3, ink(), 1);
    circle(82, 141, 1.8, 0xee5327, 1);
  }
  if (done > 0) { tick(82, 136, 18, done); }
  left('Checkout', 110, 129, 13, ink(), 1, 1);
  var msg = done > 0 ? 'Verified & secure' : (go > 0.25 ? 'Encrypting payment' : 'Secure payment');
  left(msg, 110, 146, 10, done > 0 ? 0x1f9655 : soft(), 1, done > 0 ? 1 : 0);
  restore();
  if (load > 0 && done < 0.5) { sans(join2(floor(prog * 100 + 0.5), '%'), 82, 96, 11, soft(), 1, 1); }
  burst(82, 136, 20, (go - 2.3) / 0.6);
  }

  void d_ordermap() {
  card(45, 22, 210, 176, 20, 1);
  save(); clipBox(49, 26, 202, 168, 17);
  rect(49, 26, 202, 168, dark ? 0x26292e : 0xe4e7e2, 1);
  box(40, 20, 46, 40, 10, dark ? 0x1d3447 : 0xcbe2f0, 1);
  box(200, 150, 60, 52, 8, dark ? 0x223a2a : 0xd2e8cc, 1);
  var road = dark ? 0x3a3e45 : 0xffffff;
  for (var i = 0; i < 6; i++) { rect(49, 45 + i * 30, 202, 7, road, 1); }
  for (var j = 0; j < 5; j++) { rect(72 + j * 40, 26, 7, 168, road, 1); }
  line(49, 196, 251, 100, road, 1, 8);
  restore();
  var way = [75, 178, 75, 138, 115, 138, 115, 108, 155, 108, 155, 78, 195, 78, 195, 49, 222, 49];
  var show = cl(s / 0.5, 0, 1);
  for (var k = 0; k < 34; k++) {
    var u = k / 33;
    if (u <= show) { circle(endAt(way, u, 0), endAt(way, u, 1), 1.9, soft(), 0.8); }
  }
  trail(way, p, 0xee5327, 1, 4.5);
  circle(75, 178, 8.5, 0x1d1d20, 1); ring(75, 178, 8.5, 0xffffff, 0.9, 1.5);
  box(71.5, 176, 7, 6, 1.5, 0xffffff, 1); arc(75, 176, 2.2, pi, pi, 0xffffff, 1, 1.2);
  var arrived = p >= 0.995;
  var drop = arrived ? sin(t * 4) * 2 : 0.0;
  if (arrived) { for (var m = 0; m < 2; m++) { var v = mod(t * 0.7 + m * 0.5, 1.0); oval(222, 50, 8 + v * 20, 3 + v * 8, 0xee5327, 0.3 * (1 - v)); } }
  pin(222, 46 - drop, arrived ? 0xee5327 : (dark ? 0xe9e9ec : 0x1d1d20));
  if (p > 0 && !arrived) {
    var cx = endAt(way, p, 0);
    var cy = endAt(way, p, 1);
    var ax = endAt(way, min(1, p + 0.02), 0) - cx;
    var ay = endAt(way, min(1, p + 0.02), 1) - cy;
    var up = abs(ay) > abs(ax);
    disc(cx, cy, 9, 1);
    save(); move(cx, cy); turn(up ? 0 - pi / 2 : 0.0);
    poly([6, 0, 0 - 4, 0 - 4.5, 0 - 2, 0, 0 - 4, 4.5], 0xee5327, 1);
    restore();
  }
  var mins = floor((1 - p) * 12 + 0.99);
  chip(182, arrived ? 'Arrived at your door' : join2(mins, ' min away'), arrived ? 'Order delivered' : 'Live tracking', cl(s / 0.4, 0, 1), arrived ? 1 : 0);
  }

  void d_truck() {
  card(40, 40, 220, 122, 18, 1);
  save(); clipBox(44, 44, 212, 114, 15);
  lg(0, 44, 0, 130, [dark ? 0x1a1d24 : 0xf4f4f2, dark ? 0x262a33 : 0xe9e9e6], [1, 1], [0, 1]);
  rect(44, 44, 212, 114, -1, 1);
  for (var i = 0; i < 9; i++) {
    var bx = mod(i * 34 - t * 22, 306) + 10;
    var bh = 24 + rnd(i) * 40;
    rect(bx, 136 - bh, 26, bh, dark ? 0x333844 : 0xdcdcd8, 1);
    for (var j = 0; j < 3; j++) { rect(bx + 5 + j * 6, 142 - bh, 3, 3, dark ? 0xffd27a : 0xc9c9c4, dark ? 0.5 * rnd(i * 3 + j) : 1.0); }
  }
  for (var k = 0; k < 4; k++) {
    var tx = mod(k * 84 - t * 48, 336) - 10;
    circle(tx, 125, 8, dark ? 0x2f5a3c : 0xbfd9b9, 1);
    rect(tx - 1.2, 128, 2.4, 9, dark ? 0x4a4036 : 0xb7a68f, 1);
  }
  rect(44, 136, 212, 24, dark ? 0x3a3c42 : 0xd5d4d0, 1);
  for (var m = 0; m < 7; m++) { rect(mod(m * 40 - t * 110, 280) + 10, 148, 20, 3, 0xffffff, dark ? 0.6 : 1.0); }
  var come = easeBack(cl(s / 0.9, 0, 1));
  var x = lerp(0 - 110, 82, come);
  var bob = sin(t * 13) * 0.9;
  blur(3); oval(x + 68, 145, 66, 4, 0x000000, 0.25); blur(0);
  for (var n = 0; n < 3; n++) {
    var v = mod(t * 2.4 + n * 0.33, 1.0);
    line(x - 8 - v * 26, 108 + n * 10, x - 2 - v * 20, 108 + n * 10, soft(), 0.5 * (1 - v), 2);
  }
  lg(0, 78, 0, 134, [0xffffff, 0xdcdce0], [1, 1], [0, 1]);
  box(x, 78 + bob, 88, 54, 8, -1, 1);
  poly([x + 86, 82 + bob, x + 106, 82 + bob, x + 117, 94 + bob, x + 130, 103 + bob, x + 134, 112 + bob, x + 134, 132 + bob, x + 86, 132 + bob], 0xeeeef1, 1);
  poly([x + 91, 86 + bob, x + 104, 86 + bob, x + 116, 103 + bob, x + 91, 103 + bob], 0x2e3a4e, 1);
  line(x + 96, 88 + bob, x + 103, 100 + bob, 0xffffff, 0.35, 3);
  rect(x, 111 + bob, 134, 4.5, 0xee5327, 1);
  box(x + 34, 88 + bob, 20, 16, 3, 0xee5327, 1);
  rect(x + 43, 88 + bob, 2, 16, 0xffffff, 0.9); rect(x + 34, 93 + bob, 20, 2, 0xffffff, 0.9);
  box(x + 129, 118 + bob, 5, 7, 2, 0xffd36b, 1); box(x - 1, 102 + bob, 3, 11, 1.5, 0xee5327, 1);
  for (var q = 0; q < 2; q++) {
    var wx = x + 24 + q * 84;
    circle(wx, 134, 13, 0x1d1d20, 1); circle(wx, 134, 6.5, 0xb9bac0, 1);
    for (var h = 0; h < 5; h++) { var an = t * 11 + h * pi * 2 / 5; line(wx, 134, wx + cos(an) * 6, 134 + sin(an) * 6, 0x55565c, 1, 1.4); }
    circle(wx, 134, 2.2, 0x44454b, 1);
  }
  restore();
  chip(172, t1, t2, cl((s - 0.8) / 0.4, 0, 1), 0);
  }

  void d_parcel() {
  var fall = cl(s / 2.1, 0, 1);
  var land = cl((s - 2.1) / 0.35, 0, 1);
  var y = lerp(78, 153, 1 - (1 - fall) * (1 - fall * 0.4));
  var sway = sin(s * 3.4) * 16 * (1 - fall);
  var x = 150 + sway;
  var tilt = cos(s * 3.4) * 0.14 * (1 - fall);
  blur(3); oval(150, 170, 20 + fall * 22, 5 + fall * 3, 0x000000, (dark ? 0.5 : 0.1) * fall); blur(0);
  oval(150, 170, 44, 10, rim(), 1); oval(150, 170, 36, 7, face(), 1);
  save(); move(x, y); turn(tilt); zoom(0.85, 0.85);
  var gone = cl((s - 2.1) / 0.5, 0, 1);
  if (gone < 1) {
    var a = 1 - gone;
    var cy = 0 - 58 - gone * 26;
    var wd = 44 * (1 - gone * 0.35);
    for (var i = 0; i < 4; i++) { line(0 - wd * 0.9 + i * wd * 0.6, cy + 2, (i - 1.5) * 9, 0 - 17, soft(), 0.9 * a, 1); }
    var pts = [];
    for (var j = 0; j <= 12; j++) { var an = pi + j * pi / 12; push(pts, cos(an) * wd); push(pts, cy + sin(an) * wd * 0.72); }
    for (var k = 1; k < 8; k++) { push(pts, wd - k * wd / 4); push(pts, cy + (k % 2 == 1 ? 0 - 7 : 1)); }
    lg(0, cy - 32, 0, cy + 4, [0xf7724a, 0xdf3d17], [a, a], [0, 1]);
    poly(pts, -1, 1);
    curve(0 - 14, cy - 29, 0 - 24, cy - 16, 0 - 24, cy - 8, 0 - 22, cy - 2, 0xffffff, 0.4 * a, 1.5);
    curve(14, cy - 29, 24, cy - 16, 24, cy - 8, 22, cy - 2, 0xffffff, 0.4 * a, 1.5);
  }
  var squash = sin(land * pi) * 0.16;
  move(0, 18); zoom(1 + squash, 1 - squash); move(0, 0 - 18);
  parcel(0, 0, 1, 1);
  restore();
  if (s > 2.1 && s < 2.9) { var v = (s - 2.1) / 0.8; oval(150, 170, 44 + v * 30, 10 + v * 8, 0xee5327, 0.18 * (1 - v)); }
  burst(150, 150, 20, (s - 2.25) / 0.7);
  chip(182, 'Delivered', t1, cl((s - 2.5) / 0.4, 0, 1), cl((s - 2.6) / 0.6, 0, 1));
  }

  void d_tag() {
  var go = on ? s : 0.0;
  var swing = sin(t * 2.2) * 0.04 + (on ? sin(go * 9) * 0.38 * max(0, 1 - go / 1.8) : 0.0);
  var fill = ease((go - 0.15) / 0.55);
  save(); move(150, 44); turn(swing);
  line(0, 0, 0, 38, soft(), 1, 1.6);
  circle(0, 0, 4.5, 0xb9bac0, 1); circle(0 - 1.2, 0 - 1.2, 1.6, 0xffffff, 0.9);
  var pts = [0, 24, 38, 52, 38, 134, 34, 140, 0 - 34, 140, 0 - 38, 134, 0 - 38, 52];
  blur(7); box(0 - 32, 56, 64, 92, 8, 0x000000, dark ? 0.5 : 0.16); blur(0);
  lg(0, 24, 0, 140, [dark ? 0x3a3b42 : 0xffffff, dark ? 0x27282e : 0xe6e5e2], [1, 1], [0, 1]);
  poly(pts, -1, 1);
  if (fill > 0) {
    save(); clipBox(0 - 40, 140 - 120 * fill, 80, 122 * fill, 0);
    lg(0, 24, 0, 140, [0xf7724a, 0xe23d14], [1, 1], [0, 1]);
    poly(pts, -1, 1);
    restore();
  }
  circle(0, 46, 6, 0xb9bac0, 1); circle(0, 46, 3, dark ? 0x101014 : 0xffffff, 1);
  var col = mix(ink(), 0xffffff, cl(fill * 2 - 0.6, 0, 1));
  var spin = on ? ease((go - 0.5) / 0.7) * pi * 2 : 0.0;
  save(); move(0, 92); turn(spin);
  ring(0 - 10, 0 - 11, 6, col, 1, 3.6); ring(10, 11, 6, col, 1, 3.6); line(12, 0 - 17, 0 - 12, 17, col, 1, 4);
  restore();
  sans('OFF', 0, 124, 10, col, 0.85, 1);
  restore();
  if (on && go > 0.9 && go < 1.9) {
    var v = (go - 0.9);
    var a = sin(v * pi);
    sparkle(92, 92 - v * 8, 7 * a, 0xee5327, a); sparkle(212, 118 - v * 6, 9 * a, 0xee5327, a); sparkle(104, 170, 6 * a, 0xee5327, a);
  }
  }

  void d_price() {
  var go = on ? s : 0.0;
  var u = cl((go - 0.2) / 1.1, 0, 1);
  card(45, 110, 210, 54, 27, 1);
  disc(73, 137, 20, 1); watchIcon(73, 137);
  left(t1, 102, 126, 10, soft(), 1, 0);
  var from = money(old);
  var to = money(val);
  var col = mix(ink(), 0xee5327, cl((go - 0.9) / 0.4, 0, 1));
  var x = 102.0;
  var pad = from.length - to.length;
  for (var i = 0; i < from.length; i++) {
    var a = from.codeUnitAt(i) - 48;
    var j = i - pad;
    var b = j >= 0 ? to.codeUnitAt(j) - 48 : 0 - 1;
    var ch = from.substring(i, i + 1);
    var cw = wid(ch, 19, 1);
    var e = ease(u * 1.5 - i * 0.07);
    if (a >= 0 && a <= 9 && b >= 0 && b <= 9 && e > 0 && e < 1) {
      var spin = a - e * mod(a - b, 10);
      var base = floor(spin);
      var f = spin - base;
      save(); clipBox(x - 1, 134, cw + 2, 24, 0);
      sans(str(floor(mod(base, 10))), x + cw / 2, 146 - f * 22, 19, col, 1, 1);
      sans(str(floor(mod(base + 1, 10))), x + cw / 2, 168 - f * 22, 19, col, 1, 1);
      restore();
      x += cw;
    } else if (e < 1 || j >= 0) {
      var glyph = e >= 1 ? to.substring(j, j + 1) : ch;
      sans(glyph, x + cw / 2, 146, 19, col, 1, 1);
      x += cw;
    }
  }
  var cross = cl((go - 1.35) / 0.35, 0, 1);
  if (cross > 0) {
    var ox = x + 9;
    var wd = wid(from, 11, 0);
    left(from, ox, 148 + (1 - cross) * 6, 11, soft(), cross, 0);
    line(ox - 1, 148, ox - 1 + (wd + 2) * cross, 148, soft(), 1, 1.4);
  }
  var badge = pop((go - 1.45) / 0.4);
  if (badge > 0) {
    var off = floor((old - val) * 100 / old + 0.5);
    save(); move(228, 108); zoom(badge, badge);
    box(0 - 25, 0 - 11, 50, 22, 11, 0x1f9655, 1);
    line(0 - 14, 0 - 5, 0 - 14, 5, 0xffffff, 1, 2); poly2([0 - 18, 1, 0 - 14, 5, 0 - 10, 1], 0xffffff, 1, 2);
    sans(join2(off, '%'), 6, 0, 10.5, 0xffffff, 1, 1);
    restore();
  }
  burst(228, 108, 16, (go - 1.5) / 0.7);
  }

  void d_coupon() {
  var go = on ? s : 0.0;
  var cut = ease(go / 1.1);
  var fall = cl((go - 1.15) / 0.6, 0, 1);
  var paint = ease((go - 1.5) / 0.45);
  var shift = ease((go - 1.5) / 0.5) * 24;
  var x0 = 60 + shift;
  var notch = [];
  push(notch, x0); push(notch, 88);
  push(notch, x0 + 2); push(notch, 82); push(notch, x0 + 8); push(notch, 80);
  push(notch, x0 + 124); push(notch, 80); push(notch, x0 + 124); push(notch, 152);
  push(notch, x0 + 8); push(notch, 152); push(notch, x0 + 2); push(notch, 150); push(notch, x0); push(notch, 144);
  for (var i = 0; i <= 8; i++) { var an = pi / 2 - i * pi / 8; push(notch, x0 + cos(an) * 9); push(notch, 116 + sin(an) * 9); }
  blur(8); box(x0 + 6, 92, 112, 68, 8, 0x000000, dark ? 0.45 : 0.14); blur(0);
  lg(0, 80, 0, 152, [mix(dark ? 0x33343b : 0xffffff, 0xf7724a, paint), mix(dark ? 0x25262c : 0xebeae7, 0xe23d14, paint)], [1, 1], [0, 1]);
  poly(notch, -1, 1);
  sans(t1, x0 + 62, 106, 25, mix(ink(), 0xffffff, paint), 1, 1);
  sans('OFF YOUR ORDER', x0 + 62, 132, 8.5, mix(soft(), 0xffffff, paint), 1, 1);
  if (fall < 1) {
    var sx = 184 + shift;
    save(); move(sx + fall * 24, 116 + fall * fall * 58); turn(fall * 0.45);
    var stub = [0.0, 0 - 36, 48, 0 - 36, 54, 0 - 34, 56, 0 - 28];
    for (var k = 0; k <= 8; k++) { var an2 = 0 - pi / 2 - k * pi / 8; push(stub, 56 + cos(an2) * 9); push(stub, sin(an2) * 9); }
    push(stub, 56); push(stub, 28); push(stub, 54); push(stub, 34); push(stub, 48); push(stub, 36); push(stub, 0); push(stub, 36);
    lg(0, 0 - 36, 0, 36, [dark ? 0x33343b : 0xffffff, dark ? 0x25262c : 0xebeae7], [1 - fall, 1 - fall], [0, 1]);
    poly(stub, -1, 1);
    save(); move(28, 0); turn(0 - pi / 2); sans(t2, 0, 0, 10.5, soft(), 1 - fall, 1); restore();
    restore();
    for (var m = 0; m < 9; m++) {
      var yy = 82 + m * 8;
      if (yy > 80 + cut * 74) { line(sx, yy, sx, yy + 4, soft(), 0.8, 1.4); }
    }
  }
  var fade = 1 - cl((go - 1.15) / 0.3, 0, 1);
  if (fade > 0) {
    var sy = 60 + cut * 104;
    var snip = on && go < 1.1 ? abs(sin(go * 16)) * 0.32 : 0.18;
    save(); move(184 + shift, sy);
    for (var q = 0; q < 2; q++) {
      var side = q == 0 ? 1 : 0 - 1;
      save(); turn(snip * side);
      line(0, 0, 0, 20, dark ? 0xc9cad0 : 0x8b8c93, fade, 2.6);
      line(0, 0, 3 * side, 0 - 9, 0x2a2a2e, fade, 3);
      ring(6 * side, 0 - 14, 5.5, 0xee5327, fade, 3);
      restore();
    }
    circle(0, 0, 1.8, 0xffffff, fade);
    restore();
  }
  chip(166, 'Coupon applied', t3, cl((go - 1.9) / 0.4, 0, 1), cl((go - 2.0) / 0.6, 0, 1));
  }

  void d_pay() {
  var go = on ? s : 0.0;
  var squeeze = ease((go - 0.15) / 0.35);
  var open = ease((go - 1.9) / 0.4);
  var press = 1 - sin(cl(go / 0.25, 0, 1) * pi) * 0.06;
  var receipt = ease((go - 2.45) / 0.6);
  if (receipt > 0) {
    save(); clipBox(60, 150, 180, 80, 0);
    var top = 150 - (1 - receipt) * 70;
    var pts = [78, top, 222, top, 222, top + 62];
    for (var i = 1; i < 16; i++) { push(pts, 222 - i * 9); push(pts, top + (i % 2 == 1 ? 56 : 62)); }
    push(pts, 78); push(pts, top + 62);
    blur(6); box(82, top + 8, 136, 50, 4, 0x000000, dark ? 0.4 : 0.1); blur(0);
    poly(pts, dark ? 0x2b2c33 : 0xffffff, 1);
    left('Amount paid', 90, top + 27, 9.5, soft(), 1, 0);
    left(money(val), 212 - wid(money(val), 10.5, 1), top + 27, 10.5, ink(), 1, 1);
    left(t1, 90, top + 44, 9.5, soft(), 1, 0);
    left('Today', 212 - wid('Today', 9.5, 0), top + 44, 9.5, soft(), 1, 0);
    restore();
  }
  if (open <= 0) {
    var wd = lerp(150, 46, squeeze) * press;
    var ht = 46 * press;
    blur(8); box(150 - wd / 2 + 4, 120, wd - 8, ht, ht / 2, 0x000000, dark ? 0.5 : 0.25); blur(0);
    var fill = dark ? 0xf1f1f3 : 0x1d1b1e;
    var fore = dark ? 0x1d1b1e : 0xffffff;
    box(150 - wd / 2, 113, wd, ht, ht / 2, fill, 1);
    var a = 1 - cl(squeeze * 2.5, 0, 1);
    if (a > 0) {
      var label = money(val);
      var total = wid('Pay ', 13, 1) + wid(label, 13, 1) + 24;
      var lx = 150 - total / 2;
      box(lx, 130, 17, 12, 2.5, fore, a); rect(lx, 133, 17, 2.5, 0xee5327, a);
      left('Pay ', lx + 24, 136, 13, fore, a, 1);
      left(label, lx + 24 + wid('Pay ', 13, 1), 136, 13, fore, a, 1);
    }
    if (squeeze >= 1) { arc(150, 136, 11, go * 7, 3.6 + sin(go * 5), fore, 1, 2.6); }
  }
  if (open > 0) {
    var wd2 = lerp(46, 200, open);
    card(150 - wd2 / 2, 110, wd2, 52, 26, 1);
    tick(150 - wd2 / 2 + 27, 136, 18, cl((go - 1.9) / 0.7, 0, 1));
    var txt = cl((go - 2.15) / 0.3, 0, 1);
    save(); clipBox(150 - wd2 / 2, 110, wd2 - 8, 52, 26);
    left('Payment successful', 104, 129, 12.5, ink(), txt, 1);
    left(money(val), 104, 146, 10, soft(), txt, 0);
    left('·', 108 + wid(money(val), 10, 0), 146, 10, soft(), txt, 0);
    left(t1, 114 + wid(money(val), 10, 0), 146, 10, soft(), txt, 0);
    restore();
    burst(77, 136, 20, (go - 2.05) / 0.7);
  }
  }

  void d_returns() {
  var go = on ? s : 0.0;
  var u = ease((go - 0.5) / 1.7);
  card(48, 52, 204, 104, 18, 1);
  var way = [];
  for (var i = 0; i <= 30; i++) {
    var v = i / 30;
    push(way, 218 - v * 136);
    push(way, 122 - sin(v * pi) * 52);
  }
  for (var j = 0; j <= 30; j += 2) { circle(way[j * 2], way[j * 2 + 1], 1.4, soft(), 0.8); }
  trail(way, u, 0xee5327, 1, 3);
  disc(82, 126, 16, 1);
  rect(75, 124, 14, 10, ink(), 1); box(73, 118, 18, 7, 2, 0xee5327, 1); rect(80, 128, 4, 6, face(), 1);
  disc(218, 126, 16, 1);
  poly([208, 125, 218, 116, 228, 125], ink(), 1); rect(211, 124, 14, 10, ink(), 1); rect(216, 128, 4, 6, 0xee5327, 1);
  if (u < 1) {
    var px = endAt(way, u, 0);
    var py = endAt(way, u, 1) - 8 - (u == 0 ? 0.0 : sin(t * 8) * 1.5);
    parcel(px, py, 0.55 * (u < 0.9 ? 1 : (1 - u) * 10), 1);
  }
  burst(82, 126, 18, (go - 2.25) / 0.7);
  var done = cl((go - 2.3) / 0.6, 0, 1);
  var back = money(val * ease((go - 2.3) / 0.9));
  var line2 = done > 0 ? back : 'On its way back';
  chip(168, done > 0 ? 'Refund issued' : (go > 0 ? 'Return picked up' : 'Start return'), go > 0 ? line2 : 'Tap to start', 1, done);
  }

  void draw(String key) {
    switch (key) {
      case 'cart':
        d_cart();
      case 'wishlist':
        d_wishlist();
      case 'checkout':
        d_checkout();
      case 'ordermap':
        d_ordermap();
      case 'truck':
        d_truck();
      case 'parcel':
        d_parcel();
      case 'tag':
        d_tag();
      case 'price':
        d_price();
      case 'coupon':
        d_coupon();
      case 'pay':
        d_pay();
      case 'returns':
        d_returns();
    }
  }
}
