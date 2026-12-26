import 'package:flutter/material.dart';

import 'spring_colors.dart';

/// A named colour palette preset: six shades from dark to light, plus
/// the working colours widgets need (primary, deep, accent and
/// background tints for both themes).
///
/// Wrap your app in [SpringPaletteScope] with a palette from
/// [SpringPalettes] and every widget that paints with the brand
/// gradient recolors to match:
///
/// ```dart
/// SpringPaletteScope(
///   palette: SpringPalettes.midnightEmerald,
///   child: MaterialApp(...),
/// )
/// ```
///
/// Without a scope, widgets use [SpringPalettes.springBlue], the
/// default Spring UI brand blue.
class SpringPalette {
  /// Creates a palette. [shades] must hold six colours, darkest first.
  const SpringPalette({
    required this.name,
    required this.description,
    required this.shades,
    required this.primary,
    required this.deep,
    required this.accent,
  });

  /// Display name, for example "Midnight Emerald".
  final String name;

  /// One-line description of the mood.
  final String description;

  /// Six shades, darkest first, lightest last.
  final List<Color> shades;

  /// Main brand colour: buttons, selected states, gradient start.
  final Color primary;

  /// Deeper partner colour: gradient end, pressed states.
  final Color deep;

  /// Warm highlight for badges, stars and small accents.
  final Color accent;

  /// Background tint for dark (night) theme.
  Color get backgroundDark => shades.first;

  /// Background tint for light (day) theme.
  Color get backgroundLight => shades.last;

  /// Builds a palette from a single brand [color]: it becomes
  /// [primary], a darker shade becomes [deep], and the six [shades]
  /// step from near-black to near-white through [color]. This powers
  /// the per-widget `color:` parameter on navigation bars, tabs and
  /// toggles, so one colour recolors a widget completely.
  factory SpringPalette.fromColor(Color color) {
    final hsl = HSLColor.fromColor(color);
    Color at(double lightness) =>
        hsl.withLightness(lightness.clamp(0.0, 1.0)).toColor();
    return SpringPalette(
      name: 'Custom',
      description: 'Derived from a single colour',
      shades: [
        at(0.06),
        at(0.14),
        at(0.28),
        color,
        at(0.78),
        at(0.95),
      ],
      primary: color,
      deep: at((hsl.lightness - 0.16).clamp(0.04, 1.0)),
      accent: SpringColors.accent,
    );
  }

  /// The signature gradient, [primary] flowing into [deep].
  LinearGradient get flood => LinearGradient(
        colors: [primary, deep],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  @override
  bool operator ==(Object other) =>
      other is SpringPalette && other.name == name;

  @override
  int get hashCode => name.hashCode;
}

/// The thirty-six built-in [SpringPalette] presets.
///
/// [springBlue] is the default brand palette. The rest are tasteful
/// six-shade sets in the spirit of modern UI palette boards — deep
/// midnight tones, earthy neutrals and vivid jewel colours — each
/// tuned to work in both dark and light themes.
class SpringPalettes {
  SpringPalettes._();

  /// The default Spring UI brand blue.
  static const SpringPalette springBlue = SpringPalette(
    name: 'Spring Blue',
    description: 'The signature Spring UI blue',
    shades: [
      Color(0xFF071A33),
      SpringColors.navy,
      SpringColors.deep,
      SpringColors.primary,
      Color(0xFF9CC2FF),
      Color(0xFFEAF2FF),
    ],
    primary: SpringColors.primary,
    deep: SpringColors.deep,
    accent: SpringColors.accent,
  );

  /// Deep midnight blues fading to pale ice.
  static const SpringPalette midnightBlue = SpringPalette(
    name: 'Midnight Blue',
    description: 'Cool blues from near-black to pale ice',
    shades: [
      Color(0xFF111522),
      Color(0xFF1E263B),
      Color(0xFF303D59),
      Color(0xFF536684),
      Color(0xFF98A9C4),
      Color(0xFFDCE3EF),
    ],
    primary: Color(0xFF536684),
    deep: Color(0xFF303D59),
    accent: Color(0xFFE8B44A),
  );

  /// Burgundy and wine softening into blush pink.
  static const SpringPalette rosewood = SpringPalette(
    name: 'Rosewood',
    description: 'Burgundy wine softening into blush',
    shades: [
      Color(0xFF1D1015),
      Color(0xFF421B29),
      Color(0xFF702B40),
      Color(0xFFA64C61),
      Color(0xFFD28B96),
      Color(0xFFF1DDE0),
    ],
    primary: Color(0xFFA64C61),
    deep: Color(0xFF702B40),
    accent: Color(0xFFE8B44A),
  );

