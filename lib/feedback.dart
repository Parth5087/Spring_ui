/// Spring UI feedback, status and icon widgets.
///
/// Exports toasts, banners, badges, progress and status widgets, the
/// pull-cord theme switch and the animated icon set. The feedback
/// library uses button and effect widgets internally; those are not
/// re-exported here — import `buttons.dart` or `effects.dart` for
/// them. Includes the theme, glass and motion core.
///
/// ```dart
/// import 'package:spring_ui/feedback.dart';
/// ```
///
/// For every widget in one import, use
/// `package:spring_ui/spring_ui.dart` instead. Importing several
/// modular entrypoints together is safe: shared core declarations
/// come from the same libraries and do not conflict.
library;

export 'src/feedback/feedback.dart';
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
