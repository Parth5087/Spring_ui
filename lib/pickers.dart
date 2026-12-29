/// Spring UI date and time pickers.
///
/// Exports `SpringDateTimePicker` with every `SpringDateTimeStyle`,
/// plus `LiquidGlassCalendar` and `SchedulePicker`, which live in the
/// inputs library and are re-exported here so all date/time picking
/// is reachable from one import. Includes the theme, glass and
/// motion core.
///
/// ```dart
/// import 'package:spring_ui/pickers.dart';
/// ```
///
/// For every widget in one import, use
/// `package:spring_ui/spring_ui.dart` instead. Importing several
/// modular entrypoints together is safe: shared core declarations
/// come from the same libraries and do not conflict.
library;

export 'src/pickers/date_time_pickers.dart';
export 'src/inputs/inputs.dart' show LiquidGlassCalendar, SchedulePicker;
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