  /// Forest green easing into warm sand and cream.
  static const SpringPalette sageSand = SpringPalette(
    name: 'Sage & Sand',
    description: 'Forest green easing into warm sand',
    shades: [
      Color(0xFF17251F),
      Color(0xFF344B3A),
      Color(0xFF65745A),
      Color(0xFFA6A078),
      Color(0xFFD6C99A),
      Color(0xFFF1EBDD),
    ],
    primary: Color(0xFF65745A),
    deep: Color(0xFF344B3A),
    accent: Color(0xFFD9A441),
  );

  /// Warm coffee browns lightening to taupe.
  static const SpringPalette mochaEarth = SpringPalette(
    name: 'Mocha Earth',
    description: 'Coffee browns lightening to taupe',
    shades: [
      Color(0xFF211B1A),
      Color(0xFF382A28),
      Color(0xFF60433D),
      Color(0xFF916B60),
      Color(0xFFC1A094),
      Color(0xFFE8D8CE),
    ],
    primary: Color(0xFF916B60),
    deep: Color(0xFF60433D),
    accent: Color(0xFFD98E4A),
  );

  /// Rich emerald green with a mint glow.
  static const SpringPalette midnightEmerald = SpringPalette(
    name: 'Midnight Emerald',
    description: 'A rich, modern green palette',
    shades: [
      Color(0xFF061F1A),
      Color(0xFF0C3B32),
      Color(0xFF12705C),
      Color(0xFF1FA37F),
      Color(0xFF6FD3AE),
      Color(0xFFE2F5EC),
    ],
    primary: Color(0xFF1FA37F),
    deep: Color(0xFF12705C),
    accent: Color(0xFFF5B921),
  );

  /// Warm coral and peach over deep plum-brown.
  static const SpringPalette sunsetCoral = SpringPalette(
    name: 'Sunset Coral',
    description: 'Warm coral melting into peach',
    shades: [
      Color(0xFF2A1215),
      Color(0xFF5C2430),
      Color(0xFF9E3B47),
      Color(0xFFE86A5E),
      Color(0xFFF6A57F),
      Color(0xFFFFE9DD),
    ],
    primary: Color(0xFFE86A5E),
    deep: Color(0xFF9E3B47),
    accent: Color(0xFFF5B921),
  );

  /// Glacial blues and bright arctic cyan.
  static const SpringPalette arcticIce = SpringPalette(
    name: 'Arctic Ice',
    description: 'Glacial blue with a bright cyan edge',
    shades: [
      Color(0xFF0A1E2E),
      Color(0xFF14425E),
      Color(0xFF2A7CA5),
      Color(0xFF5FB8D6),
      Color(0xFFA8DFF0),
      Color(0xFFEAF7FB),
    ],
    primary: Color(0xFF2A7CA5),
    deep: Color(0xFF14425E),
    accent: Color(0xFFF59E0B),
  );

  /// Regal sapphire blue with a golden accent.
  static const SpringPalette royalSapphire = SpringPalette(
    name: 'Royal Sapphire',
    description: 'Regal sapphire with a golden accent',
    shades: [
      Color(0xFF0A1230),
      Color(0xFF16266B),
      Color(0xFF2447B8),
      Color(0xFF3E6BE0),
      Color(0xFF8AA8F5),
      Color(0xFFE8EEFF),
    ],
    primary: Color(0xFF3E6BE0),
    deep: Color(0xFF2447B8),
    accent: Color(0xFFF5B921),
  );

  /// Champagne gold over deep espresso brown.
  static const SpringPalette champagneGold = SpringPalette(
    name: 'Champagne Gold',
    description: 'Champagne gold over deep espresso',
    shades: [
      Color(0xFF241A0E),
      Color(0xFF4A3517),
      Color(0xFF8A6420),
      Color(0xFFC49A3F),
      Color(0xFFE3C87E),
      Color(0xFFFBF3DE),
    ],
    primary: Color(0xFFC49A3F),
    deep: Color(0xFF8A6420),
    accent: Color(0xFF7A4A21),
  );

