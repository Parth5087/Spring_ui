/// Spring UI toggle switches.
///
/// A focused subset of `inputs.dart`: `SpringToggle` with every
/// `SpringToggleStyle`, plus the standalone `ElasticToggle` and
/// `ToggleSquash`, selected with a `show` list because toggles share
/// the inputs library with checkboxes, sliders and text fields. The
/// pull-cord theme switch is a feedback widget and lives in
/// `feedback.dart`. Includes the theme, glass and motion core.
///
/// ```dart
/// import 'package:spring_ui/toggles.dart';
/// ```
///
/// For every widget in one import, use
/// `package:spring_ui/spring_ui.dart` instead. Importing several
/// modular entrypoints together is safe: shared core declarations
/// come from the same libraries and do not conflict.
library;

export 'src/inputs/inputs.dart'
    show ElasticToggle, SpringToggle, SpringToggleStyle, ToggleSquash;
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
