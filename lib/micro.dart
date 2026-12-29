/// Spring UI micro-animation scenes and live widgets.
///
/// Exports `SpringMicroAnimation` (e-commerce, healthcare and receipt
/// scenes) and `SpringLiveWidget`. The scene painters are internal
/// to those hosts and are not exported. Includes the theme, glass
/// and motion core.
///
/// ```dart
/// import 'package:spring_ui/micro.dart';
/// ```
///
/// For every widget in one import, use
/// `package:spring_ui/spring_ui.dart` instead. Importing several
/// modular entrypoints together is safe: shared core declarations
/// come from the same libraries and do not conflict.
library;

export 'src/micro/micro_animations.dart';
export 'src/micro/micro_live_widgets.dart';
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