  /// Muted dusty rose with a copper warmth.
  static const SpringPalette dustyRose = SpringPalette(
    name: 'Dusty Rose',
    description: 'Muted rose with a copper warmth',
    shades: [
      Color(0xFF2A1A20),
      Color(0xFF4E2E3A),
      Color(0xFF8A5568),
      Color(0xFFB98A9B),
      Color(0xFFDDB8C4),
      Color(0xFFF9EEF1),
    ],
    primary: Color(0xFFB98A9B),
    deep: Color(0xFF8A5568),
    accent: Color(0xFFC98A5E),
  );

  /// Electric lime over dark olive-black.
  static const SpringPalette cyberLime = SpringPalette(
    name: 'Cyber Lime',
    description: 'Electric lime with a digital edge',
    shades: [
      Color(0xFF131A08),
      Color(0xFF2A3D10),
      Color(0xFF557A16),
      Color(0xFF8FC31F),
      Color(0xFFC6E86B),
      Color(0xFFF2FBD8),
    ],
    primary: Color(0xFF8FC31F),
    deep: Color(0xFF557A16),
    accent: Color(0xFF22D3EE),
  );

  /// Deep teal ocean brightening to seafoam.
  static const SpringPalette tealOcean = SpringPalette(
    name: 'Teal Ocean',
    description: 'Deep teal brightening to seafoam',
    shades: [
      Color(0xFF06222B),
      Color(0xFF0B4552),
      Color(0xFF0E7C86),
      Color(0xFF2AB7B0),
      Color(0xFF7ADCD2),
      Color(0xFFE0F7F4),
    ],
    primary: Color(0xFF0E7C86),
    deep: Color(0xFF0B4552),
    accent: Color(0xFFF5B921),
  );

  /// Violet amethyst with a pink spark.
  static const SpringPalette amethyst = SpringPalette(
    name: 'Amethyst',
    description: 'Violet amethyst with a pink spark',
    shades: [
      Color(0xFF1B1030),
      Color(0xFF341C5E),
      Color(0xFF5B379E),
      Color(0xFF8B5CF6),
      Color(0xFFBEA6F7),
      Color(0xFFF0EAFE),
    ],
    primary: Color(0xFF8B5CF6),
    deep: Color(0xFF5B379E),
    accent: Color(0xFFF472B6),
  );

  /// Burnt copper and terracotta warmth.
  static const SpringPalette burntCopper = SpringPalette(
    name: 'Burnt Copper',
    description: 'Burnt copper and terracotta warmth',
    shades: [
      Color(0xFF26130C),
      Color(0xFF4E2718),
      Color(0xFF8A4A26),
      Color(0xFFC06B3A),
      Color(0xFFE09A6B),
      Color(0xFFFBEADD),
    ],
    primary: Color(0xFFC06B3A),
    deep: Color(0xFF8A4A26),
    accent: Color(0xFFE8B44A),
  );

  /// Pure monochrome, black to white.
  static const SpringPalette monoNoir = SpringPalette(
    name: 'Mono Noir',
    description: 'Pure monochrome, black to white',
    shades: [
      Color(0xFF0B0B0B),
      Color(0xFF1A1A1A),
      Color(0xFF333333),
      Color(0xFF6B6B6B),
      Color(0xFFD9D9D9),
      Color(0xFFFFFFFF),
    ],
    primary: Color(0xFF333333),
    deep: Color(0xFF0B0B0B),
    accent: Color(0xFFF5B921),
  );

  /// Deep forest emerald to pale mint.
  static const SpringPalette emeraldNight = SpringPalette(
    name: 'Emerald Night',
    description: 'Deep forest emerald to pale mint',
    shades: [
      Color(0xFF051F20),
      Color(0xFF0B2B26),
      Color(0xFF163832),
      Color(0xFF235347),
      Color(0xFF8EB69B),
      Color(0xFFDAF1DE),
    ],
    primary: Color(0xFF235347),
    deep: Color(0xFF163832),
    accent: Color(0xFFF5B921),
  );

  /// Cold slate steel to pale silver.
  static const SpringPalette slateSteel = SpringPalette(
    name: 'Slate Steel',
    description: 'Cold slate steel to pale silver',
    shades: [
      Color(0xFF06141B),
      Color(0xFF11212D),
      Color(0xFF253745),
      Color(0xFF4A5C6A),
      Color(0xFF9BA8AB),
      Color(0xFFCCD0CF),
    ],
    primary: Color(0xFF4A5C6A),
    deep: Color(0xFF253745),
    accent: Color(0xFFF59E0B),
  );

