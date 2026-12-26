import 'dart:async';

import 'package:flutter/material.dart';
import 'package:spring_ui/spring_ui.dart';

void main() => runApp(const SpringUiExampleApp());

/// Spring UI example app: strict per-type categories, search across
/// every category, and a pull-cord bulb that toggles dark/light theme.
/// Dark (night) is the default so the liquid glass pops.
class SpringUiExampleApp extends StatefulWidget {
  const SpringUiExampleApp({super.key});

  @override
  State<SpringUiExampleApp> createState() => _SpringUiExampleAppState();
}

class _SpringUiExampleAppState extends State<SpringUiExampleApp> {
  bool _dark = true;
  SpringPalette _palette = SpringPalettes.springBlue;

  void _toggleTheme() => setState(() => _dark = !_dark);

  void _selectPalette(SpringPalette palette) =>
      setState(() => _palette = palette);

  @override
  Widget build(BuildContext context) {
    return SpringPaletteScope(
      palette: _palette,
      child: MaterialApp(
      debugShowCheckedModeBanner: false,
      // No iOS elastic overscroll anywhere in the app.
      scrollBehavior: const _NoBounceScrollBehavior(),
      title: 'Spring UI',
      themeMode: _dark ? ThemeMode.dark : ThemeMode.light,
      themeAnimationDuration: const Duration(milliseconds: 520),
      themeAnimationCurve: Curves.easeOutCubic,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: _palette.backgroundLight,
        colorScheme: ColorScheme.fromSeed(seedColor: _palette.primary),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: _palette.backgroundDark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _palette.primary,
          brightness: Brightness.dark,
        ),
      ),
        home: _HomeScreen(
          isDark: _dark,
          onToggleTheme: _toggleTheme,
          palette: _palette,
          onPaletteChanged: _selectPalette,
        ),
      ),
    );
  }
}

class _Demo {
  const _Demo(this.title, this.hint, this.builder);

  final String title;
  final String hint;
  final Widget Function() builder;
}

class _Category {
  const _Category({
    required this.name,
    required this.blurb,
    required this.icon,
    required this.demos,
  });

  final String name;
  final String blurb;
  final IconData icon;
  final List<_Demo> demos;
}

