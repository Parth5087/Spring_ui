/// Generates the Spring UI example app icon and app name for iOS and
/// Android.
///
/// The platform folders (`ios/`, `android/`) live on each developer's
/// machine and are not committed to this repository, and the icon PNGs
/// are binary, so this dependency-free script renders the icon from
/// code and writes every required size straight into the local
/// platform folders. It also sets the display name to "Spring UI" in
/// `ios/Runner/Info.plist` and `android/app/src/main/AndroidManifest.xml`.
///
/// Run it once after `git pull` (and again whenever the platform
/// folders are regenerated):
///
/// ```sh
/// cd example
/// dart tool/generate_app_icon.dart
/// flutter run --release
/// ```
///
/// Design: "Midnight Frost S" — a bold icy-blue S with a bright blue
/// dot on a frosted-glass tile (shine rim, diagonal sheen, top glow)
/// over a deep midnight-navy gradient. Readable at home-screen size.
/// The same artwork is kept as vector source in
/// `assets/icon/spring_ui_icon.svg`.
import 'dart:io';
import 'dart:math' as math;

// ---------------------------------------------------------------------------
// Small colour helpers. Colours are [r, g, b, a] with 0-255 channels.
// ---------------------------------------------------------------------------

List<double> _lerp(List<double> a, List<double> b, double t) {
  return <double>[
    a[0] + (b[0] - a[0]) * t,
    a[1] + (b[1] - a[1]) * t,
    a[2] + (b[2] - a[2]) * t,
    a[3] + (b[3] - a[3]) * t,
  ];
}

/// Paints [src] over [dst] (source-over, both straight alpha).
List<double> _over(List<double> dst, List<double> src) {
  final double sa = src[3] / 255.0;
  final double da = dst[3] / 255.0;
  final double outA = sa + da * (1.0 - sa);
  if (outA <= 0.0) return <double>[0, 0, 0, 0];
  return <double>[
    (src[0] * sa + dst[0] * da * (1.0 - sa)) / outA,
    (src[1] * sa + dst[1] * da * (1.0 - sa)) / outA,
    (src[2] * sa + dst[2] * da * (1.0 - sa)) / outA,
    outA * 255.0,
  ];
}

double _smooth(double edge0, double edge1, double x) {
  double t = (x - edge0) / (edge1 - edge0);
  if (t < 0.0) t = 0.0;
  if (t > 1.0) t = 1.0;
  return t * t * (3.0 - 2.0 * t);
}

// ---------------------------------------------------------------------------
// Icon artwork, drawn in a 1024 x 1024 design space.
// ---------------------------------------------------------------------------

const List<double> _midnightDeep = <double>[3, 18, 38, 255]; // #031226
const List<double> _midnight = <double>[6, 32, 61, 255]; // #06203D
const List<double> _midnightBlue = <double>[10, 52, 96, 255]; // #0A3460
const List<double> _glowBlue = <double>[28, 92, 160, 255]; // #1C5CA0
const List<double> _white = <double>[255, 255, 255, 255];
const List<double> _sTop = <double>[168, 212, 255, 255]; // #A8D4FF
const List<double> _sBottom = <double>[96, 164, 250, 255]; // #60A4FA
const List<double> _dotBlue = <double>[56, 168, 245, 255]; // #38A8F5

/// Centreline control points of the bold S, drawn as a Catmull-Rom
/// spline stroked 112 wide: top terminal right, bottom terminal
/// left, spanning roughly x 319..706, y 276..746.
const List<List<double>> _sPoints = <List<double>>[
  <double>[590, 365],
  <double>[480, 332],
  <double>[395, 365],
  <double>[375, 450],
  <double>[445, 515],
  <double>[565, 545],
  <double>[650, 595],
  <double>[645, 660],
  <double>[550, 690],
  <double>[450, 675],
  <double>[410, 650],
];