  /// Abyssal teal with a bright cyan pulse.
  static const SpringPalette tealAbyss = SpringPalette(
    name: 'Teal Abyss',
    description: 'Abyssal teal with a bright cyan pulse',
    shades: [
      Color(0xFF05161A),
      Color(0xFF072E33),
      Color(0xFF0C7075),
      Color(0xFF0F969C),
      Color(0xFF6DA5C0),
      Color(0xFF294D61),
    ],
    primary: Color(0xFF0F969C),
    deep: Color(0xFF0C7075),
    accent: Color(0xFFF5B921),
  );

  /// Electric violet over a dark void.
  static const SpringPalette violetVoid = SpringPalette(
    name: 'Violet Void',
    description: 'Electric violet over a dark void',
    shades: [
      Color(0xFF0B0720),
      Color(0xFF25134D),
      Color(0xFF6A2FC8),
      Color(0xFF9D71E8),
      Color(0xFFD1B8FF),
      Color(0xFFF2E9FF),
    ],
    primary: Color(0xFF6A2FC8),
    deep: Color(0xFF25134D),
    accent: Color(0xFFF472B6),
  );

  /// Crimson velvet softening into blush.
  static const SpringPalette crimsonVelvet = SpringPalette(
    name: 'Crimson Velvet',
    description: 'Crimson velvet softening into blush',
    shades: [
      Color(0xFF800021),
      Color(0xFF881144),
      Color(0xFF243A66),
      Color(0xFFC24366),
      Color(0xFFFF69B4),
      Color(0xFFFFE4D8),
    ],
    primary: Color(0xFFC24366),
    deep: Color(0xFF881144),
    accent: Color(0xFFF5B921),
  );

  /// Plum orchid purples softening to pale lilac.
  static const SpringPalette plumOrchid = SpringPalette(
    name: 'Plum Orchid',
    description: 'Plum orchid softening to pale lilac',
    shades: [Color(0xFF2E1A2E), Color(0xFF563054), Color(0xFF7D4A78), Color(0xFFA56B9F), Color(0xFFD2A7C8), Color(0xFFF2E4F3)],
    primary: Color(0xFF7D4A78), deep: Color(0xFF563054), accent: Color(0xFFF5B921),
  );

  /// Forest olive greens with a stone finish.
  static const SpringPalette forestOlive = SpringPalette(
    name: 'Forest Olive',
    description: 'Forest olive greens with a stone finish',
    shades: [Color(0xFF0F1F17), Color(0xFF1E3A2E), Color(0xFF3E5A3F), Color(0xFF6B7F67), Color(0xFFC7CBB8), Color(0xFF3D4337)],
    primary: Color(0xFF3E5A3F), deep: Color(0xFF1E3A2E), accent: Color(0xFFD9A441),
  );

  /// Golden amber glowing to pale cream.
  static const SpringPalette goldenAmber = SpringPalette(
    name: 'Golden Amber',
    description: 'Golden amber glowing to pale cream',
    shades: [Color(0xFF2B1D00), Color(0xFF4A3200), Color(0xFF7A5200), Color(0xFFB78400), Color(0xFFF5D76A), Color(0xFFFFF3C2)],
    primary: Color(0xFFB78400), deep: Color(0xFF7A5200), accent: Color(0xFF7A4A21),
  );

  /// Lavender night purples to soft white.
  static const SpringPalette lavenderNight = SpringPalette(
    name: 'Lavender Night',
    description: 'Lavender night purples to soft white',
    shades: [Color(0xFF0D0B14), Color(0xFF1E1829), Color(0xFF352E46), Color(0xFF6B5F84), Color(0xFFB8AFCC), Color(0xFFF4F2FA)],
    primary: Color(0xFF6B5F84), deep: Color(0xFF352E46), accent: Color(0xFFF472B6),
  );

  /// Teal mint luxury, fresh and modern.
  static const SpringPalette tealMintLuxury = SpringPalette(
    name: 'Teal Mint Luxury',
    description: 'Fresh teal mint with a luxury finish',
    shades: [Color(0xFF0B3D3B), Color(0xFF115E59), Color(0xFF14B8A6), Color(0xFF5EEAD4), Color(0xFFCFFAFE), Color(0xFFF0FDFA)],
    primary: Color(0xFF14B8A6), deep: Color(0xFF115E59), accent: Color(0xFFF5B921),
  );