/// Strict per-type categories: every screen contains only that type,
/// and every widget appears exactly once.
final List<_Category> _categories = [
  _Category(
    name: 'Navigation Bars',
    blurb: 'Only bottom bars and rails',
    icon: Icons.space_dashboard_rounded,
    demos: [
      _Demo('Liquid Glass Nav Bar', 'Slide your finger',
          () => const _NavVariantDemo(kind: 'glass')),
      _Demo('Floating Pill Nav', 'Selected item expands',
          () => const _NavVariantDemo(kind: 'pill')),
      _Demo('Dot Indicator Nav', 'Gliding dot',
          () => const _NavVariantDemo(kind: 'dot')),
      _Demo('Center FAB Nav', 'Raised action button',
          () => const _NavVariantDemo(kind: 'fab')),
      _Demo('Label Nav Bar', 'Slide your finger',
          () => const _NavVariantDemo(kind: 'label')),
      _Demo('Side Rail Nav', 'For tablet and desktop',
          () => const _NavVariantDemo(kind: 'rail')),
      _Demo('Scroll Shrink Nav', 'Tap the search orb',
          () => const _NavVariantDemo(kind: 'shrink')),
      _Demo('Gooey Center Nav', 'Tap the centre button',
          () => const _NavVariantDemo(kind: 'gooey')),
      _Demo('Sagging Ball Nav', 'Drag the ball',
          () => const _NavVariantDemo(kind: 'sag')),
      _Demo('Wavy Nav Bar', 'Drag along the wave',
          () => const _NavVariantDemo(kind: 'wavy')),
      _Demo('Pogo Nav Bar', 'Tap a tab, watch it hop',
          () => const _NavVariantDemo(kind: 'pogo')),
      _Demo('Magnetic Nav Bar', 'Drag to magnify',
          () => const _NavVariantDemo(kind: 'magnetic')),
      _Demo('Ink Wipe Nav Bar', 'Tap or drag',
          () => const _NavVariantDemo(kind: 'ink')),
      _Demo('Dynamic Island Nav', 'Tap the island',
          () => const _NavVariantDemo(kind: 'island')),
      _Demo('Orbit Nav', 'Tap +, icons orbit out',
          () => const _NavVariantDemo(kind: 'orbit')),
      _Demo('Elastic Rope Nav', 'Drag the selected icon',
          () => const _NavVariantDemo(kind: 'rope')),
      _Demo('Liquid Split Nav', 'Tap or fling sideways',
          () => const _NavVariantDemo(kind: 'split')),
      _Demo('Particle Trail Nav', 'Slide for sparkles',
          () => const _NavVariantDemo(kind: 'particle')),
    ],
  ),
  _Category(
    name: 'Tabs',
    blurb: 'Only tab bars and segments',
    icon: Icons.tab_rounded,
    demos: [
      _Demo('Liquid Tabs', 'Drag the lens', () => const _TabsDemo()),
      _Demo('Directional Tabs', 'Switch tabs',
          () => const DirectionalTabs()),
      _Demo('Top Segment', 'Segmented control',
          () => const _NavVariantDemo(kind: 'segment')),
      _Demo('Tap Pill Glide', 'Tap a pill', () => const TapPillGlide()),
      _Demo('Liquid Lens Tabs', 'Drag the glass lens',
          () => const _NewTabsDemo(kind: 'lens')),
      _Demo('Gooey Tabs', 'Drag the blob',
          () => const _NewTabsDemo(kind: 'gooey')),
      _Demo('Underline Morph Tabs', 'Drag the line',
          () => const _NewTabsDemo(kind: 'underline')),
      _Demo('Icon Expand Tabs', 'Tap an icon',
          () => const _NewTabsDemo(kind: 'expand')),
      _Demo('Pill Slide Tabs', 'Drag the pill',
          () => const _NewTabsDemo(kind: 'pill')),
      _Demo('Segmented Glass Tabs', 'Drag the thumb',
          () => const _NewTabsDemo(kind: 'segmented')),
      _Demo('Magnetic Snap Tabs', 'Drag, it snaps',
          () => const _NewTabsDemo(kind: 'magnetic')),
      _Demo('Wave Fill Tabs', 'Liquid wave fill',
          () => const _NewTabsDemo(kind: 'wave')),
      _Demo('Orbit Dot Tabs', 'Dot arcs between tabs',
          () => const _NewTabsDemo(kind: 'orbit')),
      _Demo('Flip 3D Tabs', 'Label flips in 3D',
          () => const _NewTabsDemo(kind: 'flip')),
      _Demo('Elastic Rope Tabs', 'Dot on a stretchy rope',
          () => const _NewTabsDemo(kind: 'rope')),
      _Demo('Particle Burst Tabs', 'Burst on select',
          () => const _NewTabsDemo(kind: 'burst')),
      _Demo('Text Scramble Tabs', 'Label scrambles in',
          () => const _NewTabsDemo(kind: 'scramble')),
    ],
  ),
  _Category(
    name: 'Dock & Toolbar',
    blurb: 'Docks, menus and drawers',
    icon: Icons.dock_rounded,
    demos: [
      _Demo('Magnetic Dock', 'Drag to tilt', () => const MagneticDock()),
      _Demo('Expanding Action Bar', 'Tap +',
          () => const ExpandingActionBar()),
      _Demo('Radial Menu', 'Open it', () => const RadialMenu()),
      _Demo('Gooey FAB Menu', 'Open it', () => const GooeyFabMenu()),
      _Demo('Quick Search', 'Tap the button',
          () => const QuickSearchExpand()),
      _Demo('Origin Menu', 'Open it', () => const OriginMenu()),
      _Demo('Spring Launch Pin', 'Pin a shortcut',
          () => const SpringLaunchPin()),
      _Demo('Elastic Drawer', 'Drag', () => const ElasticDrawer()),
    ],
  ),
  _Category(
    name: 'Lists & Rows',
    blurb: 'Swipe, reorder, paginate',
    icon: Icons.view_list_rounded,
    demos: [
      _Demo('Swipe Delete Row', 'Slide left',
          () => const SwipeDeleteRow(
                title: 'Saturday extra trip',
                subtitle: 'Dec 19 · 8:00 AM · Route 4',
                trailing: '2h',
              )),
      _Demo('Reorder Stops', 'Drag to reorder',
          () => const ReorderStops()),
      _Demo('Pagination Pill', 'Change page',
          () => const _PaginationDemo()),
      _Demo('Accordion Reveal', 'Open it', () => const AccordionReveal()),
      _Demo('Overscroll Cascade', 'Pull down',
          () => const OverscrollCascade()),
    ],
  ),
  _Category(
    name: 'Toggles',
    blurb: 'Only switches, every style',
    icon: Icons.toggle_on_rounded,
    demos: [
      _Demo('Elastic Toggles', 'Tap the switches',
          () => const _TogglesDemo()),
      _Demo('Toggle Squash', 'Tap it', () => const ToggleSquash()),
      _Demo('Liquid Morph Toggle', 'Tap it',
          () => const _SpringToggleDemo(
              style: SpringToggleStyle.liquidMorph)),
      _Demo('Power Dial Toggle', 'Tap it',
          () => const _SpringToggleDemo(
              style: SpringToggleStyle.powerDial)),
      _Demo('Day / Night Toggle', 'Tap it',
          () => const _SpringToggleDemo(
              style: SpringToggleStyle.dayNight)),
      _Demo('Liquid Fill Toggle', 'Auto top-up',
          () => const _LabelledToggleDemo(
              label: 'Auto top-up', style: SpringToggleStyle.liquidFill)),
      _Demo('Page Flip Toggle', 'Auto-save',
          () => const _LabelledToggleDemo(
              label: 'Auto-save', style: SpringToggleStyle.pageFlip)),
      _Demo('Bouncy Hop Toggle', 'Reminders',
          () => const _LabelledToggleDemo(
              label: 'Reminders', style: SpringToggleStyle.bouncyHop)),
      _Demo('Dot Matrix Toggle', 'Always-on display',
          () => const _LabelledToggleDemo(
              label: 'Always-on display',
              style: SpringToggleStyle.dotMatrix)),
      _Demo('Coin Roll Toggle', 'Round-up savings',
          () => const _LabelledToggleDemo(
              label: 'Round-up savings',
              style: SpringToggleStyle.coinRoll)),
    ],
  ),
  _Category(
    name: 'Checkbox & Radio',
    blurb: 'Only checkboxes and radios',
    icon: Icons.check_box_rounded,
    demos: [
      _Demo('Liquid Fill Checkbox', 'Tap it',
          () => const _CheckboxDemo(
              style: SpringCheckboxStyle.liquidFill,
              label: 'Liquid fill')),
      _Demo('Elastic Snap Checkbox', 'Tap it',
          () => const _CheckboxDemo(
              style: SpringCheckboxStyle.elasticSnap,
              label: 'Elastic snap')),
      _Demo('Ripple Select Checkbox', 'Tap it',
          () => const _CheckboxDemo(
              style: SpringCheckboxStyle.rippleSelect,
              label: 'Ripple select')),
      _Demo('Border Chase Checkbox', 'Tap it',
          () => const _CheckboxDemo(
              style: SpringCheckboxStyle.borderChase,
              label: 'Border chase')),
      _Demo('Task Complete Checkbox', 'Tap it',
          () => const _CheckboxDemo(
              style: SpringCheckboxStyle.taskComplete,
              label: 'Task complete')),
      _Demo('Radio Bloom', 'Choose one', () => const RadioBloom()),
    ],
  ),
  _Category(
    name: 'Quantity Selectors',
    blurb: 'Only steppers and counters',
    icon: Icons.exposure_rounded,
    demos: [
      _Demo('Seat Stepper', 'Tap + / −', () => const _SeatsDemo()),
      _Demo('Pill Stepper', 'Tap + / −',
          () => const _QuantityDemo(style: QuantityStepperStyle.pill)),
      _Demo('Rolling Stepper', 'Watch it roll',
          () => const _QuantityDemo(style: QuantityStepperStyle.rolling)),
      _Demo('Expand Stepper', 'Tap Add',
          () => const _QuantityDemo(style: QuantityStepperStyle.expand)),
    ],
  ),
  _Category(
    name: 'Sliders',
    blurb: 'Only sliders and scrubbers',
    icon: Icons.tune_rounded,
    demos: [
      _Demo('Velocity Tilt Slider', 'Slide it',
          () => const VelocityTiltSlider()),
      _Demo('Detent Scrubber', 'Slide it', () => const DetentScrubber()),
      _Demo('Equalizer Volume', 'Drag the slider',
          () => const EqualizerVolume()),
      _Demo('Heavy Limit', 'Set a limit', () => const HeavyLimitCard()),
    ],
  ),
  _Category(
    name: 'Rating',
    blurb: 'Only star ratings',
    icon: Icons.star_rounded,
    demos: [
      _Demo('Liquid Rating', 'Slide across the stars',
          () => const LiquidRating()),
      _Demo('Star Cascade', 'Rate it', () => const StarCascade()),
    ],
  ),
  _Category(
    name: 'Inputs',
    blurb: 'Fields, OTP, PIN, calendar',
    icon: Icons.keyboard_rounded,
    demos: [
      _Demo('App Text Field', 'For login & registration',
          () => const Column(children: [
                AppTextField(
                    label: 'EMAIL / USER ID',
                    hint: 'you@example.com',
                    icon: Icons.person_rounded),
                SizedBox(height: 6),
                AppTextField(
                    label: 'PASSWORD',
                    icon: Icons.lock_rounded,
                    obscure: true),
                SizedBox(height: 6),
                AppTextField(
                    label: 'PHONE',
                    icon: Icons.phone_rounded,
                    keyboardType: TextInputType.phone,
                    errorText: 'Enter a 10-digit number'),
              ])),
      _Demo('OTP Fusion', 'Enter 4 digits', () => const OtpFusion()),
      _Demo('PIN Pad', 'For app lock', () => const PinPad()),
      _Demo('Password Strength', 'Start typing',
          () => const PasswordStrengthField()),
      _Demo('Liquid Glass Calendar', 'Tap or slide',
          () => const LiquidGlassCalendar()),
      _Demo('Schedule Picker', 'Day + time',
          () => const SchedulePicker()),
      _Demo('Profile Selector', 'Choose a profile',
          () => const ChildSelector()),
      _Demo('Seat Map', 'Choose your seats', () => const SeatMap()),
      _Demo('Chat Composer', 'Send a message',
          () => const ChatComposer()),
    ],
  ),
  _Category(
    name: 'Buttons',
    blurb: 'Press, slide, hold and morph',
    icon: Icons.smart_button_rounded,
    demos: [
      _Demo('Button Styles 2026', 'Eight trending styles, tap each',
          () => const _SpringButtonStylesDemo()),
      _Demo('App Button', 'Loading / Success', () => const ButtonDemo()),
      _Demo('Split Confirm', 'Confirm pickup',
          () => const SplitConfirm()),
      _Demo('Slide to Confirm', 'Drag', () => const SlideToConfirm()),
      _Demo('Hold to Confirm', 'Hold it', () => const HoldToConfirm()),
      _Demo('Magnetic Button', 'Drag it', () => const MagneticButton()),
      _Demo('Button to Progress', 'Tap it',
          () => const ButtonToProgress()),
      _Demo('Copy to Check', 'Tap it', () => const CopyToCheck()),
      _Demo('Bottom Sheet', 'Open it',
          () => Builder(
                builder: (context) => AppButton(
                  label: 'Open sheet',
                  icon: Icons.keyboard_arrow_up_rounded,
                  onTap: () => showAppSheet(
                    context,
                    title: 'Choose a trip',
                    builder: (context) => const SchedulePicker(),
                  ),
                ),
              )),
      _Demo('Morph Blob Button', 'Tap it', () => const MorphBlobButton()),
      _Demo('Add to Cart Fly', 'Add it', () => const AddToCartFly()),
      _Demo('Shine Sweep Button', 'Shine sweep',
          () => const ShineSweepButton()),
      _Demo('Snow Cap Button', 'Tap it',
          () => const Padding(
                padding: EdgeInsets.only(top: 16),
                child: SnowCapButton(),
              )),
    ],
  ),
  _Category(
    name: 'Icons',
    blurb: 'Only icon interactions',
    icon: Icons.emoji_emotions_rounded,
    demos: [
      _Demo('Bell Ring', 'Tap it', () => const BellRing()),
      _Demo('Bookmark Morph', 'Save it', () => const _BookmarkDemo()),
      _Demo('Share Morph', 'Share it', () => const ShareMorph()),
      _Demo('Play / Pause Morph', 'Tap it', () => const _PlayPauseDemo()),
      _Demo('Double Tap Heart', 'Double-tap to like',
          () => const DoubleTapHeart()),
      _Demo('Liquid Heart', 'Tap the heart', () => const LiquidHeart()),
      _Demo('Magnetic Save', 'Save it', () => const MagneticSave()),
    ],
  ),
  _Category(
    name: 'Feedback',
    blurb: 'Toasts, badges and celebrations',
    icon: Icons.chat_bubble_rounded,
    demos: [
      _Demo('Pull-Cord Bulb', 'Pull the cord',
          () => const _BulbDemo()),
      _Demo('Live Island', 'Tap to expand', () => const LiveIsland()),
      _Demo('Reaction Dock', 'Drag to tilt', () => const ReactionDock()),
      _Demo('Toast Stack', 'Swipe them', () => const ToastStack()),
      _Demo('Undo Countdown', 'Tap Undo', () => const UndoCountdown()),
      _Demo('Face ID Unlock', 'Try it', () => const FaceIdUnlock()),
      _Demo('Dynamic Call', 'Try it', () => const DynamicCall()),
      _Demo('Empty / Error State', 'Toggle it',
          () => const EmptyErrorState()),
      _Demo('Offline Banner', 'Online/Offline',
          () => const OfflineBanner()),
      _Demo('Success Badge', 'Tap to replay',
          () => const SuccessBadge()),
      _Demo('Confetti Cannon', 'Celebrate',
          () => const ConfettiCannon()),
    ],
  ),
  _Category(
    name: 'Charts & Numbers',
    blurb: 'Numbers that move beautifully',
    icon: Icons.bar_chart_rounded,
    demos: [
      _Demo('Donut Chart', 'Tap to replay', () => const DonutChart()),
      _Demo('Bar Chart Grow', 'Tap a bar', () => const BarChartGrow()),
      _Demo('Heatmap Calendar', 'Cells pop in',
          () => const HeatmapCalendar()),
      _Demo('Sparkline Tile', 'Animated chart',
          () => const Row(
                children: [
                  Expanded(
                    child: SparklineTile(
                      title: 'Trips this week',
                      value: '18',
                      change: '+12%',
                      points: [8, 11, 9, 13, 12, 16, 18],
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: SparklineTile(
                      title: 'On-time pickups',
                      value: '96%',
                      change: '+3%',
                      points: [88, 90, 89, 93, 92, 95, 96],
                    ),
                  ),
                ],
              )),
      _Demo('Spring Gauge', 'Drag the slider',
          () => const SpringGauge()),
      _Demo('Booking Stepper', 'Keep tapping Next',
          () => const BookingStepper()),
      _Demo('Live Download', 'Save your pass',
          () => const LiveDownloadButton()),
      _Demo('Balance + Family Split', 'Top up',
          () => const PassBalanceSplit()),
      _Demo('Price Breakdown', 'See the breakdown',
          () => const FareBreakdown()),
      _Demo('Countdown Ring', 'ETA', () => const CountdownRing()),
      _Demo('Live Route Timeline', 'Live tracking',
          () => const LiveRouteTimeline()),
      _Demo('Flip Clock', 'ETA clock', () => const FlipClock()),
      _Demo('Battery Charge', 'Charging', () => const BatteryCharge()),
      _Demo('Slot Odometer', 'Rolling digits',
          () => const SlotOdometer()),
    ],
  ),
  _Category(
    name: 'Cards',
    blurb: 'Only cards, every flavour',
    icon: Icons.style_rounded,
    demos: [
      _Demo('Profile Card', 'Tap to expand',
          () => const GuardianProfileCard()),
      _Demo('Avatar Stack', 'Tap the stack',
          () => const StudentAvatarStack()),
      _Demo('Bento Summary', 'Tap the blue card',
          () => const BentoTripSummary()),
      _Demo('Swap Route Card', 'Tap swap', () => const SwapRouteCard()),
      _Demo('Stacked Card Deck', 'Drag', () => const StackedCardDeck()),
      _Demo('Holographic Tilt', 'Tilt it', () => const HoloTiltCard()),
      _Demo('Aurora Mesh Card', 'Drifting colours',
          () => const AuroraMeshCard()),
      _Demo('Spotlight Card', 'Drag to tilt',
          () => const SpotlightCard()),
      _Demo('Gradient Beam Card', 'Beam in motion',
          () => const GradientBeamCard()),
      _Demo('Shared Morph Card', 'Tap the card',
          () => const SharedMorphCard()),
      _Demo('Parallax Header', 'Scroll inside',
          () => const ParallaxHeader()),
      _Demo('Particle Gift Card', 'Switch mode',
          () => const ParticleGiftCard()),
    ],
  ),
  _Category(
    name: 'Loaders',
    blurb: 'Waiting, made delightful',
    icon: Icons.hourglass_top_rounded,
    demos: [
      _Demo('Skeleton → Card', 'Watch it load',
          () => const SkeletonTripCard()),
      _Demo('Loader Pack', 'All looping', () => const LoaderPack()),
      _Demo('Typing Dots', 'In chat', () => const TypingDots()),
      _Demo('Pulse Rings', 'On arrival', () => const PulseRings()),
      _Demo('Breathing AI Orb', 'Tap it', () => const BreathingOrb()),
      _Demo('AI Thinking', 'Shine sweep', () => const AiThinking()),
      _Demo('Pull Refresh Orb', 'Pull down',
          () => const PullRefreshOrb()),
    ],
  ),
  _Category(
    name: 'Effects',
    blurb: 'Pure visual magic',
    icon: Icons.auto_awesome_rounded,
    demos: [
      _Demo('Micro Board 56', 'All looping', () => const MicroBoard56()),
      _Demo('Particle Field', 'Drag to tilt',
          () => const ParticleField()),
      _Demo('Liquid Wave Ring', 'Drag the slider',
          () => const LiquidWaveRing()),
      _Demo('Text Scramble', 'Tap it', () => const TextScramble()),
      _Demo('Marquee Ticker', 'Scrolling', () => const MarqueeTicker()),
      _Demo('Orbit Avatars', 'Orbiting', () => const OrbitAvatars()),
      _Demo('Ripple Tap', 'Tap anywhere',
          () => const RippleTapSurface()),
      _Demo('Starfield Warp', 'Stars in flight',
          () => const StarfieldWarp()),
      _Demo('Fractal Spiral', 'Mathematical art',
          () => const FractalSpiral()),
      _Demo('Voice Waveform', 'Drag', () => const VoiceWaveform()),
      _Demo('Circular Text', 'Rotating text',
          () => const CircularTextBadge()),
      _Demo('Magnetic Dot Grid', 'Drag to tilt',
          () => const MagneticDotGrid()),
      _Demo('Gradient Avatar Ring', 'Tap it',
          () => const GradientAvatarRing()),
      _Demo('Neon Route', 'Glowing route', () => const NeonRoute()),
    ],
  ),
];

class _HomeScreen extends StatefulWidget {
  const _HomeScreen({
    required this.isDark,
    required this.onToggleTheme,
    required this.palette,
    required this.onPaletteChanged,
  });

  final bool isDark;
  final VoidCallback onToggleTheme;
  final SpringPalette palette;
  final ValueChanged<SpringPalette> onPaletteChanged;

  @override
  State<_HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<_HomeScreen> {
  String _query = '';

  void _open(_Category category, [String? highlight]) {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 420),
        reverseTransitionDuration: const Duration(milliseconds: 320),
        pageBuilder: (_, __, ___) => _CategoryScreen(
          category: category,
          highlight: highlight,
          isDark: widget.isDark,
          onToggleTheme: widget.onToggleTheme,
        ),
        transitionsBuilder: (context, animation, _, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.06, 0),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = _categories.fold<int>(0, (sum, c) => sum + c.demos.length);
    final results = <(_Category, _Demo)>[
      if (_query.isNotEmpty)
        for (final category in _categories)
          for (final demo in category.demos)
            if (demo.title.toLowerCase().contains(_query) ||
                demo.hint.toLowerCase().contains(_query) ||
                category.name.toLowerCase().contains(_query))
              (category, demo),
    ];
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: _MeshBackground()),
          ListView(
            padding: EdgeInsets.fromLTRB(
              20,
              MediaQuery.paddingOf(context).top + 24,
              20,
              40,
            ),
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 76),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShaderMask(
                      shaderCallback: (bounds) =>
                          context.springFlood.createShader(bounds),
                      child: const Text('Spring UI',
                          style: TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.w900,
                              color: Colors.white)),
                    ),
                    Text('$total premium animated widgets',
                        style: TextStyle(
                            color: context.springSubInk,
                            fontWeight: FontWeight.w700,
                            fontSize: 16)),
                    SizedBox(height: 6),
                    Text(
                      'Strict per-type categories: navigation bars only '
                      'in Navigation Bars, checkboxes only in Checkbox. '
                      'Pull the bulb cord for day and night.',
                      style: TextStyle(
                          color: context.springSubInk, height: 1.45),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 18),
              TextField(
                onChanged: (v) =>
                    setState(() => _query = v.trim().toLowerCase()),
                style: TextStyle(color: context.springInk),
                decoration: InputDecoration(
                  hintText: 'Search $total widgets…',
                  hintStyle: TextStyle(color: context.springSubInk),
                  prefixIcon: Icon(Icons.search_rounded,
                      color: context.springSubInk),
                  filled: true,
                  fillColor: context.springCard,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: BorderSide(
                        color: context.springPrimary.withValues(alpha: 0.25)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: BorderSide(
                        color: context.springPrimary.withValues(alpha: 0.25)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: BorderSide(
                        color: context.springPrimary, width: 1.6),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              _PalettePicker(
                selected: widget.palette,
                onChanged: widget.onPaletteChanged,
              ),
              const SizedBox(height: 14),
              if (_query.isNotEmpty) ...[
                Text(
                  results.isEmpty
                      ? 'No widgets match your search'
                      : '${results.length} result${results.length == 1 ? '' : 's'}',
                  style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: context.springSubInk),
                ),
                const SizedBox(height: 12),
                for (final (category, demo) in results)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: PressScale(
                      onTap: () => _open(category, demo.title),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: context.springCard,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color:
                                  context.springPrimary.withValues(alpha: 0.16)),
                        ),
                        child: Row(
                          children: [
                            Icon(category.icon, color: context.springPrimary),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(demo.title,
                                      style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: context.springInk)),
                                  Text('${category.name} · ${demo.hint}',
                                      style: TextStyle(
                                          color: context.springSubInk,
                                          fontSize: 12)),
                                ],
                              ),
                            ),
                            Icon(Icons.chevron_right_rounded,
                                color: context.springSubInk),
                          ],
                        ),
                      ),
                    ),
                  ),
              ] else
                GridView.count(
                  // Zero padding: the default inherits the status-bar
                  // inset, leaving a large gap above the grid.
                  padding: EdgeInsets.zero,
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                  childAspectRatio: 0.92,
                  children: [
                    for (var i = 0; i < _categories.length; i++)
                      _StaggerIn(
                        index: i,
                        child: PressScale(
                          onTap: () => _open(_categories[i]),
                          child: Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: context.springCard,
                              borderRadius: BorderRadius.circular(26),
                              border: Border.all(
                                  color: context.springPrimary
                                      .withValues(alpha: 0.16)),
                              boxShadow: [
                                BoxShadow(
                                  color: context.springIsDark
                                      ? Colors.black.withValues(alpha: 0.35)
                                      : context.springDeep
                                          .withValues(alpha: 0.08),
                                  blurRadius: 20,
                                  offset: const Offset(0, 9),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 46,
                                  height: 46,
                                  decoration: BoxDecoration(
                                    gradient: context.springFlood,
                                    borderRadius: BorderRadius.circular(15),
                                  ),
                                  child: Icon(_categories[i].icon,
                                      color: Colors.white, size: 24),
                                ),
                                Spacer(),
                                Text(_categories[i].name,
                                    style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w900,
                                        color: context.springInk)),
                                SizedBox(height: 3),
                                Text(_categories[i].blurb,
                                    style: TextStyle(
                                        color: context.springSubInk,
                                        fontSize: 12,
                                        height: 1.35)),
                                SizedBox(height: 8),
                                Text('${_categories[i].demos.length} widgets',
                                    style: TextStyle(
                                        color: context.springPrimary,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12)),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              SizedBox(height: 28),
              Center(
                child: Text(
                  'Spring UI · Premium Animated Widgets\nSmooth. Springy. Every Day.',
                  textAlign: TextAlign.center,
                  style:
                      TextStyle(color: context.springSubInk, height: 1.5),
                ),
              ),
            ],
          ),
          // Hanging bulb with pull cord, top-right corner.
          Positioned(
            top: 0,
            right: 10,
            child: PullCordThemeSwitch(
              isDark: widget.isDark,
              onToggle: widget.onToggleTheme,
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryScreen extends StatefulWidget {
  const _CategoryScreen({
    required this.category,
    required this.isDark,
    required this.onToggleTheme,
    this.highlight,
  });

  final _Category category;
  final bool isDark;
  final VoidCallback onToggleTheme;
  final String? highlight;

  @override
  State<_CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<_CategoryScreen> {
  final Map<String, GlobalKey> _keys = {};

  @override
  void initState() {
    super.initState();
    if (widget.highlight != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final key = _keys[widget.highlight];
        final ctx = key?.currentContext;
        if (ctx != null) {
          Scrollable.ensureVisible(
            ctx,
            duration: const Duration(milliseconds: 520),
            curve: Curves.easeOutCubic,
            alignment: 0.08,
          );
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final category = widget.category;
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: _MeshBackground()),
          ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 48),
            children: [
              // Header scrolls away with the demos (not sticky).
              SizedBox(
                height: 164,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: 0,
                      right: 72,
                      top: top + 16,
                      child: Row(
                        children: [
                          PressScale(
                            onTap: () => Navigator.of(context).pop(),
                            child: Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: context.springCard,
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: context.springPrimary
                                        .withValues(alpha: 0.18)),
                              ),
                              child: Icon(Icons.arrow_back_rounded,
                                  color: context.springInk),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(category.name,
                                    style: TextStyle(
                                        fontSize: 26,
                                        fontWeight: FontWeight.w900,
                                        color: context.springInk)),
                                Text(
                                    '${category.demos.length} widgets · ${category.blurb}',
                                    style: TextStyle(
                                        color: context.springSubInk,
                                        fontSize: 12)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Same hanging bulb as home: cord starts at the
                    // very top of the screen, fully visible, and it
                    // scrolls away with the header.
                    Positioned(
                      top: 0,
                      right: -10,
                      child: PullCordThemeSwitch(
                        isDark: widget.isDark,
                        onToggle: widget.onToggleTheme,
                      ),
                    ),
                  ],
                ),
              ),
              for (var i = 0; i < category.demos.length; i++)
                _section(i, category.demos[i]),
            ],
          ),
        ],
      ),
    );
  }

  Widget _section(int index, _Demo demo) {
    final highlighted = demo.title == widget.highlight;
    final key = _keys.putIfAbsent(demo.title, () => GlobalKey());
    return _StaggerIn(
      index: index,
      child: Container(
        key: key,
        margin: const EdgeInsets.only(top: 30),
        padding: highlighted ? const EdgeInsets.all(14) : EdgeInsets.zero,
        decoration: highlighted
            ? BoxDecoration(
                color: context.springPrimary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                    color: context.springPrimary.withValues(alpha: 0.35)),
              )
            : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  (index + 1).toString().padLeft(2, '0'),
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: context.springPrimary.withValues(alpha: 0.7),
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(demo.title,
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: context.springInk)),
                ),
                Text(demo.hint,
                    style: TextStyle(
                        color: context.springSubInk, fontSize: 12)),
              ],
            ),
            const SizedBox(height: 14),
            demo.builder(),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Self-contained demo wrappers (own their state)
