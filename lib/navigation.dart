/// Spring UI navigation bars, docks, toolbars and lists.
///
/// Exports the whole navigation library: liquid-glass and next-
/// generation navigation bars, tab bars, docks, menus, toolbars and
/// list/row widgets. These share one library (split into part files
/// under `src/navigation/`), so they are not separable into smaller
/// imports except for the tab subset in `tabs.dart`. Includes the
/// theme, glass, liquid-glass and motion core for standalone use.
///
/// ```dart
/// import 'package:spring_ui/navigation.dart';
/// ```
///
/// For every widget in one import, use
/// `package:spring_ui/spring_ui.dart` instead. Importing several
/// modular entrypoints together is safe: shared core declarations
/// come from the same libraries and do not conflict.
library;

export 'src/navigation/navigation.dart';
// Core: theme, glass surface and motion/interaction primitives, so this
// entrypoint is usable on its own without the full spring_ui.dart import.
export 'src/theme/spring_colors.dart';
export 'src/theme/spring_palettes.dart';
export 'src/core/glass.dart'
    show
        Glass,
        GlassBox,
        SpringGlassGroup,
        SpringGlassQuality,
        SpringGlassScope;
export 'src/core/spring_motion.dart';
export 'src/core/spring_haptics.dart';
export 'src/core/spring_accessibility.dart';
export 'src/core/liquid_glass.dart' show SpringLiquidGlass;
