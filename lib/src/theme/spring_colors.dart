
import 'package:flutter/material.dart';

/// The Spring UI colour palette.
///
/// Every widget reads its colours from here, so a consistent brand look
/// comes for free. [AppColor] is kept as a backwards-compatible alias.
class SpringColors {
  /// Primary brand blue.
  static const Color primary = Color(0xFF4584F7);

  /// Deep brand blue, used as the gradient partner for [primary].
  static const Color deep = Color(0xFF2862BD);

  /// Main text colour.
  static const Color ink = Colors.black;

  /// Secondary text / navy colour.
  static const Color navy = Color(0xFF0B3A5D);

  /// Soft surface colour for cards and list rows.
  static const Color surface = Color(0xFFF5F5F5);

  /// Warm accent for badges, stars and highlights.
  static const Color accent = Color(0xFFF5B921);

  /// Success / confirmed colour.
  static const Color success = Color(0xFF22A35B);

  /// Danger / destructive colour.
  static const Color danger = Color(0xFFE5484D);

  /// Alias of [primary].
  static const Color primaryColor = primary;

  /// Alias of [deep].
  static const Color shadeColorTwo = deep;

  /// Alias of [ink].
  static const Color fontColor = ink;

  /// Alias of [navy].
  static const Color subFontColor = navy;

  /// Alias of [surface].
  static const Color listCardBGColor = surface;

  /// Alias of [accent].
  static const Color accentYellow = accent;

  /// Alias of [success].
  static const Color successGreen = success;

  /// Alias of [danger].
  static const Color dangerRed = danger;
}

/// Backwards-compatible alias for [SpringColors].
typedef AppColor = SpringColors;