// ---------------------------------------------------------------------------

const _navItems = [
  NavItem(Icons.home_rounded, 'Home'),
  NavItem(Icons.route_rounded, 'Route'),
  NavItem(Icons.location_on_rounded, 'Track'),
  NavItem(Icons.notifications_rounded, 'Alerts', badge: 3),
  NavItem(Icons.person_rounded, 'Profile'),
];

class _NavVariantDemo extends StatefulWidget {
  const _NavVariantDemo({required this.kind});

  final String kind;

  @override
  State<_NavVariantDemo> createState() => _NavVariantDemoState();
}

class _NavVariantDemoState extends State<_NavVariantDemo> {
  int _index = 0;
  bool _minimized = false;
  bool _searchMsg = false;
  Timer? _searchTimer;

  @override
  void dispose() {
    _searchTimer?.cancel();
    super.dispose();
  }

  void _showSearchMsg() {
    _searchTimer?.cancel();
    setState(() {
      _minimized = false;
      _searchMsg = true;
    });
    _searchTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _searchMsg = false);
    });
  }

  void _set(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    switch (widget.kind) {
      case 'pill':
        return FloatingPillNavBar(
            items: _navItems, index: _index, onChanged: _set);
      case 'dot':
        return DotIndicatorNavBar(
            items: _navItems, index: _index, onChanged: _set);
      case 'fab':
        return Padding(
          padding: const EdgeInsets.only(top: 24),
          child: CenterFabNavBar(
            items: const [
              NavItem(Icons.home_rounded, 'Home'),
              NavItem(Icons.route_rounded, 'Route'),
              NavItem(Icons.notifications_rounded, 'Alerts', badge: 3),
              NavItem(Icons.person_rounded, 'Profile'),
            ],
            index: _index > 3 ? 0 : _index,
            onChanged: _set,
            onCenterTap: () {},
          ),
        );
      case 'label':
        return LabelNavBar(items: _navItems, index: _index, onChanged: _set);
      case 'segment':
        return TopSegmentNav(
          labels: const ['Overview', 'Activity', 'Profile'],
          index: _index > 2 ? 0 : _index,
          onChanged: _set,
        );
      case 'rail':
        return Row(
          children: [
            SideRailNav(items: _navItems, index: _index, onChanged: _set),
            SizedBox(width: 18),
            Expanded(
              child: Text(
                'Selected: ${_navItems[_index].label}\n\n'
                'A vertical rail for tablets, foldables and desktop layouts.',
                style:
                    TextStyle(color: context.springSubInk, height: 1.45),
              ),
            ),
          ],
        );
      case 'shrink':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScrollShrinkNavBar(
              items: _navItems,
              index: _index,
              onChanged: _set,
              minimized: _minimized,
              onSearchTap: _showSearchMsg,
            ),
            // Inline message line under the bar: fades/slides in on
            // search tap, auto-hides after ~2 seconds. Height animates
            // only while shown, so no empty space is reserved.
            SizedBox(
              height: 44,
              child: Center(
                child: _searchMsg
                    ? Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: 1),
                        duration: const Duration(milliseconds: 320),
                        curve: Curves.easeOutCubic,
                        builder: (context, t, child) => Opacity(
                          opacity: t,
                          child: Transform.translate(
                            offset: Offset(0, 8 * (1 - t)),
                            child: child,
                          ),
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 7),
                          decoration: BoxDecoration(
                            color: context.springPrimary
                                .withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                                color: context.springPrimary
                                    .withValues(alpha: 0.35)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.search_rounded,
                                  size: 15, color: context.springPrimary),
                              const SizedBox(width: 6),
                              Text('Search tapped',
                                  style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: context.springInk)),
                            ],
                          ),
                        ),
                      ),
                    )
                    : const SizedBox.shrink(),
              ),
            ),
            TextButton(
              onPressed: () =>
                  setState(() => _minimized = !_minimized),
              child: Text(_minimized
                  ? 'Expand bar (scroll up)'
                  : 'Minimise bar (scroll down)'),
            ),
          ],
        );
      case 'gooey':
        return GooeyCenterNavBar(
          items: const [
            NavItem(Icons.home_rounded, 'Home'),
            NavItem(Icons.route_rounded, 'Route'),
            NavItem(Icons.notifications_rounded, 'Alerts', badge: 3),
            NavItem(Icons.person_rounded, 'Profile'),
          ],
          index: _index > 3 ? 0 : _index,
          onChanged: _set,
          actions: const [
            NavAction(Icons.camera_alt_rounded, 'Photo'),
            NavAction(Icons.edit_rounded, 'Post'),
            NavAction(Icons.mic_rounded, 'Voice'),
          ],
        );
      case 'sag':
        return SaggingBallNavBar(
            items: _navItems, index: _index, onChanged: _set);
      case 'wavy':
        return WavyNavBar(
            items: _navItems, index: _index, onChanged: _set);
      case 'pogo':
        return PogoNavBar(
            items: _navItems, index: _index, onChanged: _set);
      case 'magnetic':
        return MagneticNavBar(
            items: _navItems, index: _index, onChanged: _set);
      case 'ink':
        return InkWipeNavBar(
            items: _navItems, index: _index, onChanged: _set);
      case 'island':
        return DynamicIslandNavBar(
            items: _navItems, index: _index, onChanged: _set);
      case 'orbit':
        return OrbitNavBar(
            items: _navItems, index: _index, onChanged: _set);
      case 'rope':
        return ElasticRopeNavBar(
            items: _navItems, index: _index, onChanged: _set);
      case 'split':
        return LiquidSplitNavBar(
            items: _navItems, index: _index, onChanged: _set);
      case 'particle':
        return ParticleTrailNavBar(
            items: _navItems, index: _index, onChanged: _set);
      default:
        return LiquidGlassNavBar(
          items: const [
            NavItem(Icons.home_outlined, 'Home'),
            NavItem(Icons.alt_route_rounded, 'Route'),
            NavItem(Icons.place_outlined, 'Track'),
            NavItem(Icons.notifications_none_rounded, 'Alerts', badge: 3),
            NavItem(Icons.person_outline_rounded, 'Profile'),
          ],
          index: _index,
          onChanged: _set,
        );
    }
  }
}