  /// Modern neutral greys, timeless and versatile.
  static const SpringPalette modernNeutral = SpringPalette(
    name: 'Modern Neutral',
    description: 'Timeless neutral greys for any brand',
    shades: [Color(0xFF111827), Color(0xFF374151), Color(0xFF6B7280), Color(0xFFD1D5DB), Color(0xFFE5E7EB), Color(0xFFF9FAFB)],
    primary: Color(0xFF374151), deep: Color(0xFF111827), accent: Color(0xFFF5B921),
  );

  /// Warm coral blush to soft cream.
  static const SpringPalette coralBlush = SpringPalette(
    name: 'Coral Blush',
    description: 'Warm coral blush to soft cream',
    shades: [Color(0xFF7F1D3F), Color(0xFFBE185D), Color(0xFFF43F5E), Color(0xFFFB7185), Color(0xFFFED7AA), Color(0xFFFFF7ED)],
    primary: Color(0xFFF43F5E), deep: Color(0xFFBE185D), accent: Color(0xFFF5B921),
  );

  /// Clean azure blue to pale sky.
  static const SpringPalette azureBlue = SpringPalette(
    name: 'Azure Blue',
    description: 'Clean azure blue to pale sky',
    shades: [Color(0xFF0B2545), Color(0xFF134E7C), Color(0xFF3B82F6), Color(0xFF93C5FD), Color(0xFFDBEAFE), Color(0xFFF8FAFF)],
    primary: Color(0xFF3B82F6), deep: Color(0xFF134E7C), accent: Color(0xFFF5B921),
  );

  /// Fresh emerald green with a luxury finish.
  static const SpringPalette emeraldGreenLuxury = SpringPalette(
    name: 'Emerald Green Luxury',
    description: 'Fresh emerald green with a luxury finish',
    shades: [Color(0xFF064E3B), Color(0xFF10B981), Color(0xFF34D399), Color(0xFFA7F3D0), Color(0xFFD1FAE5), Color(0xFFF0FDF4)],
    primary: Color(0xFF10B981), deep: Color(0xFF064E3B), accent: Color(0xFFF5B921),
  );

  /// Golden yellow glowing to pale cream.
  static const SpringPalette goldenYellow = SpringPalette(
    name: 'Golden Yellow',
    description: 'Golden yellow glowing to pale cream',
    shades: [Color(0xFF4D3200), Color(0xFFB7791F), Color(0xFFF4B400), Color(0xFFFFD766), Color(0xFFFFF1C2), Color(0xFFFFFBE6)],
    primary: Color(0xFFF4B400), deep: Color(0xFFB7791F), accent: Color(0xFF7A4A21),
  );

  /// Royal violet softening to pale lilac.
  static const SpringPalette royalViolet = SpringPalette(
    name: 'Royal Violet',
    description: 'Royal violet softening to pale lilac',
    shades: [Color(0xFF4C1D95), Color(0xFF7C3AED), Color(0xFFA78BFA), Color(0xFFC4B5FD), Color(0xFFEDE9FE), Color(0xFFFAF5FF)],
    primary: Color(0xFF7C3AED), deep: Color(0xFF4C1D95), accent: Color(0xFFF472B6),
  );

  /// Nordic blue, clean and modern.
  static const SpringPalette nordicBlue = SpringPalette(
    name: 'Nordic Blue',
    description: 'Nordic blue, clean and modern',
    shades: [Color(0xFF0F172A), Color(0xFF1D4ED8), Color(0xFF3B82F6), Color(0xFF93C5FD), Color(0xFFDBEAFE), Color(0xFFF8FAFF)],
    primary: Color(0xFF3B82F6), deep: Color(0xFF1D4ED8), accent: Color(0xFFF5B921),
  );

  /// Warm amber sunset to soft cream.
  static const SpringPalette amberSunset = SpringPalette(
    name: 'Amber Sunset',
    description: 'Warm amber sunset to soft cream',
    shades: [Color(0xFF7C2D12), Color(0xFFEA580C), Color(0xFFF59E0B), Color(0xFFFCD34D), Color(0xFFFEF3C7), Color(0xFFFFFDF4)],
    primary: Color(0xFFF59E0B), deep: Color(0xFFEA580C), accent: Color(0xFF7C2D12),
  );