List<double> _sPoint(double t) {
  final int segments = _sPoints.length - 1;
  final double scaled = t * segments;
  final int i = math.min(segments - 1, scaled.floor());
  final double u = scaled - i;
  List<double> at(int index) =>
      _sPoints[math.max(0, math.min(_sPoints.length - 1, index))];
  final List<double> p0 = at(i - 1);
  final List<double> p1 = at(i);
  final List<double> p2 = at(i + 1);
  final List<double> p3 = at(i + 2);
  double axis(int a) =>
      0.5 *
      (2 * p1[a] +
          (-p0[a] + p2[a]) * u +
          (2 * p0[a] - 5 * p1[a] + 4 * p2[a] - p3[a]) * u * u +
          (-p0[a] + 3 * p1[a] - 3 * p2[a] + p3[a]) * u * u * u);
  return <double>[axis(0), axis(1)];
}

// S coverage is rasterised by stamping discs along the spline:
// a signed-distance approximation of a steep stroke flattens into
// a ribbon, stamping keeps the true round stroke.
List<double>? _sCover;
List<double>? _shadowCover;

void _stamp(List<double> buffer, double cx, double cy, double radius,
    double soft) {
  final int x0 = math.max(0, (cx - radius - soft - 1).floor());
  final int x1 = math.min(1023, (cx + radius + soft + 1).ceil());
  final int y0 = math.max(0, (cy - radius - soft - 1).floor());
  final int y1 = math.min(1023, (cy + radius + soft + 1).ceil());
  for (int py = y0; py <= y1; py++) {
    for (int px = x0; px <= x1; px++) {
      final double dx = px + 0.5 - cx;
      final double dy = py + 0.5 - cy;
      final double d = math.sqrt(dx * dx + dy * dy) - radius;
      final double coverage = 1.0 - _smooth(-soft, soft, d);
      final int i = py * 1024 + px;
      if (coverage > buffer[i]) buffer[i] = coverage;
    }
  }
}

void _buildSBuffers() {
  if (_sCover != null) return;
  final List<double> s = List<double>.filled(1024 * 1024, 0.0);
  final List<double> shadow = List<double>.filled(1024 * 1024, 0.0);
  for (int i = 0; i <= 3000; i++) {
    final List<double> point = _sPoint(i / 3000.0);
    _stamp(s, point[0], point[1], 56.0, 1.6);
    if (i % 4 == 0) _stamp(shadow, point[0], point[1] + 14.0, 58.0, 16.0);
  }
  // Dot shadow joins the S shadow.
  _stamp(shadow, 759.0, 257.0, 48.0, 14.0);
  _sCover = s;
  _shadowCover = shadow;
}

/// Bilinear sample of a 1024 coverage buffer at design coordinates.
double _sample(List<double> buffer, double x, double y) {
  final double fx = (x - 0.5).clamp(0.0, 1022.0).toDouble();
  final double fy = (y - 0.5).clamp(0.0, 1022.0).toDouble();
  final int x0 = fx.floor();
  final int y0 = fy.floor();
  final double tx = fx - x0;
  final double ty = fy - y0;
  final double top =
      buffer[y0 * 1024 + x0] * (1.0 - tx) + buffer[y0 * 1024 + x0 + 1] * tx;
  final double bottom = buffer[(y0 + 1) * 1024 + x0] * (1.0 - tx) +
      buffer[(y0 + 1) * 1024 + x0 + 1] * tx;
  return top * (1.0 - ty) + bottom * ty;
}

/// Signed distance to the frosted-glass tile: a rounded rect inset
/// 118 with corner radius 190, centred on the icon.
double _tileDistance(double x, double y) {
  final double qx = (x - 512.0).abs() - (394.0 - 190.0);
  final double qy = (y - 512.0).abs() - (394.0 - 190.0);
  final double ax = math.max(qx, 0.0);
  final double ay = math.max(qy, 0.0);
  return math.sqrt(ax * ax + ay * ay) +
      math.min(math.max(qx, qy), 0.0) -
      190.0;
}