class _TabsDemo extends StatefulWidget {
  const _TabsDemo();

  @override
  State<_TabsDemo> createState() => _TabsDemoState();
}

class _TabsDemoState extends State<_TabsDemo> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return LiquidTabs(
      labels: const ['Overview', 'Activity', 'Profile'],
      index: _index,
      onChanged: (i) => setState(() => _index = i),
    );
  }
}

class _NewTabsDemo extends StatefulWidget {
  const _NewTabsDemo({required this.kind});
  final String kind;
  @override
  State<_NewTabsDemo> createState() => _NewTabsDemoState();
}

class _NewTabsDemoState extends State<_NewTabsDemo> {
  int _index = 0;
  static const _labels = ['Overview', 'Activity', 'Profile'];
  void _set(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    switch (widget.kind) {
      case 'gooey':
        return GooeyTabs(labels: _labels, index: _index, onChanged: _set);
      case 'underline':
        return UnderlineMorphTabs(
            labels: _labels, index: _index, onChanged: _set);
      case 'expand':
        return IconExpandTabs(
          items: const [
            NavItem(Icons.home_rounded, 'Home'),
            NavItem(Icons.route_rounded, 'Route'),
            NavItem(Icons.location_on_rounded, 'Track'),
            NavItem(Icons.person_rounded, 'Profile'),
          ],
          index: _index,
          onChanged: _set,
        );
      case 'pill':
        return PillSlideTabs(labels: _labels, index: _index, onChanged: _set);
      case 'segmented':
        return SegmentedGlassTabs(
            labels: _labels, index: _index, onChanged: _set);
      case 'magnetic':
        return MagneticSnapTabs(
            labels: _labels, index: _index, onChanged: _set);
      case 'wave':
        return WaveFillTabs(labels: _labels, index: _index, onChanged: _set);
      case 'orbit':
        return OrbitDotTabs(labels: _labels, index: _index, onChanged: _set);
      case 'flip':
        return Flip3DTabs(labels: _labels, index: _index, onChanged: _set);
      case 'rope':
        return ElasticRopeTabs(
            labels: _labels, index: _index, onChanged: _set);
      case 'burst':
        return ParticleBurstTabs(
            labels: _labels, index: _index, onChanged: _set);
      case 'scramble':
        return TextScrambleTabs(
            labels: _labels, index: _index, onChanged: _set);
      default:
        return LiquidLensTabs(
            labels: _labels, index: _index, onChanged: _set);
    }
  }
}

