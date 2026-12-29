/// Spring UI theme: brand colours and palette presets.
///
/// Exports `SpringColors` (with the backwards-compatible `AppColor`
/// alias), `SpringPalette`, the `SpringPalettes` presets,
/// `SpringPaletteScope` and the palette/theme extensions widgets read
/// their colours from. This entrypoint is theme only; it exports no
/// widgets and no motion primitives.
///
/// ```dart
/// import 'package:spring_ui/theme.dart';
/// ```
///
/// For every widget in one import, use
/// `package:spring_ui/spring_ui.dart` instead. Importing several
/// modular entrypoints together is safe: shared core declarations
/// come from the same libraries and do not conflict.
library;

export 'src/theme/spring_colors.dart';
export 'src/theme/spring_palettes.dart';