/// Renders one pixel at design coordinates (x, y).
/// [foregroundOnly] renders the transparent adaptive-icon foreground
/// (the S and dot only, no background or glass tile).
List<double> _pixel(double x, double y, bool foregroundOnly) {
  List<double> col = <double>[0, 0, 0, 0];

  if (!foregroundOnly) {
    // Deep midnight-navy gradient with a soft blue glow top-left.
    // Full-bleed: iOS/Android apply their own mask.
    final double t = (x / 1024.0) * 0.3 + (y / 1024.0) * 0.7;
    col = t < 0.5
        ? _lerp(_midnightDeep, _midnight, t * 2.0)
        : _lerp(_midnight, _midnightBlue, (t - 0.5) * 2.0);
    final double glowD =
        math.sqrt(math.pow(x - 330.0, 2) + math.pow(y - 240.0, 2)) / 820.0;
    final double glow = math.pow(math.max(0.0, 1.0 - glowD), 2).toDouble();
    col = _lerp(col, _glowBlue, glow * 0.5);

    // Frosted-glass tile: pale frost at the top deepening below,
    // a diagonal sheen band and a soft top glow, shine rim on the
    // edge (bright at the top, softer at the bottom).
    final double tileD = _tileDistance(x, y);
    final double tile = 1.0 - _smooth(-1.5, 1.5, tileD);
    if (tile > 0.0) {
      final double fy = ((y - 118.0) / 788.0).clamp(0.0, 1.0).toDouble();
      List<double> frost = _lerp(<double>[105, 145, 190, 255],
          <double>[30, 62, 105, 255], fy);
      final double band = math.exp(-math.pow((x * 0.55 + y * 0.35 - 520.0) / 190.0, 2).toDouble());
      frost = _lerp(frost, _white, band * 0.12);
      final double topGlowD =
          math.sqrt(math.pow(x - 512.0, 2) + math.pow(y - 150.0, 2)) / 560.0;
      final double topGlow =
          math.pow(math.max(0.0, 1.0 - topGlowD), 2).toDouble();
      frost = _lerp(frost, _white, topGlow * 0.16);
      col = _lerp(col, frost, tile * 0.48);
    }
    final double rim = math.exp(-tileD.abs() / 2.2) * (0.6 - 0.35 * (y / 1024.0));
    col = _over(col, <double>[224, 240, 255, 255.0 * rim]);
  }

  // Soft shadow under the S and dot, for a little depth.
  final double shadow = _sample(_shadowCover!, x, y);
  col = _over(col, <double>[0, 8, 24, 110.0 * shadow]);

  // The icy-blue S, lighter at the top.
  final double sT = ((y - 280.0) / 455.0).clamp(0.0, 1.0).toDouble();
  final List<double> sCol = _lerp(_sTop, _sBottom, sT);
  sCol[3] = 255.0 * _sample(_sCover!, x, y);
  col = _over(col, sCol);

  // Bright blue dot top-right with a white highlight.
  final double dotD =
      math.sqrt(math.pow(x - 759.0, 2) + math.pow(y - 243.0, 2)) - 47.0;
  final double dot = 1.0 - _smooth(-1.6, 1.6, dotD);
  col = _over(col, <double>[_dotBlue[0], _dotBlue[1], _dotBlue[2], 255.0 * dot]);
  final double hiD =
      math.sqrt(math.pow(x - 748.0, 2) + math.pow(y - 226.0, 2)) - 12.0;
  final double hi = 1.0 - _smooth(-1.6, 1.6, hiD);
  col = _over(col, <double>[255, 255, 255, 255.0 * hi]);

  return col;
}