class _TogglesDemo extends StatefulWidget {
  const _TogglesDemo();

  @override
  State<_TogglesDemo> createState() => _TogglesDemoState();
}

class _TogglesDemoState extends State<_TogglesDemo> {
  final List<bool> _toggles = [true, true, false];

  Widget _row(int i, String title, String sub, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: context.springInk)),
                Text(sub,
                    style: TextStyle(
                        color: context.springSubInk, fontSize: 12)),
              ],
            ),
          ),
          ElasticToggle(
            value: _toggles[i],
            icon: icon,
            onChanged: (v) => setState(() => _toggles[i] = v),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _row(0, 'Live tracking', 'See live location in real time',
            Icons.location_on_rounded),
        _row(1, 'Pickup alerts', 'Get notified on arrival',
            Icons.notifications_rounded),
        _row(2, 'Evening trip mode', 'For the evening return trip',
            Icons.wb_sunny_rounded),
      ],
    );
  }
}

class _SpringToggleDemo extends StatefulWidget {
  const _SpringToggleDemo({required this.style});

  final SpringToggleStyle style;

  @override
  State<_SpringToggleDemo> createState() => _SpringToggleDemoState();
}

class _SpringToggleDemoState extends State<_SpringToggleDemo> {
  bool _on = true;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: SpringToggle(
        value: _on,
        style: widget.style,
        onChanged: (v) => setState(() => _on = v),
      ),
    );
  }
}

