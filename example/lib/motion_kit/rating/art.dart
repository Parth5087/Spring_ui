// AA FILE tools/gen.py BANAVE CHE (tools/rating.src mathi). Hathe na badlo.
// ignore_for_file: non_constant_identifier_names, prefer_final_locals
part of 'rating.dart';

class _RateArt extends Pen {
  double s = 0;
  String t1 = '';
  List<String> tags = const [];
  final hits = List<double>.filled(9, 0);
  String join2(Object a, Object b) => '$a$b';

  int ink() {
  return dark ? 0xf4f3fa : 0x1a1826;
  }

  int soft() {
  return dark ? 0x8f8ca6 : 0x78768a;
  }

  int chipCol() {
  return dark ? 0x292640 : 0xeceaf4;
  }

  int textCol(int col) {
  return dark ? col : mix(col, 0x000000, 0.3);
  }

  void star(num x, num y, num r, num full, num spin) {
  var pts = [];
  for (var i = 0; i < 10; i++) {
    var an = i * pi / 5 - pi / 2 + spin;
    var d = i % 2 == 0 ? r : r * 0.5;
    push(pts, x + cos(an) * d);
    push(pts, y + sin(an) * d);
  }
  if (full > 0) {
    blur(6); circle(x, y, r * 0.75, 0xffb52e, 0.4 * full); blur(0);
    lg(x, y - r, x, y + r, [0xffdd6b, 0xffac1f], [full, full], [0, 1]);
    poly(pts, -1, 1);
    push(pts, pts[0]); push(pts, pts[1]);
    poly2(pts, 0xffc03a, full, 2);
  } else {
    push(pts, pts[0]); push(pts, pts[1]);
    poly2(pts, soft(), 0.65, 1.6);
  }
  }

  void hopStar(num x, num y, num r, int i, int last) {
  var u = s - i * 0.09;
  var filled = i < val;
  var lift = filled ? sin(cl(u / 0.34, 0, 1) * pi) * 13 : 0.0;
  var k = filled ? 1 + sin(cl(u / 0.34, 0, 1) * pi) * 0.22 : 1.0;
  var spin = filled && i == last ? ease((u - 0.05) / 0.6) * pi * 2 : 0.0;
  star(x, y - lift, r * k, filled ? cl(u * 8, 0, 1) : 0.0, spin);
  }

  void sparks(num x, num y, num u) {
  if (u > 0 && u < 1) {
    for (var i = 0; i < 18; i++) {
      var an = i * pi * 2 / 18 + rnd(i) * 0.4;
      var d = 14 + ease(u) * (20 + rnd(i + 7) * 18);
      var col = i % 4 == 0 ? 0xffc03a : (i % 4 == 1 ? 0x8b7cf6 : (i % 4 == 2 ? 0x3ed6ae : 0xf2618f));
      circle(x + cos(an) * d, y + sin(an) * d + u * u * 8, 2.3 * (1 - u * 0.7), col, 1 - u * u);
    }
  }
  }

  int scoreCol(num v) {
  return v < 4.5 ? 0xf2618f : (v < 6.5 ? 0x55a9f8 : (v < 8.5 ? 0xffc94d : 0x3ed6ae));
  }

  void d_bounce() {
  var word = val == 0 ? 'Tap to rate' : (val == 1 ? 'Awful' : (val == 2 ? 'Bad' : (val == 3 ? 'Okay' : (val == 4 ? 'Good' : 'Amazing!'))));
  var k = val == 0 ? 1.0 : easeBack(s / 0.35);
  save(); move(120, 42); zoom(0.7 + 0.3 * k, 0.7 + 0.3 * k);
  sans(word, 0, 0, 15, val == 0 ? soft() : textCol(0xf5a91c), 1, 1);
  restore();
  for (var i = 0; i < 5; i++) { hopStar(44 + i * 38, 96, 17, i, 4); }
  if (val == 5) { sparks(196, 96, (s - 0.55) / 0.8); }
  }

