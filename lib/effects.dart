/// Spring UI visual effects and loaders.
///
/// Exports the effects library: particle, morph, tilt, wave and
/// scramble effects. Loader widgets live in the same source file and
/// are exported with it; they are not separable into a loaders-only
/// import. Includes the theme, glass and motion core.
///
/// ```dart
/// import 'package:spring_ui/effects.dart';
/// ```
///
/// For every widget in one import, use
/// `package:spring_ui/spring_ui.dart` instead. Importing several
/// modular entrypoints together is safe: shared core declarations
/// come from the same libraries and do not conflict.
library;

export 'src/effects/effects.dart';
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