class _CheckboxDemo extends StatefulWidget {
  const _CheckboxDemo({required this.style, required this.label});

  final SpringCheckboxStyle style;
  final String label;

  @override
  State<_CheckboxDemo> createState() => _CheckboxDemoState();
}

class _CheckboxDemoState extends State<_CheckboxDemo> {
  bool _checked = true;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: SpringCheckbox(
        value: _checked,
        style: widget.style,
        label: widget.label,
        onChanged: (v) => setState(() => _checked = v),
      ),
    );
  }
}

class _QuantityDemo extends StatefulWidget {
  const _QuantityDemo({required this.style});

  final QuantityStepperStyle style;

  @override
  State<_QuantityDemo> createState() => _QuantityDemoState();
}

class _QuantityDemoState extends State<_QuantityDemo> {
  int _value = 1;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: QuantityStepper(
        value: _value,
        style: widget.style,
        min: 0,
        max: 10,
        onChanged: (v) => setState(() => _value = v),
      ),
    );
  }
}

class _BookmarkDemo extends StatefulWidget {
  const _BookmarkDemo();

  @override
  State<_BookmarkDemo> createState() => _BookmarkDemoState();
}

class _BookmarkDemoState extends State<_BookmarkDemo> {
  bool _saved = false;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: BookmarkMorph(
        saved: _saved,
        onChanged: (v) => setState(() => _saved = v),
      ),
    );
  }
}