  void d_scorepill() {
  for (var i = 0; i <= 10; i++) {
    var x = 16 + i * 19;
    box(x, 78, 17, 24, 6, chipCol(), 1);
    sans(str(i), x + 8.5, 90, 9.5, soft(), 1, 1);
  }
  if (val >= 0) {
    var col = scoreCol(pos);
    var x = 16 + pos * 19;
    var squash = min(5, abs(val - pos) * 2.2);
    blur(7); box(x, 78, 17, 24, 6, col, 0.6); blur(0);
    box(x - squash, 76 + squash * 0.4, 17 + squash * 2, 28 - squash * 0.8, 7, col, 1);
    sans(str(floor(cl(pos, 0, 10) + 0.5)), x + 8.5, 90, 10.5, 0x16131f, 1, 1);
    var word = val < 5 ? 'Not good' : (val < 7 ? 'Okay' : (val < 9 ? 'Good' : 'Love it!'));
    var k = easeBack(s / 0.3);
    var bx = cl(x + 8.5, 36, 204);
    save(); move(bx, 52); zoom(k, k);
    box(0 - 30, 0 - 11, 60, 22, 11, chipCol(), 1);
    poly([0 - 5, 9, 5, 9, 0, 16], chipCol(), 1);
    sans(word, 0, 0, 10.5, textCol(col), 1, 1);
    restore();
  }
  left('Not likely', 16, 118, 9, soft(), 1, 0);
  left('Very likely', 223 - wid('Very likely', 9, 0), 118, 9, soft(), 1, 0);
  }

  void d_gauge() {
  var zone = floor(cl(pos * 5, 0, 4.99));
  var cols = [0x7a68f0, 0x4f8fe8, 0x2fc4c8, 0x45d49a, 0xf5c04a];
  var faces = [0x9d90ff, 0x63b3ff, 0x3ed6c8, 0x6fe0a0, 0xa6dc72];
  var word = zone == 0 ? 'Awful' : (zone == 1 ? 'Bad' : (zone == 2 ? 'Okay' : (zone == 3 ? 'Good' : 'Love it!')));
  for (var i = 0; i < 5; i++) {
    var on1 = i == zone;
    if (on1) { blur(5); arc(88, 124, 66, pi + i * pi / 5 + 0.05, pi / 5 - 0.1, cols[i], 0.6, 10); blur(0); }
    arc(88, 124, 66, pi + i * pi / 5 + 0.05, pi / 5 - 0.1, cols[i], on1 ? 1.0 : 0.38, on1 ? 11.0 : 9.0);
  }
  var bob = sin(t * 2.4) * 1.2;
  var mood = cl((pos - 0.5) * 2.2, 0 - 1, 1);
  circle(88, 92 + bob, 17, faces[zone], 1);
  circle(82, 87 + bob, 2.2, 0x1b1830, 1); circle(94, 87 + bob, 2.2, 0x1b1830, 1);
  curve(80, 98 + bob - mood * 2, 84, 98 + bob + mood * 7, 92, 98 + bob + mood * 7, 96, 98 + bob - mood * 2, 0x1b1830, 1, 2.2);
  var an = pi + cl(pos, 0, 1) * pi;
  var tx = 88 + cos(an) * 64;
  var ty = 124 + sin(an) * 64;
  blur(3); line(88, 127, tx, ty + 3, 0x000000, dark ? 0.4 : 0.15, 4); blur(0);
  line(88, 124, tx, ty, ink(), 1, 3.5);
  circle(88, 124, 7, ink(), 1);
  circle(tx, ty, 9, 0xffffff, 0.35); ring(tx, ty, 9, ink(), 1, 2); circle(tx, ty, 3, cols[zone], 1);
  sans(word, 196, 92, 15, textCol(cols[zone]), 1, 1);
  sans('Your mood', 196, 111, 9.5, soft(), 1, 0);
  }

  void d_fly() {
  var land = val > 0 ? cl((s - 1.15) / 0.35, 0, 1) : 0.0;
  var before = old / 10.0;
  var after = (before * hit + val) / (hit + 1);
  var shown = lerp(before, val > 0 ? after : before, ease(land));
  box(12, 28, 216, 38, 12, chipCol(), 0.75);
  box(22, 37, 17, 20, 4, 0x7a68f0, 1); ring(40, 47, 5, 0x7a68f0, 1, 2.4);
  left(t1, 52, 47, 12, ink(), 1, 1);
  var pulse = 1 + sin(land * pi) * 0.5;
  star(156, 46, 8 * pulse, 1, 0);
  left(fix1(shown), 169, 47, 12.5, ink(), 1, 1);
  var count = join2('(', join2(hit + (land > 0.5 ? 1 : 0), ')'));
  left(count, 218 - wid(count, 9, 0), 47, 9, soft(), 1, 0);
  left('Rate it', 18, 110, 11, soft(), 1, 0);
  for (var i = 0; i < 5; i++) { hopStar(84 + i * 32, 110, 13, i, 0 - 1); }
  var u = val > 0 ? (s - 0.55) / 0.6 : 0.0;
  if (u > 0 && u < 1) {
    var e = ease(u);
    var x0 = 84 + (val - 1) * 32;
    var x = lerp(x0, 156, e) + sin(e * pi) * 22;
    var y = lerp(110, 46, e);
    for (var j = 1; j < 5; j++) {
      var e2 = ease(u - j * 0.06);
      circle(lerp(x0, 156, e2) + sin(e2 * pi) * 22, lerp(110, 46, e2), 2.6 - j * 0.4, 0xffc03a, 0.6 - j * 0.12);
    }
    star(x, y, 12 - e * 4, 1, e * pi * 2);
  }
  if (val > 0) { sparks(156, 46, (s - 1.15) / 0.6); }
  }

