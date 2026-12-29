/// Spring UI inputs and selection controls.
///
/// Exports the full inputs library (text, OTP, PIN, search, tag,
/// amount and phone fields; checkbox, radio, toggle, quantity,
/// slider and rating controls; calendar and schedule pickers) plus
/// `SpringModernInput`. These controls share one library (split into
/// part files under `src/inputs/`); `toggles.dart` is the one focused
/// subset. Includes the theme, glass and motion core.
///
/// ```dart
/// import 'package:spring_ui/inputs.dart';
/// ```
///
/// For every widget in one import, use
/// `package:spring_ui/spring_ui.dart` instead. Importing several
/// modular entrypoints together is safe: shared core declarations
/// come from the same libraries and do not conflict.
library;

export 'src/inputs/inputs.dart';
export 'src/inputs/modern_inputs.dart';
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