class _PlayPauseDemo extends StatefulWidget {
  const _PlayPauseDemo();

  @override
  State<_PlayPauseDemo> createState() => _PlayPauseDemoState();
}

class _PlayPauseDemoState extends State<_PlayPauseDemo> {
  bool _playing = false;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: PlayPauseMorph(
        playing: _playing,
        onChanged: (v) => setState(() => _playing = v),
      ),
    );
  }
}

class _BulbDemo extends StatefulWidget {
  const _BulbDemo();

  @override
  State<_BulbDemo> createState() => _BulbDemoState();
}

class _BulbDemoState extends State<_BulbDemo> {
  bool _dark = true;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        PullCordThemeSwitch(
          isDark: _dark,
          onToggle: () => setState(() => _dark = !_dark),
        ),
        SizedBox(width: 16),
        Expanded(
          child: Text(
            'Pull the cord or tap the bulb. '
            'The same switch sits in the top-right corner of every '
            'screen and flips the whole app between night and day.',
            style: TextStyle(color: context.springSubInk, height: 1.45),
          ),
        ),
      ],
    );
  }
}

class _SeatsDemo extends StatefulWidget {
  const _SeatsDemo();

  @override
  State<_SeatsDemo> createState() => _SeatsDemoState();
}

class _SeatsDemoState extends State<_SeatsDemo> {
  int _seats = 2;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SeatStepper(
        value: _seats,
        onChanged: (v) => setState(() => _seats = v),
      ),
    );
  }
}