  void d_tags() {
  for (var i = 0; i < 5; i++) { hopStar(72 + i * 24, 40, 10.5, i, 0 - 1); }
  var shownQ = val > 0 ? cl((s - 0.25) / 0.3, 0, 1) : 0.0;
  sans(val > 0 ? t1 : 'Tap a star', 120, 74 + (1 - shownQ) * (val > 0 ? 6 : 0), 11, soft(), val > 0 ? shownQ : 1.0, 1);
  var total = 0.0;
  var wds = [];
  for (var j = 0; j < tags.length; j++) {
    var wd = wid(tags[j], 11, 1) + 20 + 13 * w[j];
    push(wds, wd);
    total += wd + 7;
  }
  var fit = min(1, 228 / max(1, total - 7));
  var x = 120 - (total - 7) * fit / 2;
  for (var k = 0; k < tags.length; k++) {
    var wd = wds[k] * fit;
    hits[k] = x;
    hits[k + 1] = x + wd;
    var show = val > 0 ? cl((s - 0.35 - k * 0.1) / 0.35, 0, 1) : 0.0;
    if (show > 0) {
      var pop1 = easeBack(show) * (1 + sin(w[k] * pi) * 0.1);
      save(); move(x + wd / 2, 105); zoom(pop1 * fit, pop1);
      var half = wds[k] / 2;
      box(0 - half, 0 - 13, half * 2, 26, 13, chipCol(), 1);
      boxLine(0 - half, 0 - 13, half * 2, 26, 13, soft(), 0.25, 1);
      if (w[k] > 0) {
        blur(6); box(0 - half, 0 - 10, half * 2, 24, 12, 0x4f8cff, 0.45 * w[k]); blur(0);
        lg(0 - half, 0, half, 0, [0x7b5cf5, 0x2fa8ee], [w[k], w[k]], [0, 1]);
        box(0 - half, 0 - 13, half * 2, 26, 13, -1, 1);
        var m = cl(w[k] * 1.6 - 0.4, 0, 1);
        poly2([0 - half + 9, 0, 0 - half + 12.5, 3.5 * m, 0 - half + 12.5 + 6 * m, 3.5 * m - 7 * m], 0xffffff, w[k], 1.8);
      }
      sans(tags[k], 6.5 * w[k], 0, 11, mix(ink(), 0xffffff, w[k]), 1, 1);
      restore();
    }
    x += wd + 7 * fit;
  }
  }

  void d_scorewheel() {
  var now = floor(cl(pos, 1, 10) + 0.5);
  var col = now < 4 ? 0xf2618f : (now < 6 ? 0x55a9f8 : (now < 9 ? 0x2fc4d8 : 0x3ed6ae));
  var word = now < 4 ? 'Poor' : (now < 6 ? 'Fair' : (now < 9 ? 'Good' : 'Great!'));
  blur(7); box(48, 69, 80, 32, 10, col, 0.35); blur(0);
  box(48, 69, 80, 32, 10, dark ? 0x201d30 : 0xffffff, 1);
  boxLine(48, 69, 80, 32, 10, col, 1, 1.8);
  var base = floor(pos);
  for (var i = 0 - 2; i < 4; i++) {
    var n = base + i;
    if (n >= 1 && n <= 10) {
      var off = n - pos;
      var far = min(1, abs(off) / 2.4);
      var tilt = cl(off * 0.55, 0 - 1.45, 1.45);
      save(); move(88, 85 + sin(tilt) * 62); zoom(1 - far * 0.18, max(0.2, cos(tilt)));
      sans(str(n), 0, 0, 20 - 4 * min(1, abs(off)), mix(ink(), soft(), min(1, abs(off))), 1 - far * 0.75, 1);
      restore();
    }
  }
  sans(word, 176, 79, 16, textCol(col), 1, 1);
  sans('out of 10', 176, 98, 9.5, soft(), 1, 0);
  }

  void draw(String key) {
    switch (key) {
      case 'bounce':
        d_bounce();
      case 'scorepill':
        d_scorepill();
      case 'gauge':
        d_gauge();
      case 'fly':
        d_fly();
      case 'tags':
        d_tags();
      case 'scorewheel':
        d_scorewheel();
    }
  }
}
