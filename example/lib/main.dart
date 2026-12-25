import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:spring_ui/spring_ui.dart';

void main() => runApp(const SpringUiExampleApp());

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
        colorScheme: ColorScheme.fromSeed(seedColor: SpringColors.primaryColor),
      ),
      home: const _DemoGallery(),
    );
  }
}

class _DemoGallery extends StatefulWidget {
  const _DemoGallery();

  @override
  State<_DemoGallery> createState() => _DemoGalleryState();
}

class _DemoGalleryState extends State<_DemoGallery> {
  int _navIndex = 0;
  bool _navCompact = false;
  int _tabIndex = 0;
  final List<bool> _toggles = [true, true, false];
  int _seats = 2;
  int _page = 1;
  String _query = '';

  static const _navItems = [
    NavItem(Icons.home_rounded, 'Home'),
    NavItem(Icons.route_rounded, 'Route'),
    NavItem(Icons.location_on_rounded, 'Track'),
    NavItem(Icons.notifications_rounded, 'Alerts', badge: 3),
    NavItem(Icons.person_rounded, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: _MeshBackground()),
          NotificationListener<UserScrollNotification>(
            onNotification: (n) {
              if (n.direction == ScrollDirection.reverse && !_navCompact) {
                setState(() => _navCompact = true);
              } else if (n.direction == ScrollDirection.forward && _navCompact) {
                setState(() => _navCompact = false);
              }
              return false;
            },
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                20,
                MediaQuery.paddingOf(context).top + 20,
                20,
                130,
              ),
              children: [
                const Text('Spring UI',
                    style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        color: SpringColors.shadeColorTwo)),
                const Text('100 premium animated widgets',
                    style: TextStyle(
                        color: SpringColors.subFontColor,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                const Text(
                  'Liquid glass, spring physics and micro-interactions — tap, drag and slide everything.',
                  style: TextStyle(color: SpringColors.subFontColor, height: 1.4),
                ),
                const SizedBox(height: 18),
                TextField(
                  onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
                  decoration: InputDecoration(
                    hintText: 'Search 100 widgets…',
                    prefixIcon: const Icon(Icons.search_rounded),
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.75),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(999),
                      borderSide: BorderSide(
                          color: SpringColors.primaryColor.withValues(alpha: 0.25)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(999),
                      borderSide: BorderSide(
                          color: SpringColors.primaryColor.withValues(alpha: 0.25)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(999),
                      borderSide:
                          const BorderSide(color: SpringColors.primaryColor, width: 1.6),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                if (_query.isEmpty) const LiveIsland(),
                _section(1, 'Liquid Tabs', 'Drag the lens',
                    LiquidTabs(
                      labels: const ['Overview', 'Activity', 'Profile'],
                      index: _tabIndex,
                      onChanged: (i) => setState(() => _tabIndex = i),
                    )),
                _section(2, 'OTP Fusion', 'Enter 4 digits', const OtpFusion()),
                _section(3, 'Liquid Glass Calendar', 'Tap or slide',
                    const LiquidGlassCalendar()),
                _section(
                  4,
                  'Liquid Glass Bottom Nav',
                  'Slide your finger',
                  const Text(
                    'The navigation bar floats at the bottom of the screen ↓\nSlide your finger across it — the glass lens follows, and scrolling down shrinks the bar.',
                    style: TextStyle(color: SpringColors.subFontColor, height: 1.45),
                  ),
                ),
                _section(
                  5,
                  'Elastic Toggles',
                  'Tap the switches',
                  Column(
                    children: [
                      _toggleRow(0, 'Live tracking',
                          'See live location in real time', Icons.location_on_rounded),
                      _toggleRow(1, 'Pickup alerts',
                          'Get notified on arrival', Icons.notifications_rounded),
                      _toggleRow(2, 'Evening trip mode',
                          'For the evening return trip', Icons.wb_sunny_rounded),
                    ],
                  ),
                ),
                _section(
                  6,
                  'Seat Stepper',
                  'Tap + / −',
                  Center(
                    child: SeatStepper(
                      value: _seats,
                      onChanged: (v) => setState(() => _seats = v),
                    ),
                  ),
                ),
                _section(
                  7,
                  'Pagination Pill',
                  'Change page',
                  Column(
                    children: [
                      PaginationPill(
                        page: _page,
                        totalPages: 12,
                        onChanged: (p) => setState(() => _page = p),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Showing ${(_page - 1) * 20 + 1}–${_page * 20} of 240 items',
                        style: const TextStyle(color: SpringColors.subFontColor),
                      ),
                    ],
                  ),
                ),
                _section(
                  8,
                  'Swipe Delete Row',
                  'Slide left',
                  const SwipeDeleteRow(
                    title: 'Saturday extra trip',
                    subtitle: 'Dec 19 · 8:00 AM · Route 4',
                    trailing: '2h',
                  ),
                ),
                _section(9, 'Profile Card', 'Tap to expand',
                    const GuardianProfileCard()),
                _section(10, 'Password Strength', 'Start typing',
                    const PasswordStrengthField()),
                _section(11, 'Split Confirm', 'Confirm pickup',
                    const SplitConfirm()),
                _section(12, 'Live Download', 'Save your pass',
                    const LiveDownloadButton()),
                _section(13, 'Reaction Dock', 'Drag to tilt',
                    const ReactionDock()),
                _section(14, 'Liquid Rating', 'Slide across the stars',
                    const LiquidRating()),
                _section(15, 'Avatar Stack', 'Tap the stack',
                    const StudentAvatarStack()),
                _section(16, 'Booking Stepper', 'Keep tapping Next',
                    const BookingStepper()),
                _section(17, 'Skeleton → Card', 'Watch it load',
                    const SkeletonTripCard()),
                _section(18, 'Bento Summary', 'Tap the blue card',
                    const BentoTripSummary()),
                _section(19, 'Slide to Confirm', 'Drag',
                    const SlideToConfirm()),
                _section(20, 'Quick Search', 'Tap the button',
                    const QuickSearchExpand()),
                _section(21, 'Reorder Stops', 'Drag to reorder',
                    const ReorderStops()),
                _section(22, 'Swap Route Card', 'Tap swap',
                    const SwapRouteCard()),
                _section(
                  23,
                  'Sparkline Tile',
                  'Animated chart',
                  const Row(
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
                  ),
                ),
                _section(24, 'Balance + Family Split', 'Top up',
                    const PassBalanceSplit()),
                _section(25, 'Loader Pack', 'All looping',
                    const LoaderPack()),
                _section(26, 'Typing Dots', 'In chat',
                    const TypingDots()),
                _section(27, 'Pulse Rings', 'On arrival',
                    const PulseRings()),
                _section(28, 'Countdown Ring', 'ETA',
                    const CountdownRing()),
                _section(29, 'Expanding Action Bar', 'Tap +',
                    const ExpandingActionBar()),
                _section(30, 'Particles + Gift', 'Switch mode',
                    const ParticleGiftCard()),
                _section(31, 'Toggle Squash + Hold', 'Tap / hold',
                    const Column(children: [
                      ToggleSquash(),
                      SizedBox(height: 26),
                      HoldToConfirm(),
                    ])),
                _section(32, 'Magnetic + Pill Glide', 'Drag / tap',
                    const Column(children: [
                      MagneticButton(),
                      SizedBox(height: 24),
                      TapPillGlide(),
                    ])),
                _section(33, 'Button Progress + Copy', 'Tap it',
                    const Column(children: [
                      ButtonToProgress(),
                      SizedBox(height: 20),
                      CopyToCheck(),
                    ])),
                _section(34, 'Origin Menu + Accordion', 'Open it',
                    const Column(children: [
                      OriginMenu(),
                      SizedBox(height: 20),
                      AccordionReveal(),
                    ])),
                _section(35, 'Velocity Tilt + Scrubber', 'Slide it',
                    const Column(children: [
                      VelocityTiltSlider(),
                      SizedBox(height: 16),
                      DetentScrubber(),
                    ])),
                _section(36, 'Liquid Heart', 'Tap the heart',
                    const LiquidHeart()),
                _section(37, 'Shared Morph Card', 'Tap the card',
                    const SharedMorphCard()),
                _section(38, 'Overscroll + Cascade', 'Pull down',
                    const OverscrollCascade()),
                _section(39, 'Directional Tabs', 'Switch tabs',
                    const DirectionalTabs()),
                _section(40, 'Toast Stack', 'Swipe them',
                    const ToastStack()),
                _section(41, 'Parallax Header', 'Scroll inside',
                    const ParallaxHeader()),
                _section(42, 'Undo Countdown', 'Tap Undo',
                    const UndoCountdown()),
                _section(43, 'Face ID · Save · Call', 'Try them all',
                    const Column(children: [
                      FaceIdUnlock(),
                      SizedBox(height: 26),
                      MagneticSave(),
                      SizedBox(height: 26),
                      DynamicCall(),
                    ])),
                _section(44, 'Magnetic Dock + Pin', 'Drag to tilt',
                    const Column(children: [
                      MagneticDock(),
                      SizedBox(height: 20),
                      SpringLaunchPin(),
                    ])),
                _section(45, 'Snow Cap Button', 'Tap it',
                    const Padding(
                      padding: EdgeInsets.only(top: 16),
                      child: SnowCapButton(),
                    )),
                _section(46, 'Micro Board 56', 'All looping',
                    const MicroBoard56()),
                _section(47, 'Heavy Limit', 'Set a limit',
                    const HeavyLimitCard()),
                _section(48, 'App Text Field', 'For login & registration',
                    const Column(children: [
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
                _section(49, 'App Button', 'Loading / Success',
                    const ButtonDemo()),
                _section(50, 'Bottom Sheet', 'Open it',
                    Builder(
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
                _section(51, 'Profile Selector', 'Choose a profile',
                    const ChildSelector()),
                _section(52, 'Seat Map', 'Choose your seats',
                    const SeatMap()),
                _section(53, 'Schedule Picker', 'Day + time',
                    const SchedulePicker()),
                _section(54, 'Live Route Timeline', 'Live tracking',
                    const LiveRouteTimeline()),
                _section(55, 'PIN Pad', 'For app lock',
                    const PinPad()),
                _section(56, 'Price Breakdown', 'See the breakdown',
                    const FareBreakdown()),
                _section(57, 'Empty / Error State', 'Toggle it',
                    const EmptyErrorState()),
                _section(58, 'Offline Banner', 'Online/Offline',
                    const OfflineBanner()),
                _section(59, 'Chat Composer', 'Send a message',
                    const ChatComposer()),
                _section(60, 'Success Badge', 'Tap to replay',
                    const SuccessBadge()),
                _section(61, 'Aurora Mesh Card', 'Drifting colours',
                    const AuroraMeshCard()),
                _section(62, 'Holographic Tilt', 'Tilt it',
                    const HoloTiltCard()),
                _section(63, 'Gooey FAB Menu', 'Open it',
                    const GooeyFabMenu()),
                _section(64, 'Liquid Wave Ring', 'Drag the slider',
                    const LiquidWaveRing()),
                _section(65, 'Particle Field', 'Drag to tilt',
                    const ParticleField()),
                _section(66, 'Stacked Card Deck', 'Drag',
                    const StackedCardDeck()),
                _section(67, 'Text Scramble', 'Tap it',
                    const TextScramble()),
                _section(68, 'Spring Gauge', 'Drag the slider',
                    const SpringGauge()),
                _section(69, 'Radial Menu', 'Open it',
                    const RadialMenu()),
                _section(70, 'Gradient Beam', 'Beam in motion',
                    const GradientBeamCard()),
                _section(71, 'Flip Clock', 'ETA clock',
                    const FlipClock()),
                _section(72, 'Morph Blob Button', 'Tap it',
                    const MorphBlobButton()),
                _section(73, 'Add to Cart Fly', 'Add it',
                    const AddToCartFly()),
                _section(74, 'Bell Ring', 'Tap it',
                    const BellRing()),
                _section(75, 'Radio Bloom', 'Choose one',
                    const RadioBloom()),
                _section(76, 'Equalizer Volume', 'Drag the slider',
                    const EqualizerVolume()),
                _section(77, 'Star Cascade', 'Rate it',
                    const StarCascade()),
                _section(78, 'Battery Charge', 'Charging',
                    const BatteryCharge()),
                _section(79, 'Marquee Ticker', 'Scrolling',
                    const MarqueeTicker()),
                _section(80, 'Orbit Avatars', 'Orbiting',
                    const OrbitAvatars()),
                _section(81, 'Ripple Tap', 'Tap anywhere',
                    const RippleTapSurface()),
                _section(82, 'Starfield Warp', 'Stars in flight',
                    const StarfieldWarp()),
                _section(83, 'Spotlight Card', 'Drag to tilt',
                    const SpotlightCard()),
                _section(84, 'Fractal Spiral', 'Mathematical art',
                    const FractalSpiral()),
                _section(85, 'Breathing AI Orb', 'Tap it',
                    const BreathingOrb()),
                _section(86, 'Voice Waveform', 'Drag',
                    const VoiceWaveform()),
                _section(87, 'Circular Text', 'Rotating text',
                    const CircularTextBadge()),
                _section(88, 'Magnetic Dot Grid', 'Drag to tilt',
                    const MagneticDotGrid()),
                _section(89, 'Shine Sweep', 'Shine sweep',
                    const ShineSweepButton()),
                _section(90, 'Elastic Drawer', 'Drag',
                    const ElasticDrawer()),
                _section(91, 'Slot Odometer', 'Rolling digits',
                    const SlotOdometer()),
                _section(92, 'Confetti Cannon', 'Celebrate',
                    const ConfettiCannon()),
                _section(93, 'Double Tap Heart', 'Double-tap to like',
                    const DoubleTapHeart()),
                _section(94, 'Donut Chart', 'Tap to replay',
                    const DonutChart()),
                _section(95, 'Bar Chart Grow', 'Tap a bar',
                    const BarChartGrow()),
                _section(96, 'Heatmap Calendar', 'Cells pop in',
                    const HeatmapCalendar()),
                _section(97, 'Gradient Avatar Ring', 'Tap it',
                    const GradientAvatarRing()),
                _section(98, 'AI Thinking', 'Shine sweep',
                    const AiThinking()),
                _section(99, 'Pull Refresh Orb', 'Pull down',
                    const PullRefreshOrb()),
                _section(100, 'Neon Route', 'Glowing route',
                    const NeonRoute()),
                const SizedBox(height: 24),
                const Center(
                  child: Text(
                    'Spring UI · Premium Animated Widgets\nSmooth. Springy. Every Day.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: SpringColors.subFontColor, height: 1.5),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: MediaQuery.paddingOf(context).bottom + 14,
            child: LiquidGlassNavBar(
              items: _navItems,
              index: _navIndex,
              compact: _navCompact,
              onChanged: (i) => setState(() => _navIndex = i),
            ),
          ),
        ],
      ),
    );
  }

  Widget _toggleRow(int i, String title, String sub, IconData icon) {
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
                        color: SpringColors.subFontColor, fontSize: 12)),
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

  Widget _section(int number, String title, String hint, Widget child) {
    if (_query.isNotEmpty &&
        !title.toLowerCase().contains(_query) &&
        !hint.toLowerCase().contains(_query)) {
      return const SizedBox.shrink();
    }
    return _StaggerIn(
      index: number,
      child: Padding(
        padding: const EdgeInsets.only(top: 34),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  number.toString().padLeft(2, '0'),
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: SpringColors.primaryColor.withValues(alpha: 0.55),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(title,
                      style: const TextStyle(
                          fontSize: 19, fontWeight: FontWeight.w900)),
                ),
                Text(hint,
                    style: const TextStyle(
                        color: SpringColors.subFontColor, fontSize: 12)),
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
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
    Future.delayed(Duration(milliseconds: 55 * (widget.index > 12 ? 12 : widget.index)), () {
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
            child: _glow(320, SpringColors.primaryColor.withValues(alpha: 0.20)),
          ),
          Positioned(
            top: 420,
            left: -140,
            child: _glow(320, SpringColors.shadeColorTwo.withValues(alpha: 0.22)),
          ),
          Positioned(
            bottom: -60,
            right: -60,
            child: _glow(300, SpringColors.accentYellow.withValues(alpha: 0.28)),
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