class _PaginationDemo extends StatefulWidget {
  const _PaginationDemo();

  @override
  State<_PaginationDemo> createState() => _PaginationDemoState();
}

class _PaginationDemoState extends State<_PaginationDemo> {
  int _page = 1;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        PaginationPill(
          page: _page,
          totalPages: 12,
          onChanged: (p) => setState(() => _page = p),
        ),
        SizedBox(height: 10),
        Text(
          'Showing ${(_page - 1) * 20 + 1}–${_page * 20} of 240 items',
          style: TextStyle(color: context.springSubInk),
        ),
      ],
    );
  }
}

class _StaggerIn extends StatefulWidget {
  const _StaggerIn({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<_StaggerIn> createState() => _StaggerInState();
}

class _StaggerInState extends State<_StaggerIn> {
  bool _shown = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(
        Duration(milliseconds: 10 * (widget.index > 4 ? 4 : widget.index)),
        () {
      if (mounted) setState(() => _shown = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return AnimatedOpacity(
      opacity: _shown ? 1 : 0,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      child: AnimatedSlide(
        offset: _shown ? Offset.zero : const Offset(0, 0.06),
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}


/// Horizontal palette swatch row: tap a swatch and the whole app —
/// background glow, header, cards and widget gradients — recolors.
class _PalettePicker extends StatelessWidget {
  const _PalettePicker({required this.selected, required this.onChanged});

  final SpringPalette selected;
  final ValueChanged<SpringPalette> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.palette_rounded,
                size: 18, color: context.springPrimary),
            SizedBox(width: 8),
            Text('Colour palette',
                style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                    color: context.springInk)),
            SizedBox(width: 8),
            Expanded(
              child: Text(selected.name,
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: context.springSubInk)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 54,
          child: OverflowBox(
            maxWidth: MediaQuery.sizeOf(context).width,
            child: SizedBox(
              width: MediaQuery.sizeOf(context).width,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                scrollDirection: Axis.horizontal,
            itemCount: SpringPalettes.all.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, i) {
              final palette = SpringPalettes.all[i];
              final active = palette == selected;
              return PressScale(
                onTap: () => onChanged(palette),
                child: Tooltip(
                  message: palette.name,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 320),
                    curve: Curves.easeOutCubic,
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      gradient: palette.flood,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: active
                            ? context.springInk
                            : Colors.white.withValues(alpha: 0.35),
                        width: active ? 2.6 : 1.2,
                      ),
                    ),
                    child: active
                        ? const Icon(Icons.check_rounded,
                            color: Colors.white, size: 24)
                        : null,
                  ),
                ),
              );
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(selected.description,
            style: TextStyle(color: context.springSubInk, fontSize: 12)),
      ],
    );
  }
}

/// Ambient background: deep navy with blue/violet glow orbs at night
/// (liquid glass pops), soft white mesh in day mode.
class _MeshBackground extends StatelessWidget {
  const _MeshBackground();

  @override
  Widget build(BuildContext context) {
    final dark = context.springIsDark;
    return AnimatedContainer(
      duration: Duration(milliseconds: 520),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: dark
            ? context.springPalette.backgroundDark
            : context.springPalette.backgroundLight,
      ),
      child: Stack(
        children: [
          Positioned(
            top: -120,
            right: -80,
            child: _glow(
                340,
                context.springPrimary
                    .withValues(alpha: dark ? 0.34 : 0.20)),
          ),
          Positioned(
            top: 420,
            left: -140,
            child: _glow(
                340,
                context.springDeep
                    .withValues(alpha: dark ? 0.30 : 0.22)),
          ),
          Positioned(
            bottom: -60,
            right: -60,
            child: _glow(
                320,
                context.springAccent
                    .withValues(alpha: dark ? 0.16 : 0.28)),
          ),
        ],
      ),
    );
  }

  Widget _glow(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
      ),
    );
  }
}

class _LabelledToggleDemo extends StatefulWidget {
  const _LabelledToggleDemo({required this.label, required this.style});

  final String label;
  final SpringToggleStyle style;

  @override
  State<_LabelledToggleDemo> createState() => _LabelledToggleDemoState();
}

class _LabelledToggleDemoState extends State<_LabelledToggleDemo> {
  bool _on = true;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            widget.label,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 15,
              color: context.springInk,
            ),
          ),
        ),
        SpringToggle(
          value: _on,
          style: widget.style,
          onChanged: (v) => setState(() => _on = v),
        ),
      ],
    );
  }
}

class _SpringButtonStylesDemo extends StatelessWidget {
  const _SpringButtonStylesDemo();

  @override
  Widget build(BuildContext context) {
    const styles = <(String, SpringButtonStyle)>[
      ('01 Glass', SpringButtonStyle.glass),
      ('02 Liquid Glass', SpringButtonStyle.liquidGlass),
      ('03 Neumorphic', SpringButtonStyle.neumorphic),
      ('04 Brutalist', SpringButtonStyle.brutalist),
      ('05 Aurora Glow', SpringButtonStyle.auroraGlow),
      ('06 Clay', SpringButtonStyle.clay),
      ('07 Tactile 3D', SpringButtonStyle.tactile3d),
      ('08 Morphing', SpringButtonStyle.morphing),
    ];
    return Column(
      children: [
        for (final (name, style) in styles)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Row(
              children: [
                SizedBox(
                  width: 118,
                  child: Text(
                    name,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      color: context.springSubInk,
                    ),
                  ),
                ),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: SpringButton(
                      label: 'Get started',
                      style: style,
                      width: style == SpringButtonStyle.morphing
                          ? 190
                          : null,
                      onTap: () {},
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}


/// Scroll behaviour without the iOS elastic bounce: lists stop
/// firmly at their edges on every screen.
class _NoBounceScrollBehavior extends ScrollBehavior {
  const _NoBounceScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const ClampingScrollPhysics();

  @override
  Widget buildOverscrollIndicator(
          BuildContext context, Widget child, ScrollableDetails details) =>
      child;
}
