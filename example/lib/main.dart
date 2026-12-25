import 'package:flutter/material.dart';
import 'package:spring_ui/spring_ui.dart';

void main() => runApp(const SpringUiExampleApp());

/// Spring UI example app: browse 100+ animated widgets by category,
/// or search across every category.
class SpringUiExampleApp extends StatelessWidget {
  const SpringUiExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Spring UI',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.white,
        colorScheme: ColorScheme.fromSeed(seedColor: SpringColors.primary),
      ),
      home: const _HomeScreen(),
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

final List<_Category> _categories = [
  _Category(
    name: 'Navigation',
    blurb: 'Bars, tabs, docks and drawers',
    icon: Icons.explore_rounded,
    demos: [
      _Demo('Liquid Tabs', 'Drag the lens', () => const _TabsDemo()),
      _Demo('Liquid Glass Bottom Nav', 'Slide your finger', () => const _NavVariantDemo(kind: 'glass')),
      _Demo('Floating Pill Nav', 'Selected item expands', () => const _NavVariantDemo(kind: 'pill')),
      _Demo('Dot Indicator Nav', 'Gliding dot', () => const _NavVariantDemo(kind: 'dot')),
      _Demo('Center FAB Nav', 'Raised action button', () => const _NavVariantDemo(kind: 'fab')),
      _Demo('Label Nav Bar', 'Slide your finger', () => const _NavVariantDemo(kind: 'label')),
      _Demo('Top Segment Nav', 'Segmented control', () => const _NavVariantDemo(kind: 'segment')),
      _Demo('Side Rail Nav', 'For tablet and desktop', () => const _NavVariantDemo(kind: 'rail')),
      _Demo('Pagination Pill', 'Change page', () => const _PaginationDemo()),
      _Demo('Swipe Delete Row', 'Slide left', () => const SwipeDeleteRow(
                    title: 'Saturday extra trip',
                    subtitle: 'Dec 19 · 8:00 AM · Route 4',
                    trailing: '2h',
                  )),
      _Demo('Quick Search', 'Tap the button', () => const QuickSearchExpand()),
      _Demo('Reorder Stops', 'Drag to reorder', () => const ReorderStops()),
      _Demo('Expanding Action Bar', 'Tap +', () => const ExpandingActionBar()),
      _Demo('Origin Menu + Accordion', 'Open it', () => const Column(children: [
                      OriginMenu(),
                      SizedBox(height: 20),
                      AccordionReveal(),
                    ])),
      _Demo('Directional Tabs', 'Switch tabs', () => const DirectionalTabs()),
      _Demo('Magnetic Dock + Pin', 'Drag to tilt', () => const Column(children: [
                      MagneticDock(),
                      SizedBox(height: 20),
                      SpringLaunchPin(),
                    ])),
      _Demo('Gooey FAB Menu', 'Open it', () => const GooeyFabMenu()),
      _Demo('Radial Menu', 'Open it', () => const RadialMenu()),
      _Demo('Elastic Drawer', 'Drag', () => const ElasticDrawer()),
    ],
  ),
  _Category(
    name: 'Inputs',
    blurb: 'Fields, pickers, toggles and sliders',
    icon: Icons.tune_rounded,
    demos: [
      _Demo('OTP Fusion', 'Enter 4 digits', () => const OtpFusion()),
      _Demo('Liquid Glass Calendar', 'Tap or slide', () => const LiquidGlassCalendar()),
      _Demo('Elastic Toggles', 'Tap the switches', () => const _TogglesDemo()),
      _Demo('Seat Stepper', 'Tap + / −', () => const _SeatsDemo()),
      _Demo('Password Strength', 'Start typing', () => const PasswordStrengthField()),
      _Demo('Liquid Rating', 'Slide across the stars', () => const LiquidRating()),
      _Demo('Toggle Squash + Hold', 'Tap / hold', () => const Column(children: [
                      ToggleSquash(),
                      SizedBox(height: 26),
                      HoldToConfirm(),
                    ])),
      _Demo('Velocity Tilt + Scrubber', 'Slide it', () => const Column(children: [
                      VelocityTiltSlider(),
                      SizedBox(height: 16),
                      DetentScrubber(),
                    ])),
      _Demo('Heavy Limit', 'Set a limit', () => const HeavyLimitCard()),
      _Demo('App Text Field', 'For login & registration', () => const Column(children: [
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
      _Demo('Profile Selector', 'Choose a profile', () => const ChildSelector()),
      _Demo('Seat Map', 'Choose your seats', () => const SeatMap()),
      _Demo('Schedule Picker', 'Day + time', () => const SchedulePicker()),
      _Demo('PIN Pad', 'For app lock', () => const PinPad()),
      _Demo('Chat Composer', 'Send a message', () => const ChatComposer()),
      _Demo('Radio Bloom', 'Choose one', () => const RadioBloom()),
      _Demo('Equalizer Volume', 'Drag the slider', () => const EqualizerVolume()),
      _Demo('Star Cascade', 'Rate it', () => const StarCascade()),
    ],
  ),
  _Category(
    name: 'Buttons',
    blurb: 'Press, slide, hold and morph',
    icon: Icons.smart_button_rounded,
    demos: [
      _Demo('Split Confirm', 'Confirm pickup', () => const SplitConfirm()),
      _Demo('Slide to Confirm', 'Drag', () => const SlideToConfirm()),
      _Demo('Magnetic + Pill Glide', 'Drag / tap', () => const Column(children: [
                      MagneticButton(),
                      SizedBox(height: 24),
                      TapPillGlide(),
                    ])),
      _Demo('Button Progress + Copy', 'Tap it', () => const Column(children: [
                      ButtonToProgress(),
                      SizedBox(height: 20),
                      CopyToCheck(),
                    ])),
      _Demo('Snow Cap Button', 'Tap it', () => const Padding(
                      padding: EdgeInsets.only(top: 16),
                      child: SnowCapButton(),
                    )),
      _Demo('App Button', 'Loading / Success', () => const ButtonDemo()),
      _Demo('Bottom Sheet', 'Open it', () => Builder(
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
      _Demo('Shine Sweep', 'Shine sweep', () => const ShineSweepButton()),
    ],
  ),
  _Category(
    name: 'Feedback',
    blurb: 'Toasts, badges and celebrations',
    icon: Icons.chat_bubble_rounded,
    demos: [
      _Demo('Live Island', 'Tap to expand', () => const LiveIsland()),
      _Demo('Reaction Dock', 'Drag to tilt', () => const ReactionDock()),
      _Demo('Particles + Gift', 'Switch mode', () => const ParticleGiftCard()),
      _Demo('Toast Stack', 'Swipe them', () => const ToastStack()),
      _Demo('Undo Countdown', 'Tap Undo', () => const UndoCountdown()),
      _Demo('Face ID · Save · Call', 'Try them all', () => const Column(children: [
                      FaceIdUnlock(),
                      SizedBox(height: 26),
                      MagneticSave(),
                      SizedBox(height: 26),
                      DynamicCall(),
                    ])),
      _Demo('Empty / Error State', 'Toggle it', () => const EmptyErrorState()),
      _Demo('Offline Banner', 'Online/Offline', () => const OfflineBanner()),
      _Demo('Success Badge', 'Tap to replay', () => const SuccessBadge()),
      _Demo('Bell Ring', 'Tap it', () => const BellRing()),
      _Demo('Confetti Cannon', 'Celebrate', () => const ConfettiCannon()),
    ],
  ),
  _Category(
    name: 'Charts',
    blurb: 'Numbers that move beautifully',
    icon: Icons.bar_chart_rounded,
    demos: [
      _Demo('Profile Card', 'Tap to expand', () => const GuardianProfileCard()),
      _Demo('Live Download', 'Save your pass', () => const LiveDownloadButton()),
      _Demo('Avatar Stack', 'Tap the stack', () => const StudentAvatarStack()),
      _Demo('Booking Stepper', 'Keep tapping Next', () => const BookingStepper()),
      _Demo('Bento Summary', 'Tap the blue card', () => const BentoTripSummary()),
      _Demo('Swap Route Card', 'Tap swap', () => const SwapRouteCard()),
      _Demo('Sparkline Tile', 'Animated chart', () => const Row(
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
      _Demo('Balance + Family Split', 'Top up', () => const PassBalanceSplit()),
      _Demo('Countdown Ring', 'ETA', () => const CountdownRing()),
      _Demo('Live Route Timeline', 'Live tracking', () => const LiveRouteTimeline()),
      _Demo('Price Breakdown', 'See the breakdown', () => const FareBreakdown()),
      _Demo('Spring Gauge', 'Drag the slider', () => const SpringGauge()),
      _Demo('Flip Clock', 'ETA clock', () => const FlipClock()),
      _Demo('Battery Charge', 'Charging', () => const BatteryCharge()),
      _Demo('Slot Odometer', 'Rolling digits', () => const SlotOdometer()),
      _Demo('Donut Chart', 'Tap to replay', () => const DonutChart()),
      _Demo('Bar Chart Grow', 'Tap a bar', () => const BarChartGrow()),
      _Demo('Heatmap Calendar', 'Cells pop in', () => const HeatmapCalendar()),
    ],
  ),
  _Category(
    name: 'Loaders',
    blurb: 'Waiting, made delightful',
    icon: Icons.hourglass_top_rounded,
    demos: [
      _Demo('Skeleton → Card', 'Watch it load', () => const SkeletonTripCard()),
      _Demo('Loader Pack', 'All looping', () => const LoaderPack()),
      _Demo('Typing Dots', 'In chat', () => const TypingDots()),
      _Demo('Pulse Rings', 'On arrival', () => const PulseRings()),
      _Demo('Breathing AI Orb', 'Tap it', () => const BreathingOrb()),
      _Demo('AI Thinking', 'Shine sweep', () => const AiThinking()),
      _Demo('Pull Refresh Orb', 'Pull down', () => const PullRefreshOrb()),
    ],
  ),
  _Category(
    name: 'Effects',
    blurb: 'Pure visual magic',
    icon: Icons.auto_awesome_rounded,
    demos: [
      _Demo('Liquid Heart', 'Tap the heart', () => const LiquidHeart()),
      _Demo('Shared Morph Card', 'Tap the card', () => const SharedMorphCard()),
      _Demo('Overscroll + Cascade', 'Pull down', () => const OverscrollCascade()),
      _Demo('Parallax Header', 'Scroll inside', () => const ParallaxHeader()),
      _Demo('Micro Board 56', 'All looping', () => const MicroBoard56()),
      _Demo('Aurora Mesh Card', 'Drifting colours', () => const AuroraMeshCard()),
      _Demo('Holographic Tilt', 'Tilt it', () => const HoloTiltCard()),
      _Demo('Liquid Wave Ring', 'Drag the slider', () => const LiquidWaveRing()),
      _Demo('Particle Field', 'Drag to tilt', () => const ParticleField()),
      _Demo('Stacked Card Deck', 'Drag', () => const StackedCardDeck()),
      _Demo('Text Scramble', 'Tap it', () => const TextScramble()),
      _Demo('Gradient Beam', 'Beam in motion', () => const GradientBeamCard()),
      _Demo('Marquee Ticker', 'Scrolling', () => const MarqueeTicker()),
      _Demo('Orbit Avatars', 'Orbiting', () => const OrbitAvatars()),
      _Demo('Ripple Tap', 'Tap anywhere', () => const RippleTapSurface()),
      _Demo('Starfield Warp', 'Stars in flight', () => const StarfieldWarp()),
      _Demo('Spotlight Card', 'Drag to tilt', () => const SpotlightCard()),
      _Demo('Fractal Spiral', 'Mathematical art', () => const FractalSpiral()),
      _Demo('Voice Waveform', 'Drag', () => const VoiceWaveform()),
      _Demo('Circular Text', 'Rotating text', () => const CircularTextBadge()),
      _Demo('Magnetic Dot Grid', 'Drag to tilt', () => const MagneticDotGrid()),
      _Demo('Double Tap Heart', 'Double-tap to like', () => const DoubleTapHeart()),
      _Demo('Gradient Avatar Ring', 'Tap it', () => const GradientAvatarRing()),
      _Demo('Neon Route', 'Glowing route', () => const NeonRoute()),
    ],
  ),
];

class _HomeScreen extends StatefulWidget {
  const _HomeScreen();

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
        pageBuilder: (_, __, ___) =>
            _CategoryScreen(category: category, highlight: highlight),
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
                demo.hint.toLowerCase().contains(_query))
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
              const Text('Spring UI',
                  style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                      color: SpringColors.deep)),
              Text('$total premium animated widgets',
                  style: const TextStyle(
                      color: SpringColors.navy,
                      fontWeight: FontWeight.w700,
                      fontSize: 16)),
              const SizedBox(height: 6),
              const Text(
                'Liquid glass, spring physics and micro-interactions. '
                'Pick a category, then tap, drag and slide everything.',
                style: TextStyle(color: SpringColors.navy, height: 1.45),
              ),
              const SizedBox(height: 18),
              TextField(
                onChanged: (v) =>
                    setState(() => _query = v.trim().toLowerCase()),
                decoration: InputDecoration(
                  hintText: 'Search $total widgets…',
                  prefixIcon: const Icon(Icons.search_rounded),
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.8),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: BorderSide(
                        color: SpringColors.primary.withValues(alpha: 0.25)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: BorderSide(
                        color: SpringColors.primary.withValues(alpha: 0.25)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: const BorderSide(
                        color: SpringColors.primary, width: 1.6),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              if (_query.isNotEmpty) ...[
                Text(
                  results.isEmpty
                      ? 'No widgets match your search'
                      : '${results.length} result${results.length == 1 ? '' : 's'}',
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, color: SpringColors.navy),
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
                          color: Colors.white.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color:
                                  SpringColors.primary.withValues(alpha: 0.16)),
                        ),
                        child: Row(
                          children: [
                            Icon(category.icon, color: SpringColors.deep),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(demo.title,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w800)),
                                  Text('${category.name} · ${demo.hint}',
                                      style: const TextStyle(
                                          color: SpringColors.navy,
                                          fontSize: 12)),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right_rounded,
                                color: SpringColors.navy),
                          ],
                        ),
                      ),
                    ),
                  ),
              ] else
                GridView.count(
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
                              color: Colors.white.withValues(alpha: 0.85),
                              borderRadius: BorderRadius.circular(26),
                              border: Border.all(
                                  color: SpringColors.primary
                                      .withValues(alpha: 0.16)),
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      SpringColors.deep.withValues(alpha: 0.08),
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
                                    gradient: Glass.flood,
                                    borderRadius: BorderRadius.circular(15),
                                  ),
                                  child: Icon(_categories[i].icon,
                                      color: Colors.white, size: 24),
                                ),
                                const Spacer(),
                                Text(_categories[i].name,
                                    style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w900)),
                                const SizedBox(height: 3),
                                Text(_categories[i].blurb,
                                    style: const TextStyle(
                                        color: SpringColors.navy,
                                        fontSize: 12,
                                        height: 1.35)),
                                const SizedBox(height: 8),
                                Text('${_categories[i].demos.length} widgets',
                                    style: const TextStyle(
                                        color: SpringColors.deep,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12)),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              const SizedBox(height: 28),
              const Center(
                child: Text(
                  'Spring UI · Premium Animated Widgets\nSmooth. Springy. Every Day.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: SpringColors.navy, height: 1.5),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CategoryScreen extends StatefulWidget {
  const _CategoryScreen({required this.category, this.highlight});

  final _Category category;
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
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: _MeshBackground()),
          ListView(
            padding: EdgeInsets.fromLTRB(
              20,
              MediaQuery.paddingOf(context).top + 16,
              20,
              48,
            ),
            children: [
              Row(
                children: [
                  PressScale(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.85),
                        shape: BoxShape.circle,
                        border: Border.all(
                            color:
                                SpringColors.primary.withValues(alpha: 0.18)),
                      ),
                      child: const Icon(Icons.arrow_back_rounded,
                          color: SpringColors.deep),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(category.name,
                            style: const TextStyle(
                                fontSize: 26, fontWeight: FontWeight.w900)),
                        Text(
                            '${category.demos.length} widgets · ${category.blurb}',
                            style: const TextStyle(
                                color: SpringColors.navy, fontSize: 12)),
                      ],
                    ),
                  ),
                ],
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
                color: SpringColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                    color: SpringColors.primary.withValues(alpha: 0.35)),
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
                    color: SpringColors.primary.withValues(alpha: 0.6),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(demo.title,
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w900)),
                ),
                Text(demo.hint,
                    style: const TextStyle(
                        color: SpringColors.navy, fontSize: 12)),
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
            const SizedBox(width: 18),
            Expanded(
              child: Text(
                'Selected: ${_navItems[_index].label}\n\n'
                'A vertical rail for tablets, foldables and desktop layouts.',
                style: const TextStyle(color: SpringColors.navy, height: 1.45),
              ),
            ),
          ],
        );
      default:
        return LiquidGlassNavBar(
            items: _navItems, index: _index, onChanged: _set);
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
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 15)),
                Text(sub,
                    style: const TextStyle(
                        color: SpringColors.navy, fontSize: 12)),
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
        const SizedBox(height: 10),
        Text(
          'Showing ${(_page - 1) * 20 + 1}–${_page * 20} of 240 items',
          style: const TextStyle(color: SpringColors.navy),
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
        Duration(milliseconds: 55 * (widget.index > 12 ? 12 : widget.index)),
        () {
      if (mounted) setState(() => _shown = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return AnimatedOpacity(
      opacity: _shown ? 1 : 0,
      duration: const Duration(milliseconds: 460),
      curve: Curves.easeOut,
      child: AnimatedSlide(
        offset: _shown ? Offset.zero : const Offset(0, 0.06),
        duration: const Duration(milliseconds: 460),
        curve: Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

class _MeshBackground extends StatelessWidget {
  const _MeshBackground();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(color: Colors.white),
      child: Stack(
        children: [
          Positioned(
            top: -120,
            right: -80,
            child: _glow(320, SpringColors.primary.withValues(alpha: 0.20)),
          ),
          Positioned(
            top: 420,
            left: -140,
            child: _glow(320, SpringColors.deep.withValues(alpha: 0.22)),
          ),
          Positioned(
            bottom: -60,
            right: -60,
            child: _glow(300, SpringColors.accent.withValues(alpha: 0.28)),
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