  /// Bold crimson rose to pale blush.
  static const SpringPalette crimsonRose = SpringPalette(
    name: 'Crimson Rose',
    description: 'Bold crimson rose to pale blush',
    shades: [Color(0xFF7F1D1D), Color(0xFFDC2626), Color(0xFFF87171), Color(0xFFFCA5A5), Color(0xFFFEE2E2), Color(0xFFFFF5F5)],
    primary: Color(0xFFDC2626), deep: Color(0xFF7F1D1D), accent: Color(0xFFF5B921),
  );

  /// Soft blush pink luxury to pale rose.
  static const SpringPalette blushPink = SpringPalette(
    name: 'Blush Pink',
    description: 'Soft blush pink with a luxury finish',
    shades: [Color(0xFF9D174D), Color(0xFFDB2777), Color(0xFFF472B6), Color(0xFFFDA4AF), Color(0xFFFBCFE8), Color(0xFFFFF1F6)],
    primary: Color(0xFFDB2777), deep: Color(0xFF9D174D), accent: Color(0xFFF5B921),
  );

  /// Every preset, brand blue first.
  static const List<SpringPalette> all = [
    springBlue,
    midnightBlue,
    rosewood,
    sageSand,
    mochaEarth,
    midnightEmerald,
    sunsetCoral,
    arcticIce,
    royalSapphire,
    champagneGold,
    dustyRose,
    cyberLime,
    tealOcean,
    amethyst,
    burntCopper,
    monoNoir,
    emeraldNight,
    slateSteel,
    tealAbyss,
    violetVoid,
    crimsonVelvet,
    plumOrchid,
    forestOlive,
    goldenAmber,
    lavenderNight,
    tealMintLuxury,
    modernNeutral,
    coralBlush,
    azureBlue,
    emeraldGreenLuxury,
    goldenYellow,
    royalViolet,
    nordicBlue,
    amberSunset,
    crimsonRose,
    blushPink,
  ];
}

/// Provides a [SpringPalette] to the widget tree.
///
/// Widgets read it through `context.springPalette` (and friends), so
/// switching the palette recolors gradients, selected states and
/// accents across the app. Place it above [MaterialApp] so dialogs
/// and sheets inherit it too.
class SpringPaletteScope extends InheritedWidget {
  /// Creates a scope carrying [palette] for [child] and below.
  const SpringPaletteScope({
    super.key,
    required this.palette,
    required super.child,
  });

  /// The active palette for this subtree.
  final SpringPalette palette;

  /// The nearest palette, or [SpringPalettes.springBlue] when no
  /// scope is present.
  static SpringPalette of(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<SpringPaletteScope>();
    return scope?.palette ?? SpringPalettes.springBlue;
  }

  @override
  bool updateShouldNotify(SpringPaletteScope oldWidget) =>
      palette != oldWidget.palette;
}

/// Palette-aware colours on [BuildContext].
///
/// These follow the nearest [SpringPaletteScope]; without one they
/// resolve to the default brand blue, so existing code is unchanged.
extension SpringPaletteColors on BuildContext {
  /// The active [SpringPalette] for this context.
  SpringPalette get springPalette => SpringPaletteScope.of(this);

  /// Active palette primary colour.
  Color get springPrimary => springPalette.primary;

  /// Active palette deep colour.
  Color get springDeep => springPalette.deep;

  /// Active palette accent colour.
  Color get springAccent => springPalette.accent;

  /// Active palette signature gradient (primary into deep).
  LinearGradient get springFlood => springPalette.flood;
}

/// Applies per-widget customisation around [child].
///
/// When [color] is given, the subtree gets a [SpringPaletteScope]
/// derived from it (see [SpringPalette.fromColor]), so gradients and
/// selected states recolor. [iconSize] sets the default icon size for
/// icons that do not carry their own, and [height] fixes the overall
/// height. Null values leave the widget exactly as designed.
Widget springCustomize({
  Color? color,
  double? height,
  double? iconSize,
  required Widget child,
}) {
  var result = child;
  if (iconSize != null) {
    result = IconTheme.merge(
      data: IconThemeData(size: iconSize),
      child: result,
    );
  }
  if (height != null) {
    result = SizedBox(height: height, child: result);
  }
  if (color != null) {
    result = SpringPaletteScope(
      palette: SpringPalette.fromColor(color),
      child: result,
    );
  }
  return result;
}
