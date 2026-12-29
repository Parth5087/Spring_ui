/// Spring UI motion and interaction primitives.
///
/// Exports the shared spring-motion vocabulary, haptic feedback helpers
/// and accessibility (reduced-motion) support that the widget
/// entrypoints build on, plus the theme colours/palettes those
/// primitives are styled with. This entrypoint exports no widgets.
///
/// ```dart
/// import 'package:spring_ui/motion.dart';
/// ```
///
/// For every widget in one import, use
/// `package:spring_ui/spring_ui.dart` instead. Importing several
/// modular entrypoints together is safe: shared core declarations
/// come from the same libraries and do not conflict.
library;

export 'src/theme/spring_colors.dart';
export 'src/theme/spring_palettes.dart';
export 'src/core/spring_motion.dart';
export 'src/core/spring_haptics.dart';
export 'src/core/spring_accessibility.dart';