/// Renders the 1024 master as RGBA bytes. For the adaptive-icon
/// foreground the artwork is scaled into the centre safe zone.
List<int> _renderMaster(bool foregroundOnly) {
  _buildSBuffers();
  const int size = 1024;
  final List<int> rgba = List<int>.filled(size * size * 4, 0);
  final double scale = foregroundOnly ? 0.72 : 1.0;
  for (int py = 0; py < size; py++) {
    for (int px = 0; px < size; px++) {
      // Map pixel to design space (foreground shrinks into safe zone).
      final double dx = 512.0 + (px + 0.5 - 512.0) / scale;
      final double dy = 512.0 + (py + 0.5 - 512.0) / scale;
      final List<double> col = _pixel(dx, dy, foregroundOnly);
      final int i = (py * size + px) * 4;
      rgba[i] = col[0].round().clamp(0, 255).toInt();
      rgba[i + 1] = col[1].round().clamp(0, 255).toInt();
      rgba[i + 2] = col[2].round().clamp(0, 255).toInt();
      rgba[i + 3] = col[3].round().clamp(0, 255).toInt();
    }
  }
  return rgba;
}

/// Box-downscales the 1024 master to [size] x [size] RGBA bytes.
List<int> _downscale(List<int> master, int size) {
  const int masterSize = 1024;
  final List<int> out = List<int>.filled(size * size * 4, 0);
  for (int py = 0; py < size; py++) {
    final int y0 = py * masterSize ~/ size;
    final int y1 = math.max(y0 + 1, (py + 1) * masterSize ~/ size);
    for (int px = 0; px < size; px++) {
      final int x0 = px * masterSize ~/ size;
      final int x1 = math.max(x0 + 1, (px + 1) * masterSize ~/ size);
      double r = 0, g = 0, b = 0, a = 0;
      int count = 0;
      for (int y = y0; y < y1; y++) {
        for (int x = x0; x < x1; x++) {
          final int i = (y * masterSize + x) * 4;
          // Premultiply so transparent pixels do not bleed colour.
          final double alpha = master[i + 3] / 255.0;
          r += master[i] * alpha;
          g += master[i + 1] * alpha;
          b += master[i + 2] * alpha;
          a += master[i + 3];
          count++;
        }
      }
      final int o = (py * size + px) * 4;
      final double meanA = a / count;
      if (meanA > 0.5) {
        final double un = 255.0 / meanA;
        out[o] = (r / count * un).round().clamp(0, 255).toInt();
        out[o + 1] = (g / count * un).round().clamp(0, 255).toInt();
        out[o + 2] = (b / count * un).round().clamp(0, 255).toInt();
      }
      out[o + 3] = meanA.round().clamp(0, 255).toInt();
    }
  }
  return out;
}

// ---------------------------------------------------------------------------
// Minimal PNG encoder (RGBA, filter none, zlib via dart:io).
// ---------------------------------------------------------------------------

final List<int> _crcTable = _buildCrcTable();

List<int> _buildCrcTable() {
  final List<int> table = List<int>.filled(256, 0);
  for (int n = 0; n < 256; n++) {
    int c = n;
    for (int k = 0; k < 8; k++) {
      c = (c & 1) != 0 ? 0xEDB88320 ^ (c >> 1) : c >> 1;
    }
    table[n] = c;
  }
  return table;
}

int _crc32(List<int> bytes) {
  int crc = 0xFFFFFFFF;
  for (final int byte in bytes) {
    crc = _crcTable[(crc ^ byte) & 0xFF] ^ (crc >> 8);
  }
  return crc ^ 0xFFFFFFFF;
}

void _writeChunk(List<int> out, String type, List<int> data) {
  final int length = data.length;
  out.addAll(<int>[
    (length >> 24) & 0xFF,
    (length >> 16) & 0xFF,
    (length >> 8) & 0xFF,
    length & 0xFF,
  ]);
  final List<int> typeAndData = <int>[...type.codeUnits, ...data];
  out.addAll(typeAndData);
  final int crc = _crc32(typeAndData);
  out.addAll(<int>[
    (crc >> 24) & 0xFF,
    (crc >> 16) & 0xFF,
    (crc >> 8) & 0xFF,
    crc & 0xFF,
  ]);
}

