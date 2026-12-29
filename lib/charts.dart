/// Spring UI charts, numbers and cards.
///
/// Exports the charts/numbers library: charts, gauges, tickers and
/// clocks. Card widgets (profile, ticket, pricing and similar) live
/// in the same source file and are exported with it; they are not
/// separable into a cards-only import. Includes the theme, glass and
/// motion core.
///
/// ```dart
/// import 'package:spring_ui/charts.dart';
/// ```
///
/// For every widget in one import, use
/// `package:spring_ui/spring_ui.dart` instead. Importing several
/// modular entrypoints together is safe: shared core declarations
/// come from the same libraries and do not conflict.
library;

export 'src/charts/charts.dart';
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
