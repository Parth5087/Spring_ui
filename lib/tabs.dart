/// Spring UI tab bars and segmented controls.
///
/// A focused subset of `navigation.dart`: only the 19 tab and
/// segmented-control widgets, selected with a `show` list because the
/// tab widgets share the navigation library with bars, docks and
/// lists. Includes the theme, glass and motion core for standalone
/// use.
///
/// ```dart
/// import 'package:spring_ui/tabs.dart';
/// ```
///
/// For every widget in one import, use
/// `package:spring_ui/spring_ui.dart` instead. Importing several
/// modular entrypoints together is safe: shared core declarations
/// come from the same libraries and do not conflict.
library;

export 'src/navigation/navigation.dart'
    show
    LiquidTabs,
    DirectionalTabs,
    TopSegmentNav,
    TapPillGlide,
    LiquidLensTabs,
    GooeyTabs,
    UnderlineMorphTabs,
    IconExpandTabs,
    PillSlideTabs,
    SegmentedGlassTabs,
    MagneticSnapTabs,
    WaveFillTabs,
    OrbitDotTabs,
    Flip3DTabs,
    ElasticRopeTabs,
    ParticleBurstTabs,
    TextScrambleTabs,
    GlassyTabsV5,
    GlassyTabsV7;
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