List<int> _encodePng(List<int> rgba, int size) {
  final List<int> raw = <int>[];
  for (int py = 0; py < size; py++) {
    raw.add(0); // filter: none
    raw.addAll(rgba.sublist(py * size * 4, (py + 1) * size * 4));
  }
  final List<int> png = <int>[137, 80, 78, 71, 13, 10, 26, 10];
  _writeChunk(png, 'IHDR', <int>[
    (size >> 24) & 0xFF, (size >> 16) & 0xFF, (size >> 8) & 0xFF, size & 0xFF,
    (size >> 24) & 0xFF, (size >> 16) & 0xFF, (size >> 8) & 0xFF, size & 0xFF,
    8, // bit depth
    6, // colour type: RGBA
    0, 0, 0,
  ]);
  _writeChunk(png, 'IDAT', ZLibEncoder().convert(raw));
  _writeChunk(png, 'IEND', <int>[]);
  return png;
}

// ---------------------------------------------------------------------------
// Platform writers.
// ---------------------------------------------------------------------------

void _writePng(String path, List<int> master, int size) {
  final File file = File(path);
  file.parent.createSync(recursive: true);
  file.writeAsBytesSync(_encodePng(_downscale(master, size), size));
}

/// iOS: every AppIcon size plus Contents.json, and the display name.
void _writeIos(String exampleDir, List<int> master) {
  final String iconDir =
      '$exampleDir/ios/Runner/Assets.xcassets/AppIcon.appiconset';
  // [idiom, point size, scale, pixel size]
  final List<List<Object>> icons = <List<Object>>[
    <Object>['iphone', '20', '2x', 40],
    <Object>['iphone', '20', '3x', 60],
    <Object>['iphone', '29', '2x', 58],
    <Object>['iphone', '29', '3x', 87],
    <Object>['iphone', '40', '2x', 80],
    <Object>['iphone', '40', '3x', 120],
    <Object>['iphone', '60', '2x', 120],
    <Object>['iphone', '60', '3x', 180],
    <Object>['ipad', '20', '1x', 20],
    <Object>['ipad', '20', '2x', 40],
    <Object>['ipad', '29', '1x', 29],
    <Object>['ipad', '29', '2x', 58],
    <Object>['ipad', '40', '1x', 40],
    <Object>['ipad', '40', '2x', 80],
    <Object>['ipad', '76', '1x', 76],
    <Object>['ipad', '76', '2x', 152],
    <Object>['ipad', '83.5', '2x', 167],
    <Object>['ios-marketing', '1024', '1x', 1024],
  ];
  final StringBuffer contents = StringBuffer('{\n  "images" : [\n');
  for (int i = 0; i < icons.length; i++) {
    final String idiom = icons[i][0] as String;
    final String points = icons[i][1] as String;
    final String scale = icons[i][2] as String;
    final int pixels = icons[i][3] as int;
    final String name = 'Icon-App-${points}x$points@$scale.png';
    _writePng('$iconDir/$name', master, pixels);
    contents.write('    {\n'
        '      "size" : "${points}x$points",\n'
        '      "idiom" : "$idiom",\n'
        '      "filename" : "$name",\n'
        '      "scale" : "$scale"\n'
        '    }${i == icons.length - 1 ? '' : ','}\n');
  }
  contents.write('  ],\n'
      '  "info" : {\n'
      '    "version" : 1,\n'
      '    "author" : "xcode"\n'
      '  }\n'
      '}\n');
  File('$iconDir/Contents.json').writeAsStringSync(contents.toString());

  // Display name shown under the icon on the home screen.
  final File plist = File('$exampleDir/ios/Runner/Info.plist');
  if (plist.existsSync()) {
    String text = plist.readAsStringSync();
    final RegExp displayName =
        RegExp(r'(<key>CFBundleDisplayName</key>\s*<string>)[^<]*(</string>)');
    if (displayName.hasMatch(text)) {
      text = text.replaceFirstMapped(
          displayName, (Match m) => '${m.group(1)}Spring UI${m.group(2)}');
    } else {
      text = text.replaceFirst('<dict>',
          '<dict>\n\t<key>CFBundleDisplayName</key>\n\t<string>Spring UI</string>');
    }
    plist.writeAsStringSync(text);
  }
  stdout.writeln('iOS: AppIcon (${icons.length} sizes) + name "Spring UI" set.');
}

