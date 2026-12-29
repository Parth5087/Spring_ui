part of 'navigation.dart';

// ===========================================================================
// Premium dock & toolbar + lists & rows (added locally; existing untouched)
// ===========================================================================

/// Status caption shared by the premium dock/list widgets below, so every
/// interaction produces immediately readable feedback.
class _NavStatus extends StatelessWidget {
  const _NavStatus(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: text,
      child: ExcludeSemantics(
        child: AnimatedSwitcher(
          duration:
              _navDuration(context, const Duration(milliseconds: 300)),
      switchInCurve: Curves.easeOutCubic,
      transitionBuilder: (child, animation) => SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.35),
          end: Offset.zero,
        ).animate(animation),
        child: FadeTransition(opacity: animation, child: child),
      ),
      child: Row(
        key: ValueKey<String>(text),
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: context.springFlood,
            ),
          ),
          const SizedBox(width: 7),
              Flexible(
                child: Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: context.springSubInk,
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

/// A coverflow dock: app tiles fan out in 3D and the centred tile faces
/// you at full size. Drag to browse (it snaps to the nearest tile), tap a
/// side tile to centre it, tap the centre tile to "launch" it.
///
/// ```dart
/// CoverflowDock(onChanged: (i) => debugPrint('centred $i'))
/// ```
class CoverflowDock extends StatefulWidget {
  /// Creates a coverflow dock.
  const CoverflowDock({
    super.key,
    this.items = const [
      NavItem(Icons.home_rounded, 'Home'),
      NavItem(Icons.route_rounded, 'Routes'),
      NavItem(Icons.calendar_month_rounded, 'Calendar'),
      NavItem(Icons.notifications_rounded, 'Alerts', badge: 3),
      NavItem(Icons.person_rounded, 'Profile'),
    ],
    this.initialIndex = 2,
    this.color,
    this.onChanged,
  });

  /// Tiles shown in the dock.
  final List<NavItem> items;

  /// Tile centred when first built.
  final int initialIndex;

  /// Recolours the centred tile; null uses the active palette.
  final Color? color;

  /// Called with the centred index after a drag or tap settles.
  final ValueChanged<int>? onChanged;

  @override
  State<CoverflowDock> createState() => _CoverflowDockState();
}

class _CoverflowDockState extends State<CoverflowDock> {
  late double _pos = widget.initialIndex
      .clamp(0, math.max(0, widget.items.length - 1))
      .toDouble();
  bool _dragging = false;
  String? _launched;

  int get _centred => _pos.round().clamp(0, widget.items.length - 1);

  void _tapTile(int i, bool isCentre) {
    SpringHaptics.selection();
    if (isCentre) {
      setState(() => _launched = widget.items[i].label);
    } else {
      setState(() {
        _launched = null;
        _pos = i.toDouble();
      });
      widget.onChanged?.call(i);
    }
  }

  void _settle() {
    setState(() {
      _dragging = false;
      _pos = _centred.toDouble();
    });
    widget.onChanged?.call(_centred);
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(
        builder: (context) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GlassBox(
              radius: 30,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
              child: LayoutBuilder(
                builder: (context, c) {
                  final centreX = c.maxWidth / 2;
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragStart: (_) =>
                        setState(() => _dragging = true),
                    onHorizontalDragUpdate: (d) => setState(() {
                      _launched = null;
                      _pos = (_pos - d.delta.dx / 64)
                          .clamp(0.0, (widget.items.length - 1).toDouble());
                    }),
                    onHorizontalDragEnd: (d) {
                      // A fling carries one extra tile in its
                      // direction before snapping to centre.
                      final velocity = d.primaryVelocity ?? 0;
                      if (velocity.abs() > 520) {
                        _pos = (_pos + (velocity < 0 ? 1 : -1)).clamp(
                            0.0, (widget.items.length - 1).toDouble());
                      }
                      SpringHaptics.selection();
                      _settle();
                    },
                    onHorizontalDragCancel: _settle,
                    child: SizedBox(
                      height: 104,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          for (var i = 0; i < widget.items.length; i++)
                            _tile(context, i, centreX),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            _NavStatus(
              _launched != null
                  ? 'Launched $_launched'
                  : '${widget.items[_centred].label} · drag, or tap centre to launch',
            ),
          ],
        ),
      ),
    );
  }

  Widget _tile(BuildContext context, int i, double centreX) {
    final offset = i - _pos;
    final distance = offset.abs();
    final scale = (1 - distance * 0.16).clamp(0.55, 1.0);
    final isCentre = i == _centred && distance < 0.5;
    return AnimatedPositioned(
      duration:
          _dragging ? Duration.zero : _navDuration(context, const Duration(milliseconds: 460)),
      curve: Curves.easeOutBack,
      left: centreX - 34 + offset * 66,
      top: 8 + distance * 9,
      child: AnimatedContainer(
        duration: _dragging
            ? Duration.zero
            : _navDuration(context, const Duration(milliseconds: 460)),
        curve: Curves.easeOutBack,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.0016)
          ..rotateY((-offset * 0.62).clamp(-1.05, 1.05))
          ..scaleByDouble(scale, scale, 1, 1),
        transformAlignment: Alignment.center,
        child: _NavItemAccess(
          label: isCentre
              ? '${_navItemLabel(widget.items[i])}, centred, '
                  'activate to launch'
              : _navItemLabel(widget.items[i]),
          selected: isCentre,
          onActivate: () => _tapTile(i, isCentre),
          onNext: () => _tapTile(
            (i + 1).clamp(0, widget.items.length - 1),
            false,
          ),
          onPrevious: () => _tapTile(
            (i - 1).clamp(0, widget.items.length - 1),
            false,
          ),
          canNext: i < widget.items.length - 1,
          canPrevious: i > 0,
          child: GestureDetector(
            excludeFromSemantics: true,
            onTap: () => _tapTile(i, isCentre),
          child: Opacity(
            opacity: (1 - distance * 0.22).clamp(0.35, 1.0),
            child: Container(
              width: 68,
              height: 84,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                // Gradient in both states so a tile becoming centred
                // lerps flood-to-flat with no colour/gradient flash.
                gradient: isCentre
                    ? context.springFlood
                    : _flatGradient(context.springSurface),
                border: Border.all(
                  color: isCentre
                      ? Colors.white.withValues(alpha: 0.55)
                      : context.springPrimary.withValues(alpha: 0.20),
                ),
                boxShadow: [
                  BoxShadow(
                    color: context.springDeep
                        .withValues(alpha: isCentre ? 0.36 : 0.12),
                    blurRadius: isCentre ? 20 : 8,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          widget.items[i].icon,
                          size: 30,
                          color: isCentre
                              ? Colors.white
                              : context.springSubInk,
                        ),
                        const SizedBox(height: 5),
                          Text(
                            widget.items[i].label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: isCentre
                                ? Colors.white
                                : context.springSubInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (widget.items[i].badge > 0)
                    Positioned(
                      top: 7,
                      right: 7,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: SpringColors.danger,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.7),
                          ),
                        ),
                          child: Text(
                            '${widget.items[i].badge}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A contextual toolbar that morphs between Edit, Format and Share modes:
/// the pill resizes smoothly and its actions slide-swap. Tapping an action
/// highlights it and names it in the caption.
///
/// ```dart
/// MorphingToolbar(onAction: (mode, action) => debugPrint('$mode/$action'))
/// ```
class MorphingToolbar extends StatefulWidget {
  /// Creates a morphing contextual toolbar.
  const MorphingToolbar({super.key, this.color, this.onAction});

  /// Recolours the toolbar; null uses the active palette.
  final Color? color;

  /// Called with the mode name and action label when an action is tapped.
  final void Function(String mode, String action)? onAction;

  @override
  State<MorphingToolbar> createState() => _MorphingToolbarState();
}

class _MorphingToolbarState extends State<MorphingToolbar> {
  static const _modes = ['Edit', 'Format', 'Share'];
  static const _modeIcons = [
    Icons.edit_rounded,
    Icons.text_format_rounded,
    Icons.share_rounded,
  ];
  static const _actions = <List<NavItem>>[
    [
      NavItem(Icons.undo_rounded, 'Undo'),
      NavItem(Icons.redo_rounded, 'Redo'),
      NavItem(Icons.content_cut_rounded, 'Cut'),
      NavItem(Icons.content_copy_rounded, 'Copy'),
      NavItem(Icons.content_paste_rounded, 'Paste'),
    ],
    [
      NavItem(Icons.format_bold_rounded, 'Bold'),
      NavItem(Icons.format_italic_rounded, 'Italic'),
      NavItem(Icons.format_underlined_rounded, 'Underline'),
      NavItem(Icons.format_align_left_rounded, 'Align'),
    ],
    [
      NavItem(Icons.link_rounded, 'Copy link'),
      NavItem(Icons.mail_rounded, 'Email'),
      NavItem(Icons.chat_bubble_rounded, 'Message'),
      NavItem(Icons.qr_code_2_rounded, 'QR code'),
      NavItem(Icons.print_rounded, 'Print'),
      NavItem(Icons.download_rounded, 'Export'),
    ],
  ];

  int _mode = 0;
  int _direction = 1; // slide direction of the last mode change
  String? _lastAction;

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(
        builder: (context) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < _modes.length; i++)
                  _NavItemAccess(
                    label: '${_modes[i]} mode',
                    selected: i == _mode,
                    onActivate: () {
                      SpringHaptics.selection();
                      setState(() {
                        _direction = i >= _mode ? 1 : -1;
                        _mode = i;
                        _lastAction = null;
                      });
                    },
                    onNext: () {},
                    onPrevious: () {},
                    canNext: i < _modes.length - 1,
                    canPrevious: i > 0,
                    child: PressScale(
                      onTap: () => setState(() {
                        _direction = i >= _mode ? 1 : -1;
                        _mode = i;
                        _lastAction = null;
                      }),
                    child: AnimatedContainer(
                      duration: _navDuration(context, const Duration(milliseconds: 320)),
                      curve: Curves.easeOutCubic,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: i == _mode
                            ? context.springFlood
                            : _flatGradient(context.springSurface),
                        border: Border.all(
                          color: context.springPrimary.withValues(alpha: 0.22),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _modeIcons[i],
                            size: 16,
                            color: i == _mode
                                ? Colors.white
                                : context.springSubInk,
                          ),
                          const SizedBox(width: 6),
                            Text(
                              _modes[i],
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: i == _mode
                                    ? Colors.white
                                    : context.springSubInk,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: AnimatedContainer(
              duration: _navDuration(context, const Duration(milliseconds: 480)),
              curve: Curves.easeOutBack,
              width: 56.0 * _actions[_mode].length + 16,
              child: GlassBox(
                radius: 999,
                padding: const EdgeInsets.all(8),
                child: AnimatedSwitcher(
                  duration: _navDuration(context, const Duration(milliseconds: 340)),
                  switchInCurve: Curves.easeOutBack,
                  transitionBuilder: (child, animation) => SlideTransition(
                    position: Tween<Offset>(
                      begin: Offset(0.14 * _direction, 0),
                      end: Offset.zero,
                    ).animate(animation),
                    child: FadeTransition(opacity: animation, child: child),
                  ),
                  child: Row(
                    key: ValueKey<int>(_mode),
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      for (final action in _actions[_mode])
                        _actionButton(context, action),
                    ],
                  ),
                ),
              ),
              ),
            ),
            const SizedBox(height: 10),
            _NavStatus(
              _lastAction == null
                  ? '${_modes[_mode]} tools · tap an action'
                  : '${_modes[_mode]} → $_lastAction',
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionButton(BuildContext context, NavItem action) {
    final active = _lastAction == action.label;
    final index = _actions[_mode].indexOf(action);
    void activate() {
      setState(() => _lastAction = action.label);
      widget.onAction?.call(_modes[_mode], action.label);
    }

    return _NavItemAccess(
      label: action.label,
      selected: active,
      onActivate: () {
        SpringHaptics.selection();
        activate();
      },
      onNext: () {},
      onPrevious: () {},
      canNext: index < _actions[_mode].length - 1,
      canPrevious: index > 0,
      child: PressScale(
        onTap: activate,
      child: AnimatedContainer(
        duration: _navDuration(context, const Duration(milliseconds: 280)),
        curve: Curves.easeOutBack,
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: active
              ? context.springFlood
              : _flatGradient(
                  context.springPrimary.withValues(alpha: 0.10)),
          border: Border.all(
            color: context.springPrimary.withValues(alpha: 0.16),
          ),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: context.springDeep.withValues(alpha: 0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 5),
                  ),
                ]
              : null,
        ),
          child: Icon(
            action.icon,
            size: 22,
            color: active ? Colors.white : context.springSubInk,
          ),
        ),
      ),
    );
  }
}

/// A morphing editing toolbar: a compact glass pill with quick actions
/// and a gradient plus button in the centre. Tapping the plus rotates it
/// into a close cross while the pill itself morphs open into a full
/// editing grid — Trim, Crop, Enhance, Text, Audio, Speed, Duplicate,
/// Undo, Share, Save, Delete and Close — whose cells rise in staggered.
/// Tapping an action selects it and names it in the caption; Close (or
/// the cross) morphs the panel back into the pill. The closed pill
/// reserves no empty space for the grid.
///
/// ```dart
/// MorphingEditToolbar(onAction: (a) => debugPrint('edit $a'))
/// ```
class MorphingEditToolbar extends StatefulWidget {
  /// Creates a morphing editing toolbar.
  const MorphingEditToolbar({super.key, this.color, this.onAction});

  /// Recolours the toolbar; null uses the active palette.
  final Color? color;

  /// Called with the action label when an editing action is tapped.
  final ValueChanged<String>? onAction;

  @override
  State<MorphingEditToolbar> createState() => _MorphingEditToolbarState();
}

class _MorphingEditToolbarState extends State<MorphingEditToolbar> {
  static const _actions = <NavItem>[
    NavItem(Icons.content_cut_rounded, 'Trim'),
    NavItem(Icons.crop_rounded, 'Crop'),
    NavItem(Icons.auto_awesome_rounded, 'Enhance'),
    NavItem(Icons.text_fields_rounded, 'Text'),
    NavItem(Icons.graphic_eq_rounded, 'Audio'),
    NavItem(Icons.speed_rounded, 'Speed'),
    NavItem(Icons.control_point_duplicate_rounded, 'Duplicate'),
    NavItem(Icons.undo_rounded, 'Undo'),
    NavItem(Icons.ios_share_rounded, 'Share'),
    NavItem(Icons.save_rounded, 'Save'),
    NavItem(Icons.delete_outline_rounded, 'Delete'),
    NavItem(Icons.close_rounded, 'Close'),
  ];

  // Quick actions flanking the plus button while closed.
  static const _quick = <int>[0, 1, 3, 8];

  bool _open = false;
  String? _selected;

  void _tapAction(NavItem action) {
    if (action.label == 'Close') {
      setState(() => _open = false);
      return;
    }
    setState(() => _selected = action.label);
    widget.onAction?.call(action.label);
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(
        builder: (context) {
          final reduceMotion =
              context.springMotion.shouldReduceMotion(context);
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final fullWidth = constraints.maxWidth;
                  final closedWidth = math.min(320.0, fullWidth);
                  return TweenAnimationBuilder<double>(
                    tween: Tween<double>(end: _open ? 1 : 0),
                    duration: reduceMotion
                        ? Duration.zero
                        : _navDuration(context, const Duration(milliseconds: 560)),
                    curve: Curves.easeOutCubic,
                    builder: (context, t, _) {
                      final width =
                          closedWidth + (fullWidth - closedWidth) * t;
                      final radius = 999 - (999 - 34) * t;
                      return Center(
                        child: SizedBox(
                          width: width,
                          child: SpringLiquidGlass(
                            radius: radius,
                            frost: 0.4,
                            interactive: true,
                            padding: const EdgeInsets.all(8),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _topBar(context, t),
                                if (t > 0.001)
                                  ClipRect(
                                    child: Align(
                                      alignment: Alignment.topCenter,
                                      heightFactor: t.clamp(0.0, 1.0),
                                      child: _grid(context, t),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
              const SizedBox(height: 10),
              _NavStatus(
                _selected == null
                    ? (_open
                        ? 'Editing tools · tap an action'
                        : 'Tap + to expand editing tools')
                    : '$_selected selected',
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _topBar(BuildContext context, double t) {
    return SizedBox(
      height: 52,
      child: Row(
        children: [
          Expanded(child: _quickButton(context, _actions[_quick[0]])),
          Expanded(child: _quickButton(context, _actions[_quick[1]])),
          // The plus button: rotates into a close cross as the panel
          // morphs open, and back again as it closes.
          _NavItemAccess(
            label: _open ? 'Close editing tools' : 'Open editing tools',
            selected: _open,
            onActivate: () {
              SpringHaptics.selection();
              setState(() => _open = !_open);
            },
            child: PressScale(
              onTap: () => setState(() => _open = !_open),
            child: Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: context.springFlood,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.55),
                ),
                boxShadow: [
                  BoxShadow(
                    color: context.springDeep.withValues(alpha: 0.38),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
                child: Transform.rotate(
                  angle: t * math.pi / 4,
                  child: const Icon(
                    Icons.add_rounded,
                    size: 28,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
          Expanded(child: _quickButton(context, _actions[_quick[2]])),
          Expanded(child: _quickButton(context, _actions[_quick[3]])),
        ],
      ),
    );
  }

  Widget _quickButton(BuildContext context, NavItem action) {
    final active = _selected == action.label;
    return _NavItemAccess(
      label: action.label,
      selected: active,
      // 48px hit area inside the 52px bar slot.
      minTarget: true,
      onActivate: () {
        SpringHaptics.selection();
        _tapAction(action);
      },
      child: PressScale(
        onTap: () => _tapAction(action),
      child: Center(
        child: AnimatedContainer(
          duration: _navDuration(context, const Duration(milliseconds: 280)),
          curve: Curves.easeOutBack,
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: active
                ? context.springFlood
                : _flatGradient(
                    context.springPrimary.withValues(alpha: 0.10)),
            border: Border.all(
              color: context.springPrimary.withValues(alpha: 0.16),
            ),
          ),
            child: Icon(
              action.icon,
              size: 21,
              color: active ? Colors.white : context.springSubInk,
            ),
          ),
        ),
      ),
    );
  }

  Widget _grid(BuildContext context, double t) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var row = 0; row < 3; row++) ...[
            if (row > 0) const SizedBox(height: 8),
            Row(
              children: [
                for (var col = 0; col < 4; col++) ...[
                  if (col > 0) const SizedBox(width: 8),
                  Expanded(
                    child: _cell(context, _actions[row * 4 + col],
                        row * 4 + col, t),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _cell(BuildContext context, NavItem action, int index, double t) {
    // Each cell rises and settles a beat after its neighbour, so the
    // grid cascades open instead of appearing all at once.
    final local = ((t - index * 0.035) / 0.55).clamp(0.0, 1.0);
    final eased = Curves.easeOutBack.transform(local);
    final active = _selected == action.label;
    final danger = action.label == 'Delete';
    return Transform.translate(
      offset: Offset(0, 18 * (1 - local)),
      child: Transform.scale(
        scale: 0.82 + 0.18 * eased,
        child: _NavItemAccess(
          label: action.label,
          selected: active,
          hidden: !_open,
          onActivate: () {
            SpringHaptics.selection();
            _tapAction(action);
          },
          onNext: () {},
          onPrevious: () {},
          canNext: index < _actions.length - 1,
          canPrevious: index > 0,
          child: PressScale(
            onTap: () => _tapAction(action),
          child: AnimatedContainer(
            duration: _navDuration(context, const Duration(milliseconds: 280)),
            curve: Curves.easeOutBack,
            height: 74,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: active
                  ? context.springFlood
                  : _flatGradient(context.springSurface),
              border: Border.all(
                color: danger
                    ? SpringColors.danger.withValues(alpha: 0.45)
                    : context.springPrimary.withValues(alpha: 0.18),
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
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  action.icon,
                  size: 23,
                  color: active
                      ? Colors.white
                      : (danger
                          ? SpringColors.danger
                          : context.springSubInk),
                ),
                const SizedBox(height: 5),
                  Text(
                    action.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: active
                          ? Colors.white
                          : (danger
                              ? SpringColors.danger
                              : context.springSubInk),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A reading toolbar that hides while you scroll down through its mini
/// article and springs back the moment you scroll up, with a reading
/// progress line filling along its base.
///
/// ```dart
/// const ScrollHideToolbar(title: 'Morning routes')
/// ```
class ScrollHideToolbar extends StatefulWidget {
  /// Creates a scroll-aware toolbar over a mini article.
  const ScrollHideToolbar({
    super.key,
    this.title = 'Morning routes',
    this.color,
    this.onProgress,
  });

  /// Title shown in the toolbar.
  final String title;

  /// Recolours the toolbar; null uses the active palette.
  final Color? color;

  /// Called with reading progress (0 to 1) as the article scrolls.
  final ValueChanged<double>? onProgress;

  @override
  State<ScrollHideToolbar> createState() => _ScrollHideToolbarState();
}

class _ScrollHideToolbarState extends State<ScrollHideToolbar> {
  final ScrollController _scroll = ScrollController();
  double _progress = 0;
  bool _visible = true;
  double _lastOffset = 0;
  String? _action;

  static const _lines = [
    'Route 4 leaves the depot at 7:10 sharp.',
    'Aarav boards first, then Meera at the gate.',
    'The bridge crossing adds four quiet minutes.',
    'Guardians get a live ping at every stop.',
    'School gate handoff is confirmed by scan.',
    'Route 7 loops back through the market lane.',
    'Rain plan: covered pickup at the north porch.',
    'Every seat is named, every driver familiar.',
    'The afternoon run mirrors the morning one.',
    'Safe. Consistent. Every day.',
  ];

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final offset = _scroll.offset;
    final max = _scroll.position.maxScrollExtent;
    final delta = offset - _lastOffset;
    setState(() {
      _progress = max <= 0 ? 0 : (offset / max).clamp(0.0, 1.0);
      if (offset <= 4) {
        _visible = true;
      } else if (delta > 3) {
        _visible = false;
      } else if (delta < -3) {
        _visible = true;
      }
    });
    _lastOffset = offset;
    widget.onProgress?.call(_progress);
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(
        builder: (context) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: Container(
                height: 248,
                decoration: BoxDecoration(
                  color: context.springSurface,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: context.springPrimary.withValues(alpha: 0.20),
                  ),
                ),
                child: Stack(
                  children: [
                    ListView.builder(
                      controller: _scroll,
                      physics: const ClampingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(18, 76, 18, 18),
                      itemCount: _lines.length,
                      itemBuilder: (context, i) => Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 26,
                              height: 26,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: context.springPrimary
                                    .withValues(alpha: 0.14),
                              ),
                              child: Text(
                                '${i + 1}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                  color: context.springPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _lines[i],
                                style: TextStyle(
                                  fontSize: 14.5,
                                  height: 1.35,
                                  fontWeight: FontWeight.w600,
                                  color: context.springInk,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    AnimatedPositioned(
                      duration: _navDuration(
                          context, const Duration(milliseconds: 460)),
                      curve: Curves.easeOutBack,
                      left: 12,
                      right: 12,
                      top: _visible ? 12 : -76,
                      // A hidden toolbar is not announced/focusable.
                      child: ExcludeSemantics(
                        excluding: !_visible,
                        child: ExcludeFocus(
                          excluding: !_visible,
                          child: AnimatedScale(
                        scale: _visible ? 1 : 0.92,
                        duration: _navDuration(context, const Duration(milliseconds: 460)),
                        curve: Curves.easeOutCubic,
                        child: GlassBox(
                        radius: 999,
                        padding: const EdgeInsets.fromLTRB(18, 8, 8, 8),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    widget.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w900,
                                      color: context.springInk,
                                    ),
                                  ),
                                ),
                                _toolIcon(context, Icons.bookmark_rounded,
                                    'Bookmarked'),
                                _toolIcon(context, Icons.share_rounded,
                                    'Share ready'),
                              ],
                            ),
                            const SizedBox(height: 7),
                            // Palette-gradient progress fill that
                            // tracks the scroll position exactly.
                            Semantics(
                              label: 'Reading progress',
                              value:
                                  '${(_progress * 100).round()} percent',
                              child: ExcludeSemantics(
                                child: Container(
                                  height: 5,
                                  decoration: BoxDecoration(
                                    borderRadius:
                                        BorderRadius.circular(999),
                                    color: context.springPrimary
                                        .withValues(alpha: 0.16),
                                  ),
                              child: FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: _progress.clamp(0.02, 1.0),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        borderRadius:
                                            BorderRadius.circular(999),
                                        gradient: LinearGradient(
                                          colors: [
                                            context.springPrimary,
                                            context.springAccent,
                                          ],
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
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            _NavStatus(
              _action ??
                  (_visible
                      ? 'Scroll down — toolbar hides · ${(_progress * 100).round()}% read'
                      : 'Toolbar hidden · scroll up to reveal'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _toolIcon(BuildContext context, IconData icon, String message) {
    final active = _action == message;
    return _NavItemAccess(
      label: message,
      selected: active,
      onActivate: () {
        SpringHaptics.selection();
        setState(() => _action = active ? null : message);
      },
      child: PressScale(
        onTap: () =>
            setState(() => _action = active ? null : message),
      child: AnimatedContainer(
        duration: _navDuration(context, const Duration(milliseconds: 320)),
        curve: Curves.easeOutBack,
        width: 38,
        height: 38,
        margin: const EdgeInsets.only(left: 6),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: active
              ? context.springFlood
              : _flatGradient(
                  context.springPrimary.withValues(alpha: 0.12)),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: context.springDeep.withValues(alpha: 0.35),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
          child: Icon(icon,
              size: 19,
              color: active ? Colors.white : context.springPrimary),
        ),
      ),
    );
  }
}

/// A command bar that grows into a palette: tap it and quick actions
/// unfold beneath with a stagger; filter chips narrow the list, tapping
/// a command runs it (caption confirms) and collapses the palette.
/// Closed, it occupies only the bar's height — no reserved space.
///
/// ```dart
/// CommandPaletteBar(onCommand: (c) => debugPrint(c))
/// ```
class CommandPaletteBar extends StatefulWidget {
  /// Creates a command palette bar.
  const CommandPaletteBar({super.key, this.color, this.onCommand});

  /// Recolours the bar; null uses the active palette.
  final Color? color;

  /// Called with the chosen command label.
  final ValueChanged<String>? onCommand;

  @override
  State<CommandPaletteBar> createState() => _CommandPaletteBarState();
}

class _CommandPaletteBarState extends State<CommandPaletteBar> {
  static const _filters = ['All', 'Trips', 'People', 'Settings'];
  static const _commands = <(String, String, IconData)>[
    ('Trips', 'Start morning route', Icons.route_rounded),
    ('Trips', 'Add a new stop', Icons.add_location_alt_rounded),
    ('Trips', 'Share live tracking', Icons.share_location_rounded),
    ('People', 'Message guardian', Icons.chat_bubble_rounded),
    ('People', 'Assign a driver', Icons.person_add_rounded),
    ('Settings', 'Notification preferences', Icons.notifications_rounded),
    ('Settings', 'Appearance and palette', Icons.palette_rounded),
  ];

  bool _open = false;
  String _filter = 'All';
  String? _ran;

  List<(String, String, IconData)> get _visible => _filter == 'All'
      ? _commands
      : _commands.where((c) => c.$1 == _filter).toList();

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(
        builder: (context) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GlassBox(
              radius: 28,
              padding: const EdgeInsets.all(10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _NavItemAccess(
                    label: _open
                        ? 'Close command palette'
                        : 'Open command palette',
                    selected: _open,
                    onActivate: () {
                      SpringHaptics.selection();
                      setState(() {
                        _open = !_open;
                        _ran = null;
                      });
                    },
                    child: PressScale(
                      onTap: () => setState(() {
                        _open = !_open;
                        _ran = null;
                      }),
                    child: AnimatedContainer(
                      duration: _navDuration(context, const Duration(milliseconds: 420)),
                      curve: Curves.easeOutCubic,
                      height: 52,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        gradient: _open
                            ? context.springFlood
                            : _flatGradient(context.springSurface),
                        border: Border.all(
                          color:
                              context.springPrimary.withValues(alpha: 0.22),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.bolt_rounded,
                            color:
                                _open ? Colors.white : context.springPrimary,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _open
                                  ? 'Choose a command…'
                                  : 'Quick commands',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: _open
                                    ? Colors.white
                                    : context.springInk,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(7),
                              color: (_open
                                      ? Colors.white
                                      : context.springPrimary)
                                  .withValues(alpha: 0.16),
                            ),
                            child: Text(
                              '⌘K',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                color: _open
                                    ? Colors.white
                                    : context.springPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                            AnimatedRotation(
                              turns: _open ? 0.5 : 0,
                              duration: _navDuration(
                                  context,
                                  const Duration(milliseconds: 360)),
                              curve: Curves.easeOutBack,
                              child: Icon(
                                Icons.keyboard_arrow_down_rounded,
                                color: _open
                                    ? Colors.white
                                    : context.springMutedIcon,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  AnimatedSize(
                    duration: _navDuration(context, const Duration(milliseconds: 460)),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.topCenter,
                    child: !_open
                        ? const SizedBox(width: double.infinity)
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SizedBox(height: 12),
                              // Wrap so large text cannot overflow
                              // the chip row.
                              Wrap(
                                spacing: 7,
                                runSpacing: 7,
                                children: [
                                  for (final f in _filters)
                                    _filterChip(context, f),
                                ],
                              ),
                              const SizedBox(height: 10),
                              for (var i = 0; i < _visible.length; i++)
                                _commandRow(context, _visible[i], i),
                            ],
                          ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            _NavStatus(
              _ran != null
                  ? 'Ran: $_ran'
                  : _open
                      ? '${_visible.length} commands · tap one to run it'
                      : 'Tap the bar to open the palette',
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterChip(BuildContext context, String f) {
    final active = _filter == f;
    final index = _filters.indexOf(f);
    return _NavItemAccess(
      label: '$f filter',
      selected: active,
      onActivate: () {
        SpringHaptics.selection();
        setState(() => _filter = f);
      },
      onNext: () {},
      onPrevious: () {},
      canNext: index < _filters.length - 1,
      canPrevious: index > 0,
      child: PressScale(
        onTap: () => setState(() => _filter = f),
      child: AnimatedContainer(
        duration: _navDuration(context, const Duration(milliseconds: 280)),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient:
              active ? context.springFlood : _flatGradient(context.springSurface),
          border: Border.all(
            color: context.springPrimary.withValues(alpha: 0.22),
          ),
        ),
          child: Text(
            f,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: active ? Colors.white : context.springSubInk,
            ),
          ),
        ),
      ),
    );
  }

  Widget _commandRow(
    BuildContext context,
    (String, String, IconData) command,
    int i,
  ) {
    return TweenAnimationBuilder<double>(
      key: ValueKey<String>('${_filter}_${command.$2}'),
      tween: Tween(begin: 0, end: 1),
      duration: _navDuration(context, Duration(milliseconds: 320 + i * 70)),
      curve: Curves.easeOutCubic,
      builder: (context, v, child) => Opacity(
        opacity: 0.35 + 0.65 * v.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, 14 * (1 - v)),
          child: child,
        ),
      ),
      child: _NavItemAccess(
        label: '${command.$2}, ${command.$1}',
        vertical: true,
        onActivate: () {
          SpringHaptics.selection();
          setState(() {
            _ran = command.$2;
            _open = false;
          });
          widget.onCommand?.call(command.$2);
        },
        onNext: () {},
        onPrevious: () {},
        canNext: i < _visible.length - 1,
        canPrevious: i > 0,
        child: PressScale(
          onTap: () {
            setState(() {
              _ran = command.$2;
              _open = false;
            });
            widget.onCommand?.call(command.$2);
          },
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: context.springSurface,
            border: Border.all(
              color: context.springPrimary.withValues(alpha: 0.16),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: context.springPrimary.withValues(alpha: 0.13),
                ),
                child: Icon(
                  command.$3,
                  size: 19,
                  color: context.springPrimary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  command.$2,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: context.springInk,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: context.springAccent.withValues(alpha: 0.18),
                ),
                child: Text(
                  command.$1,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: context.springIsDark
                        ? context.springAccent
                        : const Color(0xFF8A5D00),
                  ),
                ),
              ),
              const SizedBox(width: 6),
                Icon(Icons.arrow_forward_rounded,
                    size: 17, color: context.springMutedIcon),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A row with two-way swipe actions: slide right to pin, slide left to
/// reveal Archive and Delete. It snaps open or shut, and Archive/Delete
/// collapse the row with an Undo in the caption.
///
/// ```dart
/// const SwipeActionRow(title: 'Saturday extra trip', subtitle: 'Route 4')
/// ```
class SwipeActionRow extends StatefulWidget {
  /// Creates a two-way swipe-action row.
  const SwipeActionRow({
    super.key,
    this.title = 'Saturday extra trip',
    this.subtitle = 'Dec 19 · 8:00 AM · Route 4',
    this.color,
    this.onAction,
  });

  /// Row headline.
  final String title;

  /// Row caption under the headline.
  final String subtitle;

  /// Recolours the row; null uses the active palette.
  final Color? color;

  /// Called with 'pin', 'unpin', 'archive' or 'delete'.
  final ValueChanged<String>? onAction;

  @override
  State<SwipeActionRow> createState() => _SwipeActionRowState();
}

class _SwipeActionRowState extends State<SwipeActionRow> {
  double _offset = 0;
  bool _dragging = false;
  bool _pinned = false;
  String? _gone; // 'archived' or 'deleted'

  void _snap() {
    setState(() {
      _dragging = false;
      _offset = _offset < -64 ? -148 : (_offset > 44 ? 84 : 0);
    });
  }

  void _act(String action) {
    SpringHaptics.medium();
    setState(() {
      _offset = 0;
      if (action == 'pin') _pinned = !_pinned;
      if (action == 'archive') _gone = 'archived';
      if (action == 'delete') _gone = 'deleted';
    });
    widget.onAction?.call(
      action == 'pin' ? (_pinned ? 'pin' : 'unpin') : action,
    );
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(
        builder: (context) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedSize(
              duration: _navDuration(context, const Duration(milliseconds: 440)),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: _gone != null
                  ? const SizedBox(width: double.infinity)
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(22),
                      child: SizedBox(
                        height: 78,
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: Row(
                                children: [
                                  _actionZone(
                                    context,
                                    width: 84,
                                    icon: _pinned
                                        ? Icons.push_pin_rounded
                                        : Icons.push_pin_outlined,
                                    label: _pinned ? 'Unpin' : 'Pin',
                                    colour: context.springAccent,
                                    onTap: () => _act('pin'),
                                  ),
                                  const Spacer(),
                                  _actionZone(
                                    context,
                                    width: 74,
                                    icon: Icons.archive_rounded,
                                    label: 'Archive',
                                    colour: context.springPrimary,
                                    onTap: () => _act('archive'),
                                  ),
                                  _actionZone(
                                    context,
                                    width: 74,
                                    icon: Icons.delete_rounded,
                                    label: 'Delete',
                                    colour: SpringColors.danger,
                                    onTap: () => _act('delete'),
                                  ),
                                ],
                              ),
                            ),
                            AnimatedPositioned(
                              duration: _dragging
                                  ? Duration.zero
                                  : _navDuration(
                                      context,
                                      const Duration(milliseconds: 420)),
                              curve: Curves.easeOutBack,
                              left: _offset,
                              right: -_offset,
                              top: 0,
                              bottom: 0,
                              child: _NavItemAccess(
                                label:
                                    '${widget.title}, ${widget.subtitle}'
                                    '${_pinned ? ', pinned' : ''}',
                                selected: _pinned,
                                // Arrow keys reveal the swipe actions:
                                // right for pin, left for archive/delete.
                                onActivate: () {
                                  if (_offset != 0) {
                                    setState(() => _offset = 0);
                                  }
                                },
                                onNext: () =>
                                    setState(() => _offset = 84),
                                onPrevious: () =>
                                    setState(() => _offset = -148),
                                canNext: false,
                                canPrevious: false,
                                child: GestureDetector(
                                  excludeFromSemantics: true,
                                behavior: HitTestBehavior.opaque,
                                onHorizontalDragStart: (_) =>
                                    setState(() => _dragging = true),
                                onHorizontalDragUpdate: (d) => setState(
                                  () => _offset = (_offset + d.delta.dx)
                                      .clamp(-148.0, 84.0),
                                ),
                                onHorizontalDragEnd: (_) => _snap(),
                                onHorizontalDragCancel: _snap,
                                onTap: () {
                                  if (_offset != 0) {
                                    setState(() => _offset = 0);
                                  }
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  decoration: BoxDecoration(
                                    color: context.springOpaqueCard,
                                    borderRadius: BorderRadius.circular(22),
                                    border: Border.all(
                                      color: context.springPrimary
                                          .withValues(alpha: 0.20),
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: context.springDeep.withValues(
                                            alpha: _offset == 0 ? 0.08 : 0.22),
                                        blurRadius: _offset == 0 ? 12 : 22,
                                        offset: Offset(
                                            _offset == 0
                                                ? 0
                                                : (_offset > 0 ? 6 : -6),
                                            6),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 46,
                                        height: 46,
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(15),
                                          gradient: context.springFlood,
                                        ),
                                        child: const Icon(
                                          Icons.directions_bus_rounded,
                                          color: Colors.white,
                                          size: 24,
                                        ),
                                      ),
                                      const SizedBox(width: 13),
                                      Expanded(
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Flexible(
                                                  child: Text(
                                                    widget.title,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontSize: 15.5,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color: context.springInk,
                                                    ),
                                                  ),
                                                ),
                                                if (_pinned) ...[
                                                  const SizedBox(width: 6),
                                                  Icon(
                                                    Icons.push_pin_rounded,
                                                    size: 15,
                                                    color: context.springAccent,
                                                  ),
                                                ],
                                              ],
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              widget.subtitle,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w600,
                                                color: context.springSubInk,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                        Icon(
                                          Icons.swap_horiz_rounded,
                                          color: context.springMutedIcon,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
            const SizedBox(height: 10),
            if (_gone != null)
              _NavItemAccess(
                label: 'Row $_gone, undo',
                minTarget: true,
                onActivate: () {
                  SpringHaptics.selection();
                  setState(() => _gone = null);
                },
                child: PressScale(
                  onTap: () => setState(() => _gone = null),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: context.springFlood,
                  ),
                    child: Text(
                      'Row $_gone — tap to undo',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              )
            else
              _NavStatus(
                _pinned
                    ? 'Pinned · swipe right again to unpin'
                    : 'Swipe right to pin · left for archive/delete',
              ),
          ],
        ),
      ),
    );
  }

  Widget _actionZone(
    BuildContext context, {
    required double width,
    required IconData icon,
    required String label,
    required Color colour,
    required VoidCallback onTap,
  }) {
    // How far this zone is revealed (0..1), from the row offset.
    final reveal = (colour == context.springAccent
            ? (_offset / width)
            : (-_offset / (width * 2)))
        .clamp(0.0, 1.0);
    // Dark ink on the yellow accent; white on primary/danger.
    final ink =
        colour == context.springAccent ? const Color(0xFF3A2A00) : Colors.white;
    // Covered zones are not announced or focusable; the row's arrow
    // keys reveal them first.
    final revealed = colour == context.springAccent
        ? _offset > 44
        : _offset < -64;
    return _NavItemAccess(
      label: label,
      hidden: !revealed,
      onActivate: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: onTap,
      child: Container(
        width: width,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color.lerp(colour, Colors.black, 0.14)!,
              colour,
            ],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
        ),
        child: Transform.scale(
          scale: 0.78 + 0.22 * reveal,
          child: Opacity(
            opacity: 0.6 + 0.4 * reveal,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: ink, size: 22),
                const SizedBox(height: 4),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: ink,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A journey timeline list: tap any stop and it expands in place with
/// detail while the progress line fills up to that stop.
///
/// ```dart
/// ExpandableTimelineList(onChanged: (i) => debugPrint('stop $i'))
/// ```
class ExpandableTimelineList extends StatefulWidget {
  /// Creates an expandable timeline list.
  const ExpandableTimelineList({super.key, this.color, this.onChanged});

  /// Recolours the timeline; null uses the active palette.
  final Color? color;

  /// Called with the expanded stop index.
  final ValueChanged<int>? onChanged;

  @override
  State<ExpandableTimelineList> createState() =>
      _ExpandableTimelineListState();
}

class _ExpandableTimelineListState extends State<ExpandableTimelineList> {
  static const _stops = <(String, String, String)>[
    ('Depot', '7:10 AM', 'Driver checks seats and route before leaving.'),
    ('Aarav — Maple Gate', '7:18 AM', 'Guardian notified; seat 4 reserved.'),
    ('Meera — Lake View', '7:26 AM', 'Covered pickup point if it rains.'),
    ('School gate', '7:40 AM', 'Handoff confirmed by guardian scan.'),
  ];

  int _open = 1;

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(
        builder: (context) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GlassBox(
              radius: 28,
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < _stops.length; i++)
                    _stopRow(context, i),
                ],
              ),
            ),
            const SizedBox(height: 10),
            _NavStatus(
              'Stop ${_open + 1} of ${_stops.length} · ${_stops[_open].$1}',
            ),
          ],
        ),
      ),
    );
  }

  Widget _stopRow(BuildContext context, int i) {
    final stop = _stops[i];
    final reached = i <= _open;
    final open = i == _open;
    final last = i == _stops.length - 1;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 30,
            child: SpringDecorative(
              child: Column(
              children: [
                AnimatedContainer(
                  duration: _navDuration(context, const Duration(milliseconds: 380)),
                  curve: Curves.easeOutBack,
                  width: open ? 28 : 20,
                  height: open ? 28 : 20,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: reached
                        ? context.springFlood
                        : _flatGradient(
                            context.springMutedIcon.withValues(alpha: 0.25)),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.7),
                      width: 2,
                    ),
                  ),
                  child: Icon(
                    open
                        ? Icons.directions_bus_rounded
                        : reached
                            ? Icons.check_rounded
                            : Icons.circle,
                    size: open ? 15 : 11,
                    color: Colors.white,
                  ),
                ),
                  if (!last)
                    Expanded(
                      child: AnimatedContainer(
                        duration: _navDuration(
                            context,
                            const Duration(milliseconds: 460)),
                        width: 4,
                        margin:
                            const EdgeInsets.symmetric(vertical: 4),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          gradient: i < _open
                              ? LinearGradient(
                                  colors: [
                                    context.springPrimary,
                                    context.springAccent,
                                  ],
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                )
                              : _flatGradient(context.springMutedIcon
                                  .withValues(alpha: 0.22)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _NavItemAccess(
              label: open
                  ? '${stop.$1}, ${stop.$2}. ${stop.$3}'
                  : '${stop.$1}, ${stop.$2}',
              selected: open,
              vertical: true,
              onActivate: () {
                SpringHaptics.selection();
                setState(() => _open = i);
                widget.onChanged?.call(i);
              },
              onNext: () {},
              onPrevious: () {},
              canNext: i < _stops.length - 1,
              canPrevious: i > 0,
              child: PressScale(
                onTap: () {
                  setState(() => _open = i);
                  widget.onChanged?.call(i);
                },
              child: AnimatedContainer(
                duration: _navDuration(context, const Duration(milliseconds: 380)),
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  color: open
                      ? context.springPrimary.withValues(alpha: 0.13)
                      : context.springSurface,
                  border: Border.all(
                    color: context.springPrimary
                        .withValues(alpha: open ? 0.42 : 0.14),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            stop.$1,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: context.springInk,
                            ),
                          ),
                        ),
                        Text(
                          stop.$2,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w900,
                            color: context.springPrimary,
                          ),
                        ),
                      ],
                    ),
                    ClipRect(
                      child: AnimatedAlign(
                        alignment: Alignment.topLeft,
                        heightFactor: open ? 1 : 0,
                        duration: _navDuration(context, const Duration(milliseconds: 440)),
                        curve: Curves.easeOutCubic,
                        child: AnimatedSlide(
                          offset: open ? Offset.zero : const Offset(0, -0.25),
                          duration: _navDuration(context, const Duration(milliseconds: 400)),
                          curve: Curves.easeOutCubic,
                          child: AnimatedOpacity(
                            opacity: open ? 1 : 0.35,
                            duration: _navDuration(context, const Duration(milliseconds: 300)),
                            child: Padding(
                              padding: const EdgeInsets.only(top: 7),
                                child: Text(
                                  stop.$3,
                                  style: TextStyle(
                                    fontSize: 13,
                                    height: 1.35,
                                    fontWeight: FontWeight.w600,
                                    color: context.springSubInk,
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
            ),
          ),
        ],
      ),
    );
  }
}

/// A sectioned list whose header sticks and morphs as you scroll: the
/// floating pill always names the section you are in, with its letter
/// badge swapping as sections pass underneath. Tap a row to select it.
///
/// ```dart
/// StickySectionList(onSelected: (name) => debugPrint(name))
/// ```
class StickySectionList extends StatefulWidget {
  /// Creates a sticky-section list.
  const StickySectionList({super.key, this.color, this.onSelected});

  /// Recolours the list; null uses the active palette.
  final Color? color;

  /// Called with the tapped row's name.
  final ValueChanged<String>? onSelected;

  @override
  State<StickySectionList> createState() => _StickySectionListState();
}

class _StickySectionListState extends State<StickySectionList> {
  static const _sections = <String, List<String>>{
    'Morning': ['Route 4 · 7:10 AM', 'Route 7 · 7:25 AM', 'Route 9 · 7:40 AM'],
    'Afternoon': ['Route 4 · 3:30 PM', 'Route 7 · 3:45 PM', 'Route 9 · 4:00 PM'],
    'Evening': ['Club run · 5:15 PM', 'Sports run · 6:00 PM', 'Late run · 6:40 PM'],
  };
  // Fixed geometry so the sticky header can track the section exactly.
  static const _headerH = 40.0;
  static const _rowH = 54.0;
  static const _sectionH = _headerH + _rowH * 3 + 10;

  final ScrollController _scroll = ScrollController();
  int _section = 0;
  String? _selected;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final index =
        (_scroll.offset / _sectionH).floor().clamp(0, _sections.length - 1);
    if (index != _section) {
      SpringHaptics.selection();
      setState(() => _section = index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final names = _sections.keys.toList();
    return springCustomize(
      color: widget.color,
      child: Builder(
        builder: (context) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: Container(
                height: 262,
                decoration: BoxDecoration(
                  color: context.springSurface,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: context.springPrimary.withValues(alpha: 0.20),
                  ),
                ),
                child: Stack(
                  children: [
                    ListView(
                      controller: _scroll,
                      physics: const ClampingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(14, 58, 14, 14),
                      children: [
                        for (final name in names) ...[
                          SizedBox(
                            height: _headerH,
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Semantics(
                                header: true,
                                child: Text(
                                  name.toUpperCase(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.6,
                                    color: context.springMutedIcon,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          for (final row in _sections[name]!)
                            _row(context, row),
                          const SizedBox(height: 10),
                        ],
                      ],
                    ),
                    Positioned(
                      left: 12,
                      right: 12,
                      top: 10,
                      // The sticky pill duplicates the section
                      // headers in the list; announce those only.
                      child: SpringDecorative(
                        child: GlassBox(
                        radius: 999,
                        padding: const EdgeInsets.fromLTRB(8, 7, 16, 7),
                        child: Row(
                          children: [
                            AnimatedSwitcher(
                              duration: _navDuration(context, const Duration(milliseconds: 340)),
                              switchInCurve: Curves.easeOutBack,
                              transitionBuilder: (child, animation) =>
                                  ScaleTransition(
                                scale: animation,
                                child: FadeTransition(
                                  opacity: animation,
                                  child: child,
                                ),
                              ),
                              child: Container(
                                key: ValueKey<int>(_section),
                                width: 32,
                                height: 32,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: context.springFlood,
                                ),
                                child: Text(
                                  names[_section][0],
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 11),
                            Expanded(
                              child: AnimatedSwitcher(
                                duration: _navDuration(context, const Duration(milliseconds: 300)),
                                child: Align(
                                  key: ValueKey<String>(names[_section]),
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    '${names[_section]} runs',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w900,
                                      color: context.springInk,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                              for (var i = 0; i < names.length; i++)
                                AnimatedContainer(
                                  duration: _navDuration(
                                      context,
                                      const Duration(
                                          milliseconds: 320)),
                                  curve: Curves.easeOutBack,
                                  width: i == _section ? 20 : 7,
                                  height: 7,
                                  margin:
                                      const EdgeInsets.only(left: 5),
                                  decoration: BoxDecoration(
                                    borderRadius:
                                        BorderRadius.circular(999),
                                    gradient: i == _section
                                        ? context.springFlood
                                        : _flatGradient(
                                            context.springMutedIcon
                                                .withValues(
                                                    alpha: 0.35)),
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
            ),
            const SizedBox(height: 10),
            _NavStatus(
              _selected != null
                  ? 'Selected $_selected'
                  : 'Scroll — header sticks to ${names[_section]}',
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, String row) {
    final active = _selected == row;
    return _NavItemAccess(
      label: row,
      selected: active,
      vertical: true,
      onActivate: () {
        SpringHaptics.selection();
        setState(() => _selected = row);
        widget.onSelected?.call(row);
      },
      child: PressScale(
        onTap: () {
          setState(() => _selected = row);
          widget.onSelected?.call(row);
        },
      child: AnimatedContainer(
        duration: _navDuration(context, const Duration(milliseconds: 320)),
        height: _rowH - 8,
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(17),
          gradient: active
              ? context.springFlood
              : _flatGradient(context.springOpaqueCard),
          border: Border.all(
            color: context.springPrimary.withValues(alpha: 0.16),
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.directions_bus_rounded,
              size: 20,
              color: active ? Colors.white : context.springPrimary,
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                row,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: active ? Colors.white : context.springInk,
                ),
              ),
            ),
              AnimatedSwitcher(
                duration: _navDuration(
                    context, const Duration(milliseconds: 320)),
                switchInCurve: Curves.easeOutBack,
                transitionBuilder: (child, animation) =>
                    ScaleTransition(
                  scale: Tween<double>(begin: 0.55, end: 1)
                      .animate(animation),
                  child: child,
                ),
                child: Icon(
                  active
                      ? Icons.check_circle_rounded
                      : Icons.chevron_right_rounded,
                  key: ValueKey<bool>(active),
                  size: 20,
                  color: active ? Colors.white : context.springMutedIcon,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A multi-select list: tap rows to check them with a spring pop, use
/// Select all / Clear, and a batch action bar grows in only while
/// something is selected (no reserved empty space).
///
/// ```dart
/// MultiSelectList(onChanged: (picked) => debugPrint('$picked'))
/// ```
class MultiSelectList extends StatefulWidget {
  /// Creates a multi-select list.
  const MultiSelectList({super.key, this.color, this.onChanged});

  /// Recolours the list; null uses the active palette.
  final Color? color;

  /// Called with the selected row labels after every change.
  final ValueChanged<List<String>>? onChanged;

  @override
  State<MultiSelectList> createState() => _MultiSelectListState();
}

class _MultiSelectListState extends State<MultiSelectList> {
  static const _rows = <(String, String, IconData)>[
    ('Morning Route 4', '12 students · 7:10 AM', Icons.route_rounded),
    ('Morning Route 7', '9 students · 7:25 AM', Icons.route_rounded),
    ('Afternoon Route 4', '12 students · 3:30 PM', Icons.wb_sunny_rounded),
    ('Club run', '6 students · 5:15 PM', Icons.sports_soccer_rounded),
    ('Sports run', '8 students · 6:00 PM', Icons.emoji_events_rounded),
  ];

  final Set<int> _picked = {0};
  String? _batch;

  void _emit() => widget.onChanged?.call([
        for (final i in _picked.toList()..sort()) _rows[i].$1,
      ]);

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(
        builder: (context) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GlassBox(
              radius: 28,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${_picked.length} of ${_rows.length} selected',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w900,
                            color: context.springInk,
                          ),
                        ),
                      ),
                      _NavItemAccess(
                        label: _picked.length == _rows.length
                            ? 'Clear all'
                            : 'Select all',
                        onActivate: () {
                          SpringHaptics.selection();
                          setState(() {
                            _batch = null;
                            if (_picked.length == _rows.length) {
                              _picked.clear();
                            } else {
                              _picked.addAll(
                                List.generate(_rows.length, (i) => i),
                              );
                            }
                          });
                          _emit();
                        },
                        child: PressScale(
                          onTap: () {
                            setState(() {
                              _batch = null;
                              if (_picked.length == _rows.length) {
                                _picked.clear();
                              } else {
                                _picked.addAll(
                                  List.generate(_rows.length, (i) => i),
                                );
                              }
                            });
                            _emit();
                          },
                          child: Text(
                            _picked.length == _rows.length
                                ? 'Clear all'
                                : 'Select all',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              color: context.springPrimary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  for (var i = 0; i < _rows.length; i++) _row(context, i),
                  AnimatedSize(
                    duration: _navDuration(context, const Duration(milliseconds: 440)),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.topCenter,
                    child: _picked.isEmpty
                        ? const SizedBox(width: double.infinity)
                        : Padding(
                            padding: const EdgeInsets.only(top: 4, bottom: 8),
                            child: Row(
                              children: [
                                Expanded(
                                  child: _batchButton(
                                    context,
                                    Icons.archive_rounded,
                                    'Archive ${_picked.length}',
                                    () => setState(() {
                                      _batch =
                                          'Archived ${_picked.length} run${_picked.length == 1 ? '' : 's'}';
                                      _picked.clear();
                                    }),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _batchButton(
                                    context,
                                    Icons.share_rounded,
                                    'Share ${_picked.length}',
                                    () => setState(() {
                                      _batch =
                                          'Share sheet ready for ${_picked.length} run${_picked.length == 1 ? '' : 's'}';
                                    }),
                                    primary: true,
                                  ),
                                ),
                              ],
                            ),
                          ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            _NavStatus(
              _batch ??
                  (_picked.isEmpty
                      ? 'Tap rows to select them'
                      : '${_picked.length} selected — batch bar is open'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _batchButton(
    BuildContext context,
    IconData icon,
    String label,
    VoidCallback onTap, {
    bool primary = false,
  }) {
    return _NavItemAccess(
      label: label,
      onActivate: () {
        SpringHaptics.selection();
        onTap();
        _emit();
      },
      child: PressScale(
        onTap: () {
          onTap();
          _emit();
        },
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          // Share is the filled primary action; Archive is a flat
          // outlined secondary — the two no longer look identical.
          gradient: primary
              ? context.springFlood
              : _flatGradient(context.springSurface),
          border: Border.all(
            color: context.springPrimary.withValues(alpha: 0.35),
          ),
          boxShadow: primary
              ? [
                  BoxShadow(
                    color: context.springDeep.withValues(alpha: 0.30),
                    blurRadius: 14,
                    offset: const Offset(0, 7),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                color: primary ? Colors.white : context.springPrimary,
                size: 19),
            const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color:
                        primary ? Colors.white : context.springPrimary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(BuildContext context, int i) {
    final row = _rows[i];
    final active = _picked.contains(i);
    void toggle() {
      setState(() {
        _batch = null;
        if (active) {
          _picked.remove(i);
        } else {
          _picked.add(i);
        }
      });
      _emit();
    }

    return _NavItemAccess(
      label: '${row.$1}, ${row.$2}',
      checked: active,
      vertical: true,
      onActivate: () {
        SpringHaptics.selection();
        toggle();
      },
      onNext: () {},
      onPrevious: () {},
      canNext: i < _rows.length - 1,
      canPrevious: i > 0,
      child: PressScale(
        onTap: toggle,
      child: AnimatedContainer(
        duration: _navDuration(context, const Duration(milliseconds: 340)),
        curve: Curves.easeOutCubic,
        margin: const EdgeInsets.only(bottom: 9),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: active
              ? context.springPrimary.withValues(alpha: 0.13)
              : context.springSurface,
          border: Border.all(
            color: context.springPrimary.withValues(alpha: active ? 0.45 : 0.14),
            width: active ? 1.6 : 1,
          ),
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: _navDuration(context, const Duration(milliseconds: 340)),
              curve: Curves.easeOutBack,
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(active ? 10 : 14),
                gradient: active
                    ? context.springFlood
                    : _flatGradient(context.springSurface),
                border: Border.all(
                  color: active
                      ? Colors.transparent
                      : context.springMutedIcon.withValues(alpha: 0.55),
                  width: 2,
                ),
              ),
              child: AnimatedScale(
                scale: active ? 1 : 0.55,
                duration: _navDuration(context, const Duration(milliseconds: 340)),
                curve: Curves.easeOutBack,
                child: AnimatedOpacity(
                  opacity: active ? 1 : 0.3,
                  duration: _navDuration(context, const Duration(milliseconds: 240)),
                  child: Icon(
                    Icons.check_rounded,
                    color: active
                        ? Colors.white
                        : context.springMutedIcon,
                    size: 18,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Icon(row.$3, size: 21, color: context.springPrimary),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    row.$1,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: context.springInk,
                    ),
                  ),
                  const SizedBox(height: 2),
                    Text(
                      row.$2,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: context.springSubInk,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

