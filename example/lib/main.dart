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
        colorScheme: ColorScheme.fromSeed(seedColor: AppColor.primaryColor),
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
          // Halvo mesh background — blue/pilo glow, glass blur samjaay etle.
          const Positioned.fill(child: _MeshBackground()),
          NotificationListener<UserScrollNotification>(
            onNotification: (n) {
              // Niche scroll = bar nano, upar scroll = bar moto.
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
                        color: AppColor.shadeColorTwo)),
                const Text('100 premium animated widgets',
                    style: TextStyle(
                        color: AppColor.subFontColor,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                const Text(
                  'Liquid Glass, have tamari light theme ma — badhu tap / drag / slide kari ne juo.',
                  style: TextStyle(color: AppColor.subFontColor, height: 1.4),
                ),
                const SizedBox(height: 20),
                const LiveIsland(),
                _section(1, 'Liquid Tabs', 'Lens drag karo',
                    LiquidTabs(
                      labels: const ['Guardian', 'Student', 'Driver'],
                      index: _tabIndex,
                      onChanged: (i) => setState(() => _tabIndex = i),
                    )),
                _section(2, 'OTP Fusion', '4 ank lakho', const OtpFusion()),
                _section(3, 'Liquid Glass Calendar', 'Tap / slide karo',
                    const LiquidGlassCalendar()),
                _section(
                  4,
                  'Liquid Glass Bottom Nav',
                  'Aangli slide karo',
                  const Text(
                    'Navigation bar screen na niche floating che ↓\nBar par aangli slide karo — glass lens aangli sathe farse, niche scroll karo etle bar nano thai jase.',
                    style: TextStyle(color: AppColor.subFontColor, height: 1.45),
                  ),
                ),
                _section(
                  5,
                  'Elastic Toggles',
                  'Switch dabavo',
                  Column(
                    children: [
                      _toggleRow(0, 'Live tracking',
                          'Van nu location real-time juo', Icons.location_on_rounded),
                      _toggleRow(1, 'Pickup alerts',
                          'Van aave tyare notification', Icons.notifications_rounded),
                      _toggleRow(2, 'Evening trip mode',
                          'Sanj ni return trip mate', Icons.wb_sunny_rounded),
                    ],
                  ),
                ),
                _section(
                  6,
                  'Seat Stepper',
                  '+ / − dabavo',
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
                  'Page badlo',
                  Column(
                    children: [
                      PaginationPill(
                        page: _page,
                        totalPages: 12,
                        onChanged: (p) => setState(() => _page = p),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Showing ${(_page - 1) * 20 + 1}–${_page * 20} of 240 trips',
                        style: const TextStyle(color: AppColor.subFontColor),
                      ),
                    ],
                  ),
                ),
                _section(
                  8,
                  'Swipe Delete Row',
                  'Left slide karo',
                  const SwipeDeleteRow(
                    title: 'Saturday extra trip',
                    subtitle: 'Dec 19 · 8:00 AM · Route 4',
                    trailing: '2h',
                  ),
                ),
                _section(9, 'Guardian Profile Card', 'Card kholo',
                    const GuardianProfileCard()),
                _section(10, 'Password Strength', 'Type kari juo',
                    const PasswordStrengthField()),
                _section(11, 'Split Confirm', 'Pickup confirm karo',
                    const SplitConfirm()),
                _section(12, 'Live Download', 'Trip pass save karo',
                    const LiveDownloadButton()),
                _section(13, 'Reaction Dock', 'Aangli fervo',
                    const ReactionDock()),
                _section(14, 'Liquid Rating', 'Star par slide karo',
                    const LiquidRating()),
                _section(15, 'Student Avatar Stack', 'Stack tap karo',
                    const StudentAvatarStack()),
                _section(16, 'Booking Stepper', 'Next dabavta jao',
                    const BookingStepper()),
                _section(17, 'Skeleton → Trip Card', 'Loading juo',
                    const SkeletonTripCard()),
                _section(18, 'Bento Trip Summary', 'Blue card tap karo',
                    const BentoTripSummary()),
                _section(19, 'Slide to Confirm', 'Khencho',
                    const SlideToConfirm()),
                _section(20, 'Quick Search', 'Button dabavo',
                    const QuickSearchExpand()),
                _section(21, 'Reorder Stops', 'Khenchi ne kram badlo',
                    const ReorderStops()),
                _section(22, 'Swap Route Card', 'Swap dabavo',
                    const SwapRouteCard()),
                _section(
                  23,
                  'Sparkline Tile',
                  'Graph juo',
                  const Row(
                    children: [
                      Expanded(
                        child: SparklineTile(
                          title: 'Aa athvadiye trips',
                          value: '18',
                          change: '+12%',
                          points: [8, 11, 9, 13, 12, 16, 18],
                        ),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: SparklineTile(
                          title: 'Samay par pickup',
                          value: '96%',
                          change: '+3%',
                          points: [88, 90, 89, 93, 92, 95, 96],
                        ),
                      ),
                    ],
                  ),
                ),
                _section(24, 'Pass Balance + Family Split', 'Push karo',
                    const PassBalanceSplit()),
                _section(25, 'Loader Pack', 'Badha fare che',
                    const LoaderPack()),
                _section(26, 'Typing Dots', 'Chat ma',
                    const TypingDots()),
                _section(27, 'Pulse Rings', 'Van aave tyare',
                    const PulseRings()),
                _section(28, 'Countdown Ring', 'ETA',
                    const CountdownRing()),
                _section(29, 'Expanding Action Bar', '+ dabavo',
                    const ExpandingActionBar()),
                _section(30, 'Particle Mode + Gift', 'Mode badlo',
                    const ParticleGiftCard()),
                _section(31, 'Toggle Squash + Hold', 'Dabavo / hold karo',
                    const Column(children: [
                      ToggleSquash(),
                      SizedBox(height: 26),
                      HoldToConfirm(),
                    ])),
                _section(32, 'Magnetic + Pill Glide', 'Khencho / tap karo',
                    const Column(children: [
                      MagneticButton(),
                      SizedBox(height: 24),
                      TapPillGlide(),
                    ])),
                _section(33, 'Button Progress + Copy', 'Dabavo',
                    const Column(children: [
                      ButtonToProgress(),
                      SizedBox(height: 20),
                      CopyToCheck(),
                    ])),
                _section(34, 'Origin Menu + Accordion', 'Kholo',
                    const Column(children: [
                      OriginMenu(),
                      SizedBox(height: 20),
                      AccordionReveal(),
                    ])),
                _section(35, 'Velocity Tilt + Scrubber', 'Slide karo',
                    const Column(children: [
                      VelocityTiltSlider(),
                      SizedBox(height: 16),
                      DetentScrubber(),
                    ])),
                _section(36, 'Liquid Heart', 'Dil dabavo',
                    const LiquidHeart()),
                _section(37, 'Shared Morph Card', 'Card dabavo',
                    const SharedMorphCard()),
                _section(38, 'Overscroll + Cascade', 'Niche khencho',
                    const OverscrollCascade()),
                _section(39, 'Directional Tabs', 'Tab badlo',
                    const DirectionalTabs()),
                _section(40, 'Toast Stack', 'Swipe karo',
                    const ToastStack()),
                _section(41, 'Parallax Header', 'Andar scroll karo',
                    const ParallaxHeader()),
                _section(42, 'Undo Countdown', 'Undo dabavo',
                    const UndoCountdown()),
                _section(43, 'Face ID · Save · Call', 'Badhu dabavo',
                    const Column(children: [
                      FaceIdUnlock(),
                      SizedBox(height: 26),
                      MagneticSave(),
                      SizedBox(height: 26),
                      DynamicCall(),
                    ])),
                _section(44, 'Magnetic Dock + Pin', 'Aangli fervo',
                    const Column(children: [
                      MagneticDock(),
                      SizedBox(height: 20),
                      SpringLaunchPin(),
                    ])),
                _section(45, 'Snow Cap Button', 'Dabavo',
                    const Padding(
                      padding: EdgeInsets.only(top: 16),
                      child: SnowCapButton(),
                    )),
                _section(46, 'Micro Board 56', 'Badha fare che',
                    const MicroBoard56()),
                _section(47, 'Heavy Limit', 'Limit set karo',
                    const HeavyLimitCard()),
                _section(48, 'App Text Field', 'Login/Register mate',
                    const Column(children: [
                      AppTextField(
                          label: 'EMAIL / USER ID',
                          hint: 'parth@taximom.com',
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
                          errorText: '10 ank no number nakho'),
                    ])),
                _section(49, 'App Button', 'Loading / Success',
                    const ButtonDemo()),
                _section(50, 'Bottom Sheet', 'Kholo',
                    Builder(
                      builder: (context) => AppButton(
                        label: 'Sheet kholo',
                        icon: Icons.keyboard_arrow_up_rounded,
                        onTap: () => showAppSheet(
                          context,
                          title: 'Trip pasand karo',
                          builder: (context) => const SchedulePicker(),
                        ),
                      ),
                    )),
                _section(51, 'Child Selector', 'Balak pasand karo',
                    const ChildSelector()),
                _section(52, 'Seat Map', 'Seat pasand karo',
                    const SeatMap()),
                _section(53, 'Schedule Picker', 'Divas + samay',
                    const SchedulePicker()),
                _section(54, 'Live Route Timeline', 'Live trip',
                    const LiveRouteTimeline()),
                _section(55, 'PIN Pad', 'App Lock mate',
                    const PinPad()),
                _section(56, 'Fare Breakdown', 'Bhaadu juo',
                    const FareBreakdown()),
                _section(57, 'Empty / Error State', 'Badlo',
                    const EmptyErrorState()),
                _section(58, 'Offline Banner', 'Online/Offline',
                    const OfflineBanner()),
                _section(59, 'Chat Composer', 'Message moklo',
                    const ChatComposer()),
                _section(60, 'Success Badge', 'Dabavo fari',
                    const SuccessBadge()),
                _section(61, 'Aurora Mesh Card', 'Rang tare che',
                    const AuroraMeshCard()),
                _section(62, 'Holographic Tilt', 'Namavo',
                    const HoloTiltCard()),
                _section(63, 'Gooey FAB Menu', 'Kholo',
                    const GooeyFabMenu()),
                _section(64, 'Liquid Wave Ring', 'Slider fervo',
                    const LiquidWaveRing()),
                _section(65, 'Particle Field', 'Aangli fervo',
                    const ParticleField()),
                _section(66, 'Stacked Card Deck', 'Khencho',
                    const StackedCardDeck()),
                _section(67, 'Text Scramble', 'Dabavo',
                    const TextScramble()),
                _section(68, 'Spring Gauge', 'Slider fervo',
                    const SpringGauge()),
                _section(69, 'Radial Menu', 'Kholo',
                    const RadialMenu()),
                _section(70, 'Gradient Beam', 'Beam fare che',
                    const GradientBeamCard()),
                _section(71, 'Flip Clock', 'ETA ghadi',
                    const FlipClock()),
                _section(72, 'Morph Blob Button', 'Dabavo',
                    const MorphBlobButton()),
                _section(73, 'Add to Cart Fly', 'Add karo',
                    const AddToCartFly()),
                _section(74, 'Bell Ring', 'Dabavo',
                    const BellRing()),
                _section(75, 'Radio Bloom', 'Pasand karo',
                    const RadioBloom()),
                _section(76, 'Equalizer Volume', 'Slider fervo',
                    const EqualizerVolume()),
                _section(77, 'Star Cascade', 'Tara aapo',
                    const StarCascade()),
                _section(78, 'Battery Charge', 'Charge thay che',
                    const BatteryCharge()),
                _section(79, 'Marquee Ticker', 'Sarke che',
                    const MarqueeTicker()),
                _section(80, 'Orbit Avatars', 'Fare che',
                    const OrbitAvatars()),
                _section(81, 'Ripple Tap', 'Game tya dabavo',
                    const RippleTapSurface()),
                _section(82, 'Starfield Warp', 'Tara ude che',
                    const StarfieldWarp()),
                _section(83, 'Spotlight Card', 'Aangli fervo',
                    const SpotlightCard()),
                _section(84, 'Fractal Spiral', 'Ganit ni design',
                    const FractalSpiral()),
                _section(85, 'Breathing AI Orb', 'Dabavo',
                    const BreathingOrb()),
                _section(86, 'Voice Waveform', 'Khencho',
                    const VoiceWaveform()),
                _section(87, 'Circular Text', 'Gol lakhan',
                    const CircularTextBadge()),
                _section(88, 'Magnetic Dot Grid', 'Aangli fervo',
                    const MagneticDotGrid()),
                _section(89, 'Shine Sweep', 'Chamak fare',
                    const ShineSweepButton()),
                _section(90, 'Elastic Drawer', 'Khencho',
                    const ElasticDrawer()),
                _section(91, 'Slot Odometer', 'Ank fare',
                    const SlotOdometer()),
                _section(92, 'Confetti Cannon', 'Celebrate',
                    const ConfettiCannon()),
                _section(93, 'Double Tap Heart', 'Be vaar dabavo',
                    const DoubleTapHeart()),
                _section(94, 'Donut Chart', 'Dabavo fari',
                    const DonutChart()),
                _section(95, 'Bar Chart Grow', 'Stambh dabavo',
                    const BarChartGrow()),
                _section(96, 'Heatmap Calendar', 'Khana pop',
                    const HeatmapCalendar()),
                _section(97, 'Gradient Avatar Ring', 'Dabavo',
                    const GradientAvatarRing()),
                _section(98, 'AI Thinking', 'Chamak fare',
                    const AiThinking()),
                _section(99, 'Pull Refresh Orb', 'Niche khencho',
                    const PullRefreshOrb()),
                _section(100, 'Neon Route', 'Chamakto rasto',
                    const NeonRoute()),
                const SizedBox(height: 24),
                const Center(
                  child: Text(
                    'Spring UI · Premium Animated Widgets\nSmooth. Springy. Every Day.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColor.subFontColor, height: 1.5),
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
                        color: AppColor.subFontColor, fontSize: 12)),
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
                    color: AppColor.primaryColor.withValues(alpha: 0.55),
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
                        color: AppColor.subFontColor, fontSize: 12)),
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

/// Page khulta section 55ms na antar ma ek pachhi ek upar aave.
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
    Future.delayed(Duration(milliseconds: 55 * widget.index), () {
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

/// Pachhal halvo blue map/glow — glass no blur safed par pan dekhaay etle.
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
            child: _glow(320, AppColor.primaryColor.withValues(alpha: 0.20)),
          ),
          Positioned(
            top: 420,
            left: -140,
            child: _glow(320, AppColor.shadeColorTwo.withValues(alpha: 0.22)),
          ),
          Positioned(
            bottom: -60,
            right: -60,
            child: _glow(300, AppColor.accentYellow.withValues(alpha: 0.28)),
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