/// Android: legacy launcher PNGs, adaptive icon, and the app label.
void _writeAndroid(
    String exampleDir, List<int> master, List<int> foreground) {
  final String resDir = '$exampleDir/android/app/src/main/res';
  const Map<String, int> legacy = <String, int>{
    'mdpi': 48,
    'hdpi': 72,
    'xhdpi': 96,
    'xxhdpi': 144,
    'xxxhdpi': 192,
  };
  const Map<String, int> adaptive = <String, int>{
    'mdpi': 108,
    'hdpi': 162,
    'xhdpi': 216,
    'xxhdpi': 324,
    'xxxhdpi': 432,
  };
  legacy.forEach((String density, int size) {
    _writePng('$resDir/mipmap-$density/ic_launcher.png', master, size);
  });
  adaptive.forEach((String density, int size) {
    _writePng(
        '$resDir/mipmap-$density/ic_launcher_foreground.png', foreground, size);
  });

  final Directory anyDpi = Directory('$resDir/mipmap-anydpi-v26')
    ..createSync(recursive: true);
  File('${anyDpi.path}/ic_launcher.xml').writeAsStringSync(
      '<?xml version="1.0" encoding="utf-8"?>\n'
      '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
      '    <background android:drawable="@color/ic_launcher_background"/>\n'
      '    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n'
      '</adaptive-icon>\n');
  final Directory values = Directory('$resDir/values')
    ..createSync(recursive: true);
  File('${values.path}/ic_launcher_colors.xml').writeAsStringSync(
      '<?xml version="1.0" encoding="utf-8"?>\n'
      '<resources>\n'
      '    <color name="ic_launcher_background">#06203D</color>\n'
      '</resources>\n');

  // App label shown under the icon on the home screen.
  final File manifest =
      File('$exampleDir/android/app/src/main/AndroidManifest.xml');
  if (manifest.existsSync()) {
    String text = manifest.readAsStringSync();
    text = text.replaceFirst(
        RegExp(r'android:label="[^"]*"'), 'android:label="Spring UI"');
    if (!text.contains('android:icon=')) {
      text = text.replaceFirst('android:label="Spring UI"',
          'android:label="Spring UI"\n        android:icon="@mipmap/ic_launcher"');
    }
    manifest.writeAsStringSync(text);
  }
  stdout.writeln(
      'Android: launcher + adaptive icon + label "Spring UI" set.');
}

void main() {
  // Accept being run from example/ or from the package root.
  String exampleDir = Directory.current.path;
  if (!Directory('$exampleDir/ios').existsSync() &&
      Directory('$exampleDir/example/ios').existsSync()) {
    exampleDir = '$exampleDir/example';
  }
  final bool hasIos = Directory('$exampleDir/ios').existsSync();
  final bool hasAndroid = Directory('$exampleDir/android').existsSync();
  if (!hasIos && !hasAndroid) {
    stderr.writeln('No ios/ or android/ folder found in $exampleDir.\n'
        'Generate the platform folders first (back up lib/main.dart), '
        'then run this script again:\n'
        '  cd example\n'
        '  flutter create --platforms=ios,android .\n'
        '  dart tool/generate_app_icon.dart');
    exitCode = 1;
    return;
  }

  stdout.writeln('Rendering Spring UI app icon (1024 master)...');
  final List<int> master = _renderMaster(false);
  final List<int> foreground = _renderMaster(true);
  if (hasIos) _writeIos(exampleDir, master);
  if (hasAndroid) _writeAndroid(exampleDir, master, foreground);
  stdout.writeln('Done. Run: flutter run --release');
}
