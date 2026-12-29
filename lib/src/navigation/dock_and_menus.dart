part of 'navigation.dart';

// ===========================================================================
// ===========================================================================
/// A macOS-style dock with magnification and tooltips.
class MagneticDock extends StatefulWidget {
  const MagneticDock({super.key});

  @override
  State<MagneticDock> createState() => _MagneticDockState();
}

class _MagneticDockState extends State<MagneticDock> {
  double? _hoverX;
  int _selected = 0;
  static const _icons = [
    Icons.apps_rounded,
    Icons.music_note_rounded,
    Icons.photo_rounded,
    Icons.mail_rounded,
    Icons.map_rounded,
  ];
  static const _names = ['Apps', 'Music', 'Photos', 'Mail', 'Maps'];

  void _pointAt(double dx, double slot) {
    final next = (dx / slot).floor().clamp(0, _icons.length - 1);
    if (next != _selected) SpringHaptics.selection();
    setState(() {
      _hoverX = dx;
      _selected = next;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Always meaningful (selected name + hint at rest, a palette
        // pill while dragging) — never an empty reserved strip.
        SizedBox(
          height: 34,
          child: Center(
            child: AnimatedSwitcher(
              duration: _navDuration(context, const Duration(milliseconds: 260)),
              switchInCurve: Curves.easeOutBack,
              transitionBuilder: (child, animation) => ScaleTransition(
                scale: Tween<double>(begin: 0.8, end: 1).animate(animation),
                child: FadeTransition(opacity: animation, child: child),
              ),
              child: _hoverX != null
                  ? Container(
                      key: ValueKey<String>('pill-${_names[_selected]}'),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        gradient: context.springFlood,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.45),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: context.springDeep.withValues(alpha: 0.35),
                            blurRadius: 12,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Text(_names[_selected],
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w800)),
                    )
                  : Text(
                      '${_names[_selected]} · drag across the dock',
                      key: ValueKey<String>('hint-${_names[_selected]}'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.springSubInk,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        SpringLiquidGlass(
          radius: 30,
          frost: 0.4,
          // Dent follows the finger across the dock while tiles
          // magnify; translucent listener, drag still wins arena.
          interactive: true,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: LayoutBuilder(
            builder: (context, c) {
              final slot = c.maxWidth / _icons.length;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) => _pointAt(d.localPosition.dx, slot),
                onTapUp: (_) => setState(() => _hoverX = null),
                onTapCancel: () => setState(() => _hoverX = null),
                onHorizontalDragUpdate: (d) =>
                    _pointAt(d.localPosition.dx, slot),
                onHorizontalDragEnd: (_) => setState(() => _hoverX = null),
                onHorizontalDragCancel: () =>
                    setState(() => _hoverX = null),
                child: SizedBox(
                  height: 72,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var i = 0; i < _icons.length; i++)
                        Expanded(
                          child: _NavItemAccess(
                            label: _names[i],
                            selected: i == _selected,
                            onActivate: () {
                              SpringHaptics.selection();
                              setState(() => _selected = i);
                            },
                            onNext: () => setState(
                              () => _selected =
                                  (i + 1).clamp(0, _icons.length - 1),
                            ),
                            onPrevious: () => setState(
                              () => _selected =
                                  (i - 1).clamp(0, _icons.length - 1),
                            ),
                            canNext: i < _icons.length - 1,
                            canPrevious: i > 0,
                            child: _tile(context, i, slot),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _tile(BuildContext context, int i, double slot) {
    final centre = slot * i + slot / 2;
    final dist = _hoverX == null ? 999.0 : (_hoverX! - centre).abs();
    // Gaussian falloff: the nearest tile magnifies most and its
    // neighbours swell smoothly, macOS-dock style.
    final lift = _hoverX == null
        ? 0.0
        : math.exp(-math.pow(dist / slot, 2) * 1.6).toDouble();
    final selected = i == _selected;
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Transform.translate(
          offset: Offset(0, -14 * lift),
          child: AnimatedScale(
            scale: 1 + 0.52 * lift,
            alignment: Alignment.bottomCenter,
            duration: _navDuration(context, const Duration(milliseconds: 180)),
            curve: Curves.easeOutBack,
            child: AnimatedContainer(
              duration: _navDuration(context, const Duration(milliseconds: 300)),
              curve: Curves.easeOutCubic,
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                // Selected tile keeps the palette flood at rest too;
                // gradient in both states, so it lerps cleanly.
                gradient: selected
                    ? context.springFlood
                    : _flatGradient(context.springSurface),
                border: Border.all(
                  color: selected
                      ? Colors.white.withValues(alpha: 0.5)
                      : context.springPrimary.withValues(alpha: 0.16),
                ),
                boxShadow: [
                  BoxShadow(
                    color: context.springDeep
                        .withValues(alpha: selected ? 0.38 : 0.10),
                    blurRadius: selected ? 16 : 8,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Icon(_icons[i],
                  color: selected ? Colors.white : context.springSubInk),
            ),
          ),
        ),
        const SizedBox(height: 7),
        AnimatedContainer(
          duration: _navDuration(context, const Duration(milliseconds: 320)),
          curve: Curves.easeOutBack,
          width: selected ? 18 : 5,
          height: 5,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: selected
                ? context.springFlood
                : _flatGradient(
                    context.springMutedIcon.withValues(alpha: 0.35)),
          ),
        ),
      ],
    );
  }
}

/// A folder that spring-launches, with pin-shortcut support.
class SpringLaunchPin extends StatefulWidget {
  const SpringLaunchPin({super.key});

  @override
  State<SpringLaunchPin> createState() => _SpringLaunchPinState();
}

class _SpringLaunchPinState extends State<SpringLaunchPin> {
  bool _launched = false;
  bool _pinned = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // The launched card collapses to zero height when closed —
        // no invisible card reserving space above the dock row.
        ExcludeSemantics(
          excluding: !_launched,
          child: ClipRect(
            child: AnimatedAlign(
              alignment: Alignment.bottomCenter,
              heightFactor: _launched ? 1 : 0,
            duration: _navDuration(context, const Duration(milliseconds: 520)),
            curve: Curves.easeOutCubic,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: AnimatedScale(
                scale: _launched ? 1 : 0.82,
                alignment: Alignment.bottomCenter,
                duration: _navDuration(context, const Duration(milliseconds: 560)),
                curve: Curves.easeOutBack,
                child: AnimatedOpacity(
                  opacity: _launched ? 1 : 0.35,
                  duration: _navDuration(context, const Duration(milliseconds: 300)),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: context.springOpaqueCard,
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(
                          color: context.springPrimary.withValues(alpha: 0.18)),
                      boxShadow: [
                        BoxShadow(
                          color: context.springDeep.withValues(
                              alpha: context.springIsDark ? 0.45 : 0.18),
                          blurRadius: 28,
                          offset: const Offset(0, 14),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: context.springAccent.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Icon(Icons.folder_rounded,
                              color: context.springAccent, size: 30),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('Files',
                                  style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w900,
                                      color: context.springInk)),
                              Text('Pass, receipts and photos',
                                  style: TextStyle(
                                      color: context.springSubInk,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                          Icon(Icons.chevron_right_rounded,
                              color: context.springMutedIcon),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _NavItemAccess(
              label: _launched ? 'Close Files folder' : 'Launch Files',
              selected: _launched,
              onActivate: () {
                SpringHaptics.selection();
                setState(() => _launched = !_launched);
              },
              child: PressScale(
                onTap: () => setState(() => _launched = !_launched),
              child: AnimatedScale(
                scale: _launched ? 0.92 : 1,
                duration: _navDuration(context, const Duration(milliseconds: 420)),
                curve: Curves.easeOutBack,
                child: Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(19),
                    gradient: context.springFlood,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.45),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: context.springDeep.withValues(alpha: 0.40),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                    child: const Icon(Icons.folder_rounded,
                        color: Colors.white, size: 30),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 22),
            _NavItemAccess(
              label: _pinned ? 'Unpin shortcut' : 'Pin shortcut',
              selected: _pinned,
              onActivate: () {
                SpringHaptics.medium();
                setState(() => _pinned = !_pinned);
              },
              child: PressScale(
                haptic: false,
                onTap: () {
                  SpringHaptics.medium();
                  setState(() => _pinned = !_pinned);
                },
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedContainer(
                    duration: _navDuration(context, const Duration(milliseconds: 420)),
                    curve: Curves.easeOutBack,
                    width: 62,
                    height: 62,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(19),
                      // Gradient in both states: palette accent when
                      // pinned, flat surface otherwise.
                      gradient: _pinned
                          ? LinearGradient(
                              colors: [
                                context.springAccent,
                                Color.lerp(context.springAccent,
                                    const Color(0xFFB97E06), 0.45)!,
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            )
                          : _flatGradient(context.springSurface),
                      border: Border.all(
                        color: context.springPrimary.withValues(alpha: 0.16),
                      ),
                      boxShadow: _pinned
                          ? [
                              BoxShadow(
                                color: context.springAccent
                                    .withValues(alpha: 0.45),
                                blurRadius: 18,
                                offset: const Offset(0, 9),
                              ),
                            ]
                          : null,
                    ),
                    child: Icon(Icons.description_rounded,
                        // Dark ink on the yellow accent in both themes.
                        color: _pinned
                            ? const Color(0xFF3A2A00)
                            : context.springSubInk,
                        size: 30),
                  ),
                  Positioned(
                    top: -8,
                    right: -8,
                    child: AnimatedScale(
                      scale: _pinned ? 1 : 0.82,
                      duration: _navDuration(context, const Duration(milliseconds: 380)),
                      curve: Curves.easeOutBack,
                      child: AnimatedContainer(
                        duration: _navDuration(context, const Duration(milliseconds: 380)),
                        curve: Curves.easeOutCubic,
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: _pinned
                              ? _flatGradient(SpringColors.success)
                              : context.springFlood,
                          border: Border.all(
                              color: context.springOpaqueCard, width: 2),
                        ),
                        child: AnimatedSwitcher(
                          duration: _navDuration(context, const Duration(milliseconds: 300)),
                          switchInCurve: Curves.easeOutBack,
                          transitionBuilder: (child, animation) =>
                              ScaleTransition(
                            scale: Tween<double>(begin: 0.5, end: 1)
                                .animate(animation),
                            child: child,
                          ),
                            child: Icon(
                                _pinned
                                    ? Icons.check_rounded
                                    : Icons.add_rounded,
                                key: ValueKey<bool>(_pinned),
                                color: Colors.white,
                                size: 16),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        AnimatedSwitcher(
          duration: _navDuration(context, const Duration(milliseconds: 260)),
          transitionBuilder: (child, animation) =>
              FadeTransition(opacity: animation, child: child),
          child: Text(
            _pinned
                ? 'Shortcut pinned to the dock'
                : 'Tap the folder to launch, tap a file to pin it',
            key: ValueKey<bool>(_pinned),
            textAlign: TextAlign.center,
            style: TextStyle(
                color: context.springSubInk,
                fontSize: 12,
                fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

/// A FAB that springs its actions out in an arc.
class GooeyFabMenu extends StatefulWidget {
  const GooeyFabMenu({super.key});

  @override
  State<GooeyFabMenu> createState() => _GooeyFabMenuState();
}

class _GooeyFabMenuState extends State<GooeyFabMenu> {
  bool _open = false;
  int? _selected;
  static const _actions = [
    (Icons.call_rounded, 'Call'),
    (Icons.message_rounded, 'Message'),
    (Icons.location_on_rounded, 'Place'),
    (Icons.share_rounded, 'Share'),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 320.0;
        // Narrow widths compress the arc spacing instead of
        // pushing the end actions off the sides.
        final spacing = math.min(
          68.0,
          math.max(0.0, (width - 64) / 3),
        );
        // Height grows only while open — closed, the menu is just
        // the FAB, with no tall empty stage reserved above it.
        return AnimatedContainer(
          duration: _navDuration(context, const Duration(milliseconds: 560)),
          curve: Curves.easeOutCubic,
          height: _open ? 196 : 92,
          width: width,
          child: Stack(
            alignment: Alignment.bottomCenter,
            clipBehavior: Clip.none,
            children: [
              for (var i = 0; i < _actions.length; i++)
                AnimatedPositioned(
                  duration: _navDuration(context, Duration(milliseconds: 540 + i * 70)),
                  curve: Curves.easeOutBack,
                  bottom: _open ? 100 : 16,
                  left: _open
                      ? width / 2 - (spacing * 3 + 64) / 2 + i * spacing
                      : width / 2 - 32,
                  child: AnimatedScale(
                    // Stretches tall as it leaves the FAB (gooey),
                    // settling round; never shrinks out of existence.
                    scale: _open ? 1 : 0.55,
                    duration: _navDuration(context, Duration(milliseconds: 500 + i * 70)),
                    curve: Curves.easeOutBack,
                    child: _NavItemAccess(
                      label: _actions[i].$2,
                      selected: _selected == i,
                      hidden: !_open,
                      onActivate: () {
                        SpringHaptics.selection();
                        setState(() => _selected = i);
                      },
                      onNext: () {},
                      onPrevious: () {},
                      canNext: i < _actions.length - 1,
                      canPrevious: i > 0,
                      child: PressScale(
                        onTap: _open
                            ? () => setState(() => _selected = i)
                            : null,
                      child: SizedBox(
                        width: 64,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AnimatedContainer(
                              duration: _navDuration(context, const Duration(milliseconds: 320)),
                              curve: Curves.easeOutBack,
                              width: 54,
                              height: 54,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: _selected == i
                                    ? context.springFlood
                                    : _flatGradient(context.springOpaqueCard),
                                border: Border.all(
                                  color: context.springPrimary
                                      .withValues(alpha: 0.22),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: context.springDeep.withValues(
                                        alpha: _selected == i ? 0.38 : 0.16),
                                    blurRadius: 18,
                                    offset: const Offset(0, 9),
                                  ),
                                ],
                              ),
                              child: Icon(_actions[i].$1,
                                  color: _selected == i
                                      ? Colors.white
                                      : context.springPrimary),
                            ),
                            const SizedBox(height: 5),
                              Text(_actions[i].$2,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: _selected == i
                                          ? context.springPrimary
                                          : context.springSubInk)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              Positioned(
                bottom: 8,
                child: _NavItemAccess(
                  label: _open ? 'Close actions' : 'Open actions',
                  selected: _open,
                  onActivate: () {
                    SpringHaptics.selection();
                    setState(() => _open = !_open);
                  },
                  child: PressScale(
                    onTap: () => setState(() => _open = !_open),
                  child: AnimatedContainer(
                    duration: _navDuration(context, const Duration(milliseconds: 460)),
                    curve: Curves.easeOutBack,
                    width: _open ? 58 : 68,
                    height: _open ? 58 : 68,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: context.springFlood,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.45),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: context.springDeep.withValues(alpha: 0.45),
                          blurRadius: 26,
                          offset: const Offset(0, 13),
                        ),
                      ],
                    ),
                    child: AnimatedRotation(
                      turns: _open ? 0.375 : 0,
                      duration: _navDuration(context, const Duration(milliseconds: 460)),
                      curve: Curves.easeOutBack,
                        child: const Icon(Icons.add_rounded,
                            color: Colors.white, size: 32),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// A radial menu that blooms actions in a full circle.
class RadialMenu extends StatefulWidget {
  const RadialMenu({super.key});

  @override
  State<RadialMenu> createState() => _RadialMenuState();
}

class _RadialMenuState extends State<RadialMenu> {
  bool _open = false;
  int? _selected;
  static const _actions = [
    (Icons.call_rounded, 'Call'),
    (Icons.message_rounded, 'Message'),
    (Icons.map_rounded, 'Map'),
    (Icons.share_rounded, 'Share'),
    (Icons.star_rounded, 'Star'),
    (Icons.settings_rounded, 'Settings'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Center(
          // The stage grows from the centre button to the full ring
          // only while open — no 260px empty square while closed.
          child: LayoutBuilder(
            builder: (context, constraints) {
              final stageScale = constraints.maxWidth.isFinite
                  ? (constraints.maxWidth / 264).clamp(0.0, 1.0)
                  : 1.0;
              return AnimatedContainer(
                duration: _navDuration(
                    context, const Duration(milliseconds: 560)),
                curve: Curves.easeOutCubic,
                width: (_open ? 264 : 104) * stageScale,
                height: (_open ? 264 : 104) * stageScale,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                // Faint orbit ring the actions bloom onto.
                AnimatedScale(
                  scale: _open ? 1 : 0.42,
                  duration: _navDuration(context, const Duration(milliseconds: 560)),
                  curve: Curves.easeOutCubic,
                  child: AnimatedOpacity(
                    opacity: _open ? 1 : 0.3,
                    duration: _navDuration(context, const Duration(milliseconds: 400)),
                      child: Container(
                        width: 196 * stageScale,
                        height: 196 * stageScale,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: context.springPrimary.withValues(alpha: 0.22),
                          width: 1.4,
                        ),
                      ),
                    ),
                  ),
                ),
                for (var i = 0; i < _actions.length; i++)
                  AnimatedContainer(
                    duration: _navDuration(context, Duration(milliseconds: 580 + i * 55)),
                    curve: Curves.easeOutBack,
                      transform: Matrix4.translationValues(
                        _open
                            ? math.cos(i / 6 * math.pi * 2 - math.pi / 2) *
                                94 *
                                stageScale
                            : 0,
                        _open
                            ? math.sin(i / 6 * math.pi * 2 - math.pi / 2) *
                                94 *
                                stageScale
                            : 0,
                        0,
                      ),
                    child: AnimatedRotation(
                      turns: _open ? 0 : -0.18,
                      duration: _navDuration(context, Duration(milliseconds: 540 + i * 55)),
                      curve: Curves.easeOutBack,
                      child: AnimatedScale(
                        scale: _open ? 1 : 0.55,
                        duration: _navDuration(context, Duration(milliseconds: 540 + i * 55)),
                        curve: Curves.easeOutBack,
                          child: _NavItemAccess(
                            label: _actions[i].$2,
                            selected: _selected == i,
                            hidden: !_open,
                            onActivate: () {
                              SpringHaptics.selection();
                              setState(() => _selected = i);
                            },
                            onNext: () {},
                            onPrevious: () {},
                            canNext: i < _actions.length - 1,
                            canPrevious: i > 0,
                            child: PressScale(
                              onTap: _open
                                  ? () => setState(() => _selected = i)
                                  : null,
                          child: AnimatedContainer(
                            duration: _navDuration(context, const Duration(milliseconds: 320)),
                            curve: Curves.easeOutBack,
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: _selected == i
                                  ? context.springFlood
                                  : _flatGradient(context.springOpaqueCard),
                              border: Border.all(
                                color: context.springPrimary
                                    .withValues(alpha: 0.22),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: context.springDeep.withValues(
                                      alpha: _selected == i ? 0.38 : 0.16),
                                  blurRadius: 18,
                                  offset: const Offset(0, 9),
                                ),
                              ],
                            ),
                              child: Icon(_actions[i].$1,
                                  color: _selected == i
                                      ? Colors.white
                                      : context.springPrimary),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  _NavItemAccess(
                    label: _open ? 'Close actions' : 'Open actions',
                    selected: _open,
                    onActivate: () {
                      SpringHaptics.selection();
                      setState(() => _open = !_open);
                    },
                    child: PressScale(
                      onTap: () => setState(() => _open = !_open),
                  child: AnimatedScale(
                    scale: _open ? 0.9 : 1,
                    duration: _navDuration(context, const Duration(milliseconds: 460)),
                    curve: Curves.easeOutBack,
                    child: Container(
                      width: 74,
                      height: 74,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: context.springFlood,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.45),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: context.springDeep.withValues(alpha: 0.45),
                            blurRadius: 28,
                            offset: const Offset(0, 14),
                          ),
                        ],
                      ),
                      child: AnimatedRotation(
                        turns: _open ? 0.375 : 0,
                        duration: _navDuration(context, const Duration(milliseconds: 500)),
                        curve: Curves.easeOutBack,
                          child: const Icon(Icons.add_rounded,
                              color: Colors.white, size: 36),
                        ),
                      ),
                    ),
                  ),
                  ),
                ],
              ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        AnimatedSwitcher(
          duration: _navDuration(context, const Duration(milliseconds: 260)),
          transitionBuilder: (child, animation) =>
              FadeTransition(opacity: animation, child: child),
          child: Text(
            _selected != null
                ? '${_actions[_selected!].$2} selected'
                : _open
                    ? 'Tap an action on the ring'
                    : 'Tap + to bloom the ring',
            key: ValueKey<String>(
                '${_selected ?? -1}-${_open ? 'open' : 'closed'}'),
            style: TextStyle(
                color: context.springSubInk,
                fontSize: 12.5,
                fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

/// A drag-open drawer with elastic snap.
class ElasticDrawer extends StatefulWidget {
  const ElasticDrawer({super.key});

  @override
  State<ElasticDrawer> createState() => _ElasticDrawerState();
}

class _ElasticDrawerState extends State<ElasticDrawer> {
  double _pull = 0;
  bool _open = false;
  String _selected = 'Home';

  @override
  Widget build(BuildContext context) {
    final width = _open ? 248.0 : 74 + _pull;
    // 0 closed .. 1 open, following the finger while dragging.
    final progress = _open ? 1.0 : (_pull / 174).clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: Container(
        height: 225,
        decoration: BoxDecoration(
          color: context.springSurface,
          border: Border.all(
            color: context.springPrimary.withValues(alpha: 0.16),
          ),
        ),
        child: Stack(
          children: [
            Center(
              child: Padding(
                padding: const EdgeInsets.only(left: 74),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.dashboard_rounded,
                        size: 30, color: context.springMutedIcon),
                    const SizedBox(height: 8),
                    Text('Main content',
                        style: TextStyle(
                            color: context.springSubInk,
                            fontWeight: FontWeight.w800)),
                    Text('$_selected selected',
                        style: TextStyle(
                            color: context.springMutedIcon,
                            fontSize: 12,
                            fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
            AnimatedContainer(
              duration:
                  _pull == 0 ? _navDuration(context, const Duration(milliseconds: 580)) : Duration.zero,
              // easeOutBack overshoots the target width slightly,
              // giving the elastic snap its rubber-band settle.
              curve: Curves.easeOutBack,
              width: width.clamp(74.0, 248.0),
              height: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    context.springPrimary.withValues(alpha: 0.94),
                    context.springDeep.withValues(alpha: 0.90),
                  ],
                ),
                borderRadius:
                    const BorderRadius.horizontal(right: Radius.circular(30)),
                border: Border(
                  right: BorderSide(
                      color: Colors.white.withValues(alpha: 0.28)),
                ),
                boxShadow: [
                  BoxShadow(
                    color: context.springDeep
                        .withValues(alpha: 0.18 + 0.22 * progress),
                    blurRadius: 18 + 14 * progress,
                    offset: const Offset(8, 0),
                  ),
                ],
              ),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => _open = !_open),
                onHorizontalDragUpdate: (d) => setState(() {
                  // Dragging from open starts at full width, so the
                  // drawer follows the finger instead of jumping shut.
                  final base = _open ? 174.0 : _pull;
                  _open = false;
                  _pull = (base + d.delta.dx).clamp(0.0, 190.0);
                }),
                onHorizontalDragEnd: (d) => setState(() {
                  final flung = (d.primaryVelocity ?? 0) > 420;
                  _open = _pull > 85 || flung;
                  _pull = 0;
                }),
                onHorizontalDragCancel: () => setState(() => _pull = 0),
                child: ClipRRect(
                  borderRadius: const BorderRadius.horizontal(
                      right: Radius.circular(30)),
                  child: Stack(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _NavItemAccess(
                            label: _open
                                ? 'Close navigation drawer'
                                : 'Open navigation drawer',
                            selected: _open,
                            onActivate: () {
                              SpringHaptics.selection();
                              setState(() => _open = !_open);
                            },
                            onNext: () => setState(() => _open = true),
                            onPrevious: () =>
                                setState(() => _open = false),
                            canNext: false,
                            canPrevious: false,
                            child: AnimatedRotation(
                              turns: progress * 0.25,
                              duration: _navDuration(
                                  context,
                                  const Duration(milliseconds: 200)),
                              child: const Icon(Icons.menu_rounded,
                                  color: Colors.white, size: 30),
                            ),
                          ),
                          const SizedBox(height: 22),
                          // Items are always mounted and ride the pull:
                          // each slides/fades in as the drawer widens
                          // past it (clipped by the drawer edge), so
                          // nothing pops in at a threshold.
                          _drawerItem(Icons.home_rounded, 'Home', 0, progress),
                          _drawerItem(
                              Icons.person_rounded, 'Profile', 1, progress),
                          _drawerItem(Icons.settings_rounded, 'Settings', 2,
                              progress),
                        ],
                      ),
                    ),
                    Positioned(
                      left: 8,
                      bottom: 26,
                      child: SpringDecorative(
                        child: Opacity(
                        opacity: (1 - progress * 1.6).clamp(0.0, 1.0),
                        child: const RotatedBox(
                          quarterTurns: 3,
                            child: Text('DRAG →',
                                style: TextStyle(
                                    color: Colors.white70,
                                    letterSpacing: 2,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900)),
                          ),
                        ),
                      ),
                    ),
                    // Grip dots on the leading edge.
                    Positioned(
                      right: 9,
                      top: 0,
                      bottom: 0,
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (var i = 0; i < 3; i++)
                              Container(
                                width: 5,
                                height: 5,
                                margin: const EdgeInsets.symmetric(vertical: 3),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white
                                      .withValues(alpha: 0.35 + 0.4 * progress),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _drawerItem(IconData icon, String label, int i, double progress) {
    final t = ((progress - i * 0.18) / 0.55).clamp(0.0, 1.0);
    final selected = _selected == label;
    // Full natural width via OverflowBox; the drawer's ClipRRect
    // reveals it as the drawer widens, so the row never overflows.
    return OverflowBox(
      minWidth: 0,
      maxWidth: 188,
      alignment: Alignment.centerLeft,
      child: SizedBox(
        width: 188,
        child: Opacity(
          opacity: 0.2 + 0.8 * t,
          child: Transform.translate(
            offset: Offset(-18 * (1 - t), 0),
            child: _NavItemAccess(
              label: label,
              selected: selected,
              // Items are only reachable once the drawer is open
              // enough to show them.
              hidden: progress <= 0.6,
              vertical: true,
              onActivate: () {
                SpringHaptics.selection();
                setState(() => _selected = label);
              },
              onNext: () {},
              onPrevious: () {},
              canNext: i < 2,
              canPrevious: i > 0,
              child: PressScale(
                onTap: progress > 0.6
                    ? () => setState(() => _selected = label)
                    : null,
              child: AnimatedContainer(
                duration: _navDuration(context, const Duration(milliseconds: 300)),
                curve: Curves.easeOutCubic,
                margin: const EdgeInsets.only(bottom: 12),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: _flatGradient(
                      Colors.white.withValues(alpha: selected ? 0.22 : 0.0)),
                  border: Border.all(
                    color:
                        Colors.white.withValues(alpha: selected ? 0.4 : 0.0),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, color: Colors.white),
                    const SizedBox(width: 13),
                      Text(label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

