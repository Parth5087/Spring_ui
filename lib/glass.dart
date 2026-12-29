/// Spring UI glass surfaces: frosted glass and liquid glass.
///
/// Exports the full glass library (`Glass`, `GlassBox`,
/// `SpringGlassScope`, `SpringGlassGroup`, `SpringGlassQuality`) and
/// `SpringLiquidGlass`, the shader-based hero glass, together with the
/// theme and motion core. A few shared helpers live in the same source
/// file and are exported with it: `PressScale`, `RollingNumber`,
/// `SpringRollingText`, `SpringSequentialSwitcher` and the
/// `SpringThemeColors` extension.
///
/// ```dart
/// import 'package:spring_ui/glass.dart';
/// ```
///
/// For every widget in one import, use
/// `package:spring_ui/spring_ui.dart` instead. Importing several
/// modular entrypoints together is safe: shared core declarations
/// come from the same libraries and do not conflict.
library;

export 'src/core/glass.dart';
export 'src/core/liquid_glass.dart';
export 'src/theme/spring_colors.dart';
export 'src/theme/spring_palettes.dart';
export 'src/core/spring_motion.dart';
export 'src/core/spring_haptics.dart';
export 'src/core/spring_accessibility.dart';
