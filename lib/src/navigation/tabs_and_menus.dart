part of 'navigation.dart';

/// Tabs with an elastic gliding pill indicator.
class TapPillGlide extends StatefulWidget {
  const TapPillGlide({super.key});

  @override
  State<TapPillGlide> createState() => _TapPillGlideState();
}

class _TapPillGlideState extends State<TapPillGlide> {
  int _index = 1;
  static const _labels = ['Design', 'Motion', 'Code', 'Ship'];

  @override
  Widget build(BuildContext context) {
    return GlassBox(
      radius: 999,
      padding: const EdgeInsets.all(5),
      child: LayoutBuilder(
        builder: (context, c) {
          final slot = c.maxWidth / _labels.length;
          return SizedBox(
            height: 48,
            child: Stack(
              children: [
                AnimatedPositioned(
                  duration: _navDuration(context, const Duration(milliseconds: 560)),
                  curve: Curves.easeOutBack,
                  left: _index * slot + 2,
                  top: 0,
                  bottom: 0,
                  width: slot - 4,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: context.springFlood,
                      boxShadow: [
                        BoxShadow(
                          color: SpringColors.shadeColorTwo.withValues(alpha: 0.35),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                  ),
                ),
                Row(
                  children: [
                    for (var i = 0; i < _labels.length; i++)
                      Expanded(
                        child: _NavItemAccess(
                          label: _labels[i],
                          selected: i == _index,
                          onActivate: () {
                            SpringHaptics.selection();
                            setState(() => _index = i);
                          },
                          onNext: () => setState(
                            () => _index =
                                (i + 1).clamp(0, _labels.length - 1),
                          ),
                          onPrevious: () => setState(
                            () => _index =
                                (i - 1).clamp(0, _labels.length - 1),
                          ),
                          canNext: i < _labels.length - 1,
                          canPrevious: i > 0,
                          child: PressScale(
                            onTap: () => setState(() => _index = i),
                          child: Center(
                            child: Text(_labels[i],
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: i == _index
                                      ? Colors.white
                                      : context.springSubInk
                                          .withValues(alpha: 0.65),
                                )),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ===========================================================================
// ===========================================================================
/// A menu that scales open from the exact tap origin.
class OriginMenu extends StatefulWidget {
  const OriginMenu({super.key});

  @override
  State<OriginMenu> createState() => _OriginMenuState();
}

class _OriginMenuState extends State<OriginMenu> {
  bool _open = false;
  Alignment _origin = Alignment.topLeft;
  String? _selected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _menuButton(Alignment.topLeft),
            _menuButton(Alignment.topRight),
          ],
        ),
        // Height collapses with the menu (heightFactor), so a closed
        // menu reserves no empty space; the card itself scales from
        // the exact corner whose button was tapped.
        ClipRect(
          child: AnimatedAlign(
            alignment: Alignment.topCenter,
            heightFactor: _open ? 1 : 0,
            duration: _navDuration(context, const Duration(milliseconds: 460)),
            curve: Curves.easeOutCubic,
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Align(
                alignment: _origin == Alignment.topLeft
                    ? Alignment.centerLeft
                    : Alignment.centerRight,
                child: AnimatedScale(
                  scale: _open ? 1 : 0.72,
                  alignment: _origin,
                  duration: _navDuration(context, const Duration(milliseconds: 460)),
                  curve: Curves.easeOutBack,
                  child: AnimatedOpacity(
                    opacity: _open ? 1 : 0.35,
                    duration: _navDuration(context, const Duration(milliseconds: 300)),
                    child: Container(
                      width: 238,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: context.springOpaqueCard,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color:
                                context.springPrimary.withValues(alpha: 0.18)),
                        boxShadow: [
                          BoxShadow(
                            color: context.springDeep.withValues(
                                alpha: context.springIsDark ? 0.45 : 0.18),
                            blurRadius: 26,
                            offset: const Offset(0, 12),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _menuItem(
                              Icons.edit_rounded, 'Rename Layer', '⌘R', 0),
                          _menuItem(
                              Icons.copy_rounded, 'Duplicate', '⌘D', 1),
                          _menuItem(Icons.palette_rounded, 'Copy Styles',
                              '⌥C', 2),
                          _menuItem(
                              Icons.delete_rounded, 'Delete', '⌫', 3,
                              danger: true),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _toggleMenu(Alignment origin) {
    setState(() {
      if (_open && _origin == origin) {
        _open = false;
      } else {
        _origin = origin;
        _open = true;
      }
    });
  }

  Widget _menuButton(Alignment origin) {
    final active = _open && _origin == origin;
    final side = origin == Alignment.topLeft ? 'left' : 'right';
    return _NavItemAccess(
      label: active ? 'Close $side menu' : 'Open $side menu',
      selected: active,
      onActivate: () {
        SpringHaptics.selection();
        _toggleMenu(origin);
      },
      child: PressScale(
        onTap: () => _toggleMenu(origin),
      child: AnimatedContainer(
        duration: _navDuration(context, const Duration(milliseconds: 320)),
        curve: Curves.easeOutBack,
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          gradient:
              active ? context.springFlood : _flatGradient(context.springSurface),
          border: Border.all(
            color: context.springPrimary.withValues(alpha: 0.18),
          ),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: context.springDeep.withValues(alpha: 0.35),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
          child: Icon(Icons.more_horiz_rounded,
              color: active ? Colors.white : context.springSubInk),
        ),
      ),
    );
  }

  Widget _menuItem(
      IconData icon, String label, String shortcut, int index,
      {bool danger = false}) {
    final selected = _selected == label;
    final tint = danger ? SpringColors.danger : context.springPrimary;
    return _NavItemAccess(
      label: label,
      selected: selected,
      // A closed menu's items are not announced or focusable.
      hidden: !_open,
      vertical: true,
      onActivate: () {
        SpringHaptics.selection();
        setState(() => _selected = label);
      },
      // Arrows move focus through the menu without selecting.
      onNext: () {},
      onPrevious: () {},
      canNext: index < 3,
      canPrevious: index > 0,
      child: PressScale(
        onTap: () => setState(() => _selected = label),
      child: AnimatedContainer(
        duration: _navDuration(context, const Duration(milliseconds: 300)),
        curve: Curves.easeOutCubic,
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(13),
          gradient: selected
              ? _flatGradient(tint.withValues(alpha: 0.13))
              : _flatGradient(Colors.transparent),
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: tint.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 17, color: tint),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Text(label,
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: danger ? SpringColors.danger : context.springInk)),
            ),
            AnimatedScale(
              scale: selected ? 1 : 0.6,
              duration: _navDuration(context, const Duration(milliseconds: 320)),
              curve: Curves.easeOutBack,
              child: AnimatedOpacity(
                opacity: selected ? 1 : 0.25,
                duration: _navDuration(context, const Duration(milliseconds: 240)),
                child: Icon(Icons.check_circle_rounded,
                    size: 18, color: tint),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: context.springSurface,
                borderRadius: BorderRadius.circular(7),
              ),
                child: Text(shortcut,
                    style: TextStyle(
                        color: context.springMutedIcon, fontSize: 11)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// An accordion with spring height and exit-first collapse.
class AccordionReveal extends StatefulWidget {
  const AccordionReveal({super.key});

  @override
  State<AccordionReveal> createState() => _AccordionRevealState();
}

class _AccordionRevealState extends State<AccordionReveal> {
  int _open = 0;
  static const _items = [
    ('Spring-Driven Height',
        'Height expands smoothly while text fades in late, so nothing clips at the edges.'),
    ('Exit-First Collapse',
        'On close, the inner text exits first, then the container collapses.'),
    ('Zero Layout Jank', 'Neighbouring cards stay put — no layout jank.'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < _items.length; i++)
          Padding(
            padding: EdgeInsets.only(bottom: i == _items.length - 1 ? 0 : 10),
            child: AnimatedContainer(
              duration: _navDuration(context, const Duration(milliseconds: 420)),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                // Gradient in both states (flat tint), so opening
                // lerps tint-to-tint with no colour/gradient flash.
                gradient: _flatGradient(_open == i
                    ? context.springPrimary
                        .withValues(alpha: context.springIsDark ? 0.16 : 0.08)
                    : context.springSurface),
                border: Border.all(
                  color: context.springPrimary
                      .withValues(alpha: _open == i ? 0.42 : 0.14),
                  width: _open == i ? 1.4 : 1,
                ),
                boxShadow: _open == i
                    ? [
                        BoxShadow(
                          color: context.springDeep.withValues(alpha: 0.14),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ]
                    : null,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _NavItemAccess(
                    label: _open == i
                        ? '${_items[i].$1}. ${_items[i].$2}'
                        : _items[i].$1,
                    selected: _open == i,
                    vertical: true,
                    onActivate: () {
                      SpringHaptics.selection();
                      setState(() => _open = _open == i ? -1 : i);
                    },
                    onNext: () {},
                    onPrevious: () {},
                    canNext: i < _items.length - 1,
                    canPrevious: i > 0,
                    child: PressScale(
                      onTap: () =>
                          setState(() => _open = _open == i ? -1 : i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        children: [
                          AnimatedContainer(
                            duration: _navDuration(context, const Duration(milliseconds: 380)),
                            curve: Curves.easeOutBack,
                            width: 32,
                            height: 32,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: _open == i
                                  ? context.springFlood
                                  : _flatGradient(context.springPrimary
                                      .withValues(alpha: 0.12)),
                            ),
                            child: Text('${i + 1}',
                                style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                    color: _open == i
                                        ? Colors.white
                                        : context.springPrimary)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(_items[i].$1,
                                style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 15,
                                    color: context.springInk)),
                          ),
                            AnimatedContainer(
                              duration: _navDuration(
                                  context,
                                  const Duration(milliseconds: 380)),
                              curve: Curves.easeOutBack,
                              width: 30,
                              height: 30,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: _open == i
                                  ? context.springFlood
                                  : _flatGradient(context.springPrimary
                                      .withValues(alpha: 0.10)),
                            ),
                            child: AnimatedRotation(
                              turns: _open == i ? 0.5 : 0,
                              duration: _navDuration(context, const Duration(milliseconds: 380)),
                              curve: Curves.easeOutBack,
                                child: Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    size: 19,
                                    color: _open == i
                                        ? Colors.white
                                        : context.springPrimary),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Height collapses fully when closed (no reserved
                  // space) while the text slides/fades with it. The
                  // collapsed body is excluded from semantics; the
                  // header label carries it while open.
                  ExcludeSemantics(
                    excluding: _open != i,
                    child: ClipRect(
                    child: AnimatedAlign(
                      alignment: Alignment.topLeft,
                      heightFactor: _open == i ? 1 : 0,
                      duration: _navDuration(context, const Duration(milliseconds: 460)),
                      curve: Curves.easeOutCubic,
                      child: AnimatedSlide(
                        offset:
                            _open == i ? Offset.zero : const Offset(0, -0.18),
                        duration: _navDuration(context, const Duration(milliseconds: 420)),
                        curve: Curves.easeOutCubic,
                        child: AnimatedOpacity(
                          opacity: _open == i ? 1 : 0.35,
                          duration: _navDuration(context, const Duration(milliseconds: 320)),
                          child: Padding(
                            padding: const EdgeInsets.only(
                                left: 44, right: 6, bottom: 16),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Text(_items[i].$2,
                                    style: TextStyle(
                                        color: context.springSubInk,
                                        height: 1.45,
                                        fontWeight: FontWeight.w600)),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

// ===========================================================================
// ===========================================================================
/// Tabs whose content slides in the direction of travel.
class DirectionalTabs extends StatefulWidget {
  const DirectionalTabs({
    super.key,
    this.labels = const ['Overview', 'Metrics', 'Config'],
    this.index,
    this.onChanged,
    this.color,
    this.height,
  });

  /// Tab labels.
  final List<String> labels;

  /// Selected tab; null lets the widget manage its own selection.
  final int? index;

  /// Called with the new index when a tab is tapped.
  final ValueChanged<int>? onChanged;

  /// Recolors gradients and selected states; null uses the
  /// active palette.
  final Color? color;

  /// Overall height; null keeps the designed height.
  final double? height;

  @override
  State<DirectionalTabs> createState() => _DirectionalTabsState();
}

class _DirectionalTabsState extends State<DirectionalTabs> {
  int _index = 0;
  bool _forward = true;

  void _selectTab(int i) {
    SpringHaptics.selection();
    setState(() {
      _forward = i > _selected;
      _index = i;
    });
    widget.onChanged?.call(i);
  }

  int get _selected => widget.index ?? _index;
  List<String> get _labels => widget.labels;

  @override
  void didUpdateWidget(DirectionalTabs old) {
    super.didUpdateWidget(old);
    if (widget.index != null && old.index != widget.index) {
      _forward = widget.index! > (old.index ?? _index);
    }
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(color: widget.color, height: widget.height, child: GlassBox(
      radius: 28,
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          Row(
            children: [
              for (var i = 0; i < _labels.length; i++)
                Expanded(
                  child: _NavItemAccess(
                    label: _labels[i],
                    selected: i == _selected,
                    onActivate: () => _selectTab(i),
                    onNext: () => _selectTab(
                      (i + 1).clamp(0, _labels.length - 1),
                    ),
                    onPrevious: () => _selectTab(
                      (i - 1).clamp(0, _labels.length - 1),
                    ),
                    canNext: i < _labels.length - 1,
                    canPrevious: i > 0,
                    child: PressScale(
                      onTap: () => _selectTab(i),
                    child: Column(
                      children: [
                          Text(_labels[i],
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                              fontWeight: FontWeight.w900,
                              color: i == _selected
                                  ? SpringColors.shadeColorTwo
                                  : context.springSubInk.withValues(alpha: 0.6),
                            )),
                        SizedBox(height: 8),
                          AnimatedContainer(
                            duration: _navDuration(
                                context, Duration(milliseconds: 380)),
                            curve: Curves.easeOutCubic,
                            height: 3.5,
                            width: i == _selected ? 54 : 0,
                            decoration: BoxDecoration(
                              gradient: context.springFlood,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          AnimatedSwitcher(
            duration: _navDuration(context, const Duration(milliseconds: 460)),
            transitionBuilder: (child, animation) {
              final begin = Offset(_forward ? 0.35 : -0.35, 0);
              return ClipRect(
                child: SlideTransition(
                  position: Tween<Offset>(begin: begin, end: Offset.zero)
                      .animate(CurvedAnimation(
                          parent: animation, curve: Curves.easeOutCubic)),
                  child: FadeTransition(opacity: animation, child: child),
                ),
              );
            },
            child: SizedBox(
              key: ValueKey<int>(_selected),
              width: double.infinity,
              child: switch (_selected) {
                0 => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('DAILY THROUGHPUT',
                          style: TextStyle(
                              fontSize: 11,
                              letterSpacing: 1.2,
                              fontWeight: FontWeight.w900,
                              color: context.springSubInk)),
                      SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          _Bar(34), _Bar(58), _Bar(44), _Bar(72),
                          _Bar(54), _Bar(82), _Bar(66),
                        ],
                      ),
                    ],
                  ),
                1 => const Column(
                    children: [
                      _ConfigRow('Spring Transitions', true),
                      _ConfigRow('GPU Acceleration', true),
                      _ConfigRow('Debug Telemetry', false),
                    ],
                  ),
                _ => Text(
                    'Config: all settings live here. Switch tabs and the content slides in the direction you travelled.',
                    style: TextStyle(color: context.springSubInk, height: 1.5),
                  ),
              },
            ),
          ),
        ],
      ),
    ));
  }
}

class _Bar extends StatelessWidget {
  const _Bar(this.height);

  final double height;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: SpringDecorative(
        child: Container(
          height: height,
        margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            gradient: context.springFlood,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(8)),
          ),
        ),
      ),
    );
  }
}

class _ConfigRow extends StatelessWidget {
  const _ConfigRow(this.label, this.on);

  final String label;
  final bool on;

  @override
  Widget build(BuildContext context) {
    // Display-only row: announced once as label plus on/off state.
    return Semantics(
      label: '$label, ${on ? 'on' : 'off'}',
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(
        children: [
          Expanded(
              child: Text(label,
                  style: TextStyle(fontWeight: FontWeight.w700))),
          Container(
            width: 46,
            height: 27,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              gradient: on ? context.springFlood : null,
              color: on ? null : context.springSubInk.withValues(alpha: 0.16),
            ),
            child: Align(
              alignment: on ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  width: 21,
                  height: 21,
                  decoration: BoxDecoration(
                      color: context.springCard, shape: BoxShape.circle),
                ),
              ),
            ),
            ],
          ),
        ),
      ),
    );
  }
}

