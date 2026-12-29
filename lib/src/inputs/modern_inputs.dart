import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/glass.dart';
import '../core/spring_accessibility.dart';
import '../core/spring_haptics.dart';
import '../core/spring_motion.dart';
import '../theme/spring_palettes.dart';

// ---------------------------------------------------------------------------
// Accessibility + quality helpers (private; public APIs unchanged).
//
// [_springA11y] gives a tappable surface a button role, label and
// selected / checked / toggled / disabled state with keyboard
// activation: [SpringFocusable] supplies the labelled button node,
// focus ring and Enter/Space/arrow handling, and the outer [Semantics]
// merges the state into that node. [touchTarget] enforces the 48px
// minimum through [SpringTouchTarget] without resizing the painted
// control. [_SpringAdjustable] is the slider-style variant for
// steppers, sliders and ratings: arrow keys adjust, and the semantics
// carry the value plus its increased/decreased neighbours.
// ---------------------------------------------------------------------------

/// True when the active motion quality asks for cheaper rendering
/// (fewer particles, softer blur) without changing visual identity.
bool _isLite(BuildContext context) =>
    context.springQuality == SpringMotionQuality.lite;

/// True when the user asked for reduced motion (system setting or
/// the ambient [SpringMotionTheme]).
bool _reduceMotion(BuildContext context) =>
    context.springMotion.shouldReduceMotion(context);

/// Scales a designed duration through the active motion theme, so
/// reduced-motion and duration-scale preferences reach the widget.
Duration _motionDuration(BuildContext context, Duration base) =>
    context.springMotion.durationFor(base);

Widget _springA11y({
  required String label,
  required Widget child,
  VoidCallback? onActivate,
  VoidCallback? onIncrease,
  VoidCallback? onDecrease,
  bool? selected,
  bool? checked,
  bool? toggled,
  bool? expanded,
  bool inMutuallyExclusiveGroup = false,
  bool enabled = true,
  String? value,
  String? hint,
  bool touchTarget = false,
}) {
  return Semantics(
    selected: selected,
    checked: checked,
    toggled: toggled,
    expanded: expanded,
    inMutuallyExclusiveGroup: inMutuallyExclusiveGroup,
    value: value,
    hint: hint,
    child: SpringFocusable(
      label: label,
      enabled: enabled,
      onActivate: enabled ? onActivate : null,
      onIncrease: enabled ? onIncrease : null,
      onDecrease: enabled ? onDecrease : null,
      child: touchTarget ? SpringTouchTarget(child: child) : child,
    ),
  );
}

/// Adjustable (slider-style) semantics for drag/step controls, so
/// screen-reader and keyboard users can change the value without
/// dragging. A null increase/decrease callback announces that end
/// of the range as reached.
class _SpringAdjustable extends StatelessWidget {
  const _SpringAdjustable({
    required this.label,
    required this.value,
    required this.increasedValue,
    required this.decreasedValue,
    required this.onIncrease,
    required this.onDecrease,
    required this.child,
    this.enabled = true,
    this.hint,
    this.touchTarget = false,
  });

  final String label;
  final String value;
  final String increasedValue;
  final String decreasedValue;
  final VoidCallback? onIncrease;
  final VoidCallback? onDecrease;
  final Widget child;
  final bool enabled;
  final String? hint;
  final bool touchTarget;

  @override
  Widget build(BuildContext context) {
    final active = enabled && (onIncrease != null || onDecrease != null);
    return Semantics(
      slider: true,
      value: value,
      increasedValue: increasedValue,
      decreasedValue: decreasedValue,
      hint: hint,
      child: SpringFocusable(
        label: label,
        enabled: active,
        onActivate: active ? onIncrease : null,
        onIncrease: active ? onIncrease : null,
        onDecrease: active ? onDecrease : null,
        child: touchTarget ? SpringTouchTarget(child: child) : child,
      ),
    );
  }
}

/// Modern premium input styles — every style has its own layout, shape and
/// mechanic (no shared shell): floating chip, neon terminal, editorial
/// underline, expanding search orb, vault dial, OTP circles, PIN keys,
/// giant amount, morphing country code, tag bubbles, chat pill, envelope,
/// arc counter, fanned dropdown, tilting card, address suggestions, voice orb and
/// spectrum colour bar.
enum SpringInputStyle {
  floatingGlass, neonBorder, underlineMorph, searchExpand, passwordVault,
  otpMorph, pinPad, amountRoll, phoneCountry, tagCloud, chatGlass,
  emailVerify, counterRing, dropdownGlass, cardField, addressSuggest,
  voiceWave, colorSwatch,
  floatingLabelGlass, underlineGrow, glowBorder, liveValidation,
  passwordReveal, charCounterPink, dateMask, stepperGlass,
}

/// A modern animated input. Palette-aware, both themes, optional [color]
/// override for this widget only. Typing, tapping and selecting all give
/// immediate visible feedback; expanding styles reserve no empty space.
class SpringModernInput extends StatefulWidget {
  const SpringModernInput({
    super.key,
    required this.style,
    this.label = 'Email',
    this.hint = 'you@example.com',
    this.color,
    this.onChanged,
    this.onSubmitted,
  });
  final SpringInputStyle style;
  final String label;
  final String hint;
  final Color? color;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  @override
  State<SpringModernInput> createState() => _SpringModernInputState();
}

class _SpringModernInputState extends State<SpringModernInput>
    with SingleTickerProviderStateMixin {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  late final AnimationController _pulse = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1600))
    ..repeat(reverse: true);
  bool _obscure = true;
  bool _open = false;
  bool _listening = false;
  int _selected = 0;
  double _tapFraction = 0.5;
  int _stepValue = 2;
  OverlayEntry? _doneBar;

  /// Numeric/phone keyboards on iOS have no return key, so a Done bar is
  /// floated above the keyboard while one of those fields is focused.
  bool get _numericKeyboard => const {
        SpringInputStyle.otpMorph,
        SpringInputStyle.amountRoll,
        SpringInputStyle.phoneCountry,
        SpringInputStyle.cardField,
        SpringInputStyle.dateMask,
      }.contains(widget.style);

  void _syncDoneBar() {
    if (!mounted) return;
    if (_focus.hasFocus && _numericKeyboard) {
      if (_doneBar != null) return;
      final entry = OverlayEntry(builder: (context) {
        final inset = MediaQuery.viewInsetsOf(context).bottom;
        final dark = Theme.of(context).brightness == Brightness.dark;
        return Positioned(
          left: 0, right: 0, bottom: inset,
          child: Material(
            color: dark ? const Color(0xFF1C1C1E) : const Color(0xFFF2F2F7),
            child: Container(
              height: 46,
              decoration: BoxDecoration(
                border: Border(top: BorderSide(
                    color: dark ? Colors.white12 : Colors.black12)),
              ),
              child: Row(children: [
                const Spacer(),
                TextButton(
                  onPressed: () => _focus.unfocus(),
                  child: Text('Done',
                      style: TextStyle(
                          color: context.springPrimary,
                          fontSize: 16, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 8),
              ]),
            ),
          ),
        );
      });
      _doneBar = entry;
      Overlay.of(context).insert(entry);
    } else {
      _doneBar?.remove();
      _doneBar = null;
    }
  }
  final List<String> _tags = ['Flutter', 'Design', 'Premium'];
  static const _options = ['Personal', 'Work', 'Travel', 'Family'];
  static const _places = [
    'MG Road, Bengaluru',
    'Marine Drive, Mumbai',
    'Connaught Place, Delhi',
    'Hitech City, Hyderabad',
  ];
  static const _swatches = [
    Color(0xFF4584F7), Color(0xFF8B5CF6), Color(0xFFEC4899),
    Color(0xFFF59E0B), Color(0xFF10B981), Color(0xFF06B6D4),
  ];

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (mounted) setState(() {});
      _syncDoneBar();
    });
    _controller.addListener(() { if (mounted) setState(() {}); });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The pulse drives decorative glow/voice loops only.
    if (_reduceMotion(context)) {
      _pulse.stop();
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _doneBar?.remove();
    _doneBar = null;
    _pulse.dispose();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _changed(String v) => widget.onChanged?.call(v);
  bool get _focused => _focus.hasFocus;
  bool get _validEmail =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(_controller.text.trim());
  int get _strength {
    final t = _controller.text;
    var s = 0;
    if (t.length >= 6) s++;
    if (t.length >= 10) s++;
    if (RegExp(r'[0-9]').hasMatch(t)) s++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(t)) s++;
    return s;
  }

  Widget _field(BuildContext context, {
    String? hint, bool obscure = false, TextInputType? keyboard,
    int maxLines = 1, int? maxLength, ValueChanged<String>? onChanged,
    double fontSize = 16, Color? textColor, TextAlign align = TextAlign.start,
    FontWeight weight = FontWeight.w600, String? fontFamily,
    String? semanticsLabel,
  }) {
    return Semantics(
      label: semanticsLabel ??
          ((hint != null && hint.isNotEmpty) ? hint : widget.label),
      child: TextField(
      controller: _controller,
      focusNode: _focus,
      obscureText: obscure,
      keyboardType: keyboard,
      maxLines: maxLines,
      maxLength: maxLength,
      textAlign: align,
      onChanged: onChanged ?? _changed,
      onSubmitted: widget.onSubmitted,
      style: TextStyle(
          color: textColor ?? context.springInk,
          fontSize: fontSize, fontWeight: weight, fontFamily: fontFamily),
      cursorColor: context.springPrimary,
      decoration: InputDecoration(
        isDense: true,
        counterText: '',
        border: InputBorder.none,
        hintText: hint ?? widget.hint,
        hintStyle: TextStyle(
            color: (textColor ?? context.springSubInk).withValues(alpha: 0.55),
            fontSize: fontSize, fontWeight: weight, fontFamily: fontFamily),
        contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
      ),
      ),
    );
  }

  Widget _gradCircle(BuildContext context, IconData icon, {double size = 42}) {
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(gradient: context.springFlood, shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: context.springPrimary.withValues(alpha: 0.4),
              blurRadius: 16, offset: const Offset(0, 6))]),
      child: SpringDecorative(
        child: Icon(icon, color: Colors.white, size: size * 0.48),
      ),
    );
  }


  Widget _glassShell(BuildContext context, Widget child,
      {double radius = 22, Color? border, double glow = 0}) {
    // Exact package glass (blur 24, shine border, radial glow);
    // only the focus rim/glow state is layered on top.
    return AnimatedContainer(
      duration: _motionDuration(
        context,
        const Duration(milliseconds: 420),
      ),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: (border ?? context.springPrimary).withValues(alpha: glow),
            blurRadius: 30,
            spreadRadius: 2,
          ),
        ],
      ),
      child: GlassBox(
        radius: radius,
        borderColor: border,
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(color: widget.color, child: Builder(builder: (context) {
      switch (widget.style) {
        // 01 — gradient pill, label chip floats above the rim.
        case SpringInputStyle.floatingGlass:
          final up = _focused || _controller.text.isNotEmpty;
          return Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Stack(clipBehavior: Clip.none, children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic,
                padding: const EdgeInsets.fromLTRB(8, 6, 18, 6),
                decoration: BoxDecoration(
                  color: context.springOpaqueCard,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                      color: up ? context.springPrimary : context.springSubInk.withValues(alpha: 0.25),
                      width: up ? 1.8 : 1),
                  boxShadow: [BoxShadow(
                      color: context.springPrimary.withValues(alpha: up ? 0.3 : 0.08),
                      blurRadius: 24, offset: const Offset(0, 10))],
                ),
                child: Row(children: [
                  _gradCircle(context, Icons.mail_rounded),
                  const SizedBox(width: 12),
                  Expanded(child: _field(context, hint: up ? widget.hint : '')),
                ]),
              ),
              AnimatedPositioned(
                duration: const Duration(milliseconds: 350), curve: Curves.easeOutBack,
                left: 62, top: up ? -12 : 21,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  padding: EdgeInsets.symmetric(horizontal: up ? 10 : 0, vertical: up ? 3 : 0),
                  decoration: BoxDecoration(
                      gradient: up ? context.springFlood : null,
                      borderRadius: BorderRadius.circular(99)),
                  child: Text(up ? widget.label.toUpperCase() : widget.label,
                      style: TextStyle(
                          color: up ? Colors.white : context.springSubInk,
                          fontSize: up ? 10 : 15, fontWeight: FontWeight.w900,
                          letterSpacing: up ? 1.4 : 0)),
                ),
              ),
            ]),
          );
        // 02 — dark neon terminal with prompt and flowing border.
        case SpringInputStyle.neonBorder:
          return AnimatedBuilder(animation: _pulse, builder: (context, child) {
            final t = _pulse.value;
            return Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: LinearGradient(
                    colors: [context.springPrimary, context.springAccent, context.springDeep, context.springPrimary],
                    begin: Alignment(-1 + t * 2, -1), end: Alignment(1, 1 - t * 2)),
                boxShadow: [BoxShadow(color: context.springPrimary.withValues(alpha: _focused ? 0.55 : 0.25), blurRadius: 28)],
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(color: const Color(0xFF070B16), borderRadius: BorderRadius.circular(12)),
                child: Row(children: [
                  Text('>_', style: TextStyle(color: context.springAccent, fontFamily: 'monospace',
                      fontSize: 18, fontWeight: FontWeight.w900)),
                  const SizedBox(width: 12),
                  Expanded(child: _field(context, hint: 'type_here', textColor: Colors.white,
                      fontFamily: 'monospace', fontSize: 17)),
                  AnimatedOpacity(duration: const Duration(milliseconds: 200),
                      opacity: _focused ? (t > 0.5 ? 1 : 0.15) : 0.4,
                      child: Container(width: 9, height: 20, color: context.springAccent)),
                ]),
              ),
            );
          });
        // 03 — editorial: huge text, travelling dot on a morphing line.
        case SpringInputStyle.underlineMorph:
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(width: 26, height: 4, decoration: BoxDecoration(
                  gradient: context.springFlood, borderRadius: BorderRadius.circular(99))),
              const SizedBox(width: 8),
              Text(widget.label.toUpperCase(), style: TextStyle(color: context.springPrimary,
                  fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 2.2)),
            ]),
            _field(context, hint: 'Your name', fontSize: 28, weight: FontWeight.w900),
            LayoutBuilder(builder: (context, c) => Stack(clipBehavior: Clip.none, children: [
              Container(height: 2, color: context.springSubInk.withValues(alpha: 0.18)),
              AnimatedContainer(duration: const Duration(milliseconds: 550), curve: Curves.easeOutCubic,
                  height: 4, width: _focused || _controller.text.isNotEmpty ? c.maxWidth : 56,
                  decoration: BoxDecoration(gradient: context.springFlood, borderRadius: BorderRadius.circular(99))),
              AnimatedPositioned(duration: const Duration(milliseconds: 550), curve: Curves.easeOutCubic,
                  left: (_focused || _controller.text.isNotEmpty ? c.maxWidth : 56) - 7, top: -4,
                  child: Container(width: 12, height: 12, decoration: BoxDecoration(
                      gradient: context.springFlood, shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2)))),
            ])),
          ]);
        // 04 — search orb expands into a bar, suggestion rows unfold.
        case SpringInputStyle.searchExpand:
          final wide = _open || _focused || _controller.text.isNotEmpty;
          return Column(children: [
            Align(
              alignment: Alignment.centerLeft,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 520), curve: Curves.easeOutCubic,
                width: wide ? double.infinity : 64, height: 64,
                decoration: BoxDecoration(
                  color: context.springOpaqueCard, borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: context.springPrimary.withValues(alpha: wide ? 0.7 : 0.25), width: 1.6),
                  boxShadow: [BoxShadow(color: context.springPrimary.withValues(alpha: 0.22), blurRadius: 22, offset: const Offset(0, 8))],
                ),
                child: Row(children: [
                  _springA11y(
                    label: 'Open search',
                    onActivate: () {
                      setState(() => _open = true);
                      _focus.requestFocus();
                    },
                    touchTarget: true,
                    child: GestureDetector(
                      onTap: () {
                        setState(() => _open = true);
                        _focus.requestFocus();
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(9),
                        child: _gradCircle(
                          context,
                          Icons.search_rounded,
                          size: 46,
                        ),
                      ),
                    ),
                  ),
                  if (wide) Expanded(child: _field(context, hint: 'Search widgets…', fontSize: 17)),
                  if (wide)
                    IconButton(
                        tooltip: _open
                            ? 'Hide suggestions'
                            : 'Show suggestions',
                        onPressed: () { setState(() => _open = !_open); },
                        icon: AnimatedRotation(turns: _open ? 0.125 : 0,
                            duration: const Duration(milliseconds: 320),
                            child: Icon(Icons.tune_rounded, color: context.springPrimary))),
                ]),
              ),
            ),
            AnimatedSize(duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic,
              child: _open
                  ? Padding(padding: const EdgeInsets.only(top: 10), child: Column(children: [
                      for (final s in ['Liquid glass', 'Premium animation', 'Spring physics'])
                        _springA11y(
                          label: 'Search suggestion, $s',
                          selected: _controller.text == s,
                          onActivate: () {
                            _controller.text = s;
                            _changed(s);
                          },
                          touchTarget: true,
                          child: GestureDetector(
                          onTap: () { _controller.text = s; _changed(s); },
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                            decoration: BoxDecoration(color: context.springSurface,
                                borderRadius: BorderRadius.circular(16)),
                            child: Row(children: [
                              Icon(Icons.trending_up_rounded, color: context.springPrimary, size: 19),
                              const SizedBox(width: 12),
                              Expanded(child: Text(s, style: TextStyle(color: context.springInk, fontWeight: FontWeight.w800))),
                              Icon(Icons.north_west_rounded, color: context.springMutedIcon, size: 16),
                            ]),
                          ),
                          ),
                        ),
                    ]))
                  : const SizedBox(width: double.infinity)),
          ]);
        // 05 — vault: dark safe panel, dial ring rotates with strength.
        case SpringInputStyle.passwordVault:
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF10182B), borderRadius: BorderRadius.circular(26),
              border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: 26, offset: const Offset(0, 12))],
            ),
            child: Row(children: [
              SizedBox(width: 74, height: 74, child: Stack(alignment: Alignment.center, children: [
                SpringDecorative(
                  child: RepaintBoundary(
                    child: AnimatedRotation(
                      turns: _strength / 8,
                      duration: _motionDuration(
                        context,
                        const Duration(milliseconds: 600),
                      ),
                      curve: Curves.easeOutBack,
                      child: CustomPaint(
                        size: const Size(74, 74),
                        painter: _DialPainter(
                          _strength / 4,
                          context.springPrimary,
                          context.springAccent,
                        ),
                      ),
                    ),
                  ),
                ),
                Icon(_strength == 4 ? Icons.lock_rounded : Icons.lock_open_rounded,
                    color: Colors.white, size: 24),
              ])),
              const SizedBox(width: 16),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(['WEAK', 'FAIR', 'GOOD', 'STRONG', 'VAULT SECURE'][_strength],
                    style: TextStyle(color: context.springAccent, fontSize: 11,
                        fontWeight: FontWeight.w900, letterSpacing: 1.8)),
                Row(children: [
                  Expanded(child: _field(context, hint: 'Create password',
                      obscure: _obscure, textColor: Colors.white, fontSize: 17)),
                  IconButton(
                      tooltip: _obscure ? 'Show password' : 'Hide password',
                      onPressed: () => setState(() => _obscure = !_obscure),
                      icon: AnimatedSwitcher(duration: const Duration(milliseconds: 280),
                          transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                          child: Icon(_obscure ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                              key: ValueKey(_obscure), color: Colors.white70))),
                ]),
                Row(children: [
                  for (var i = 0; i < 4; i++)
                    Expanded(child: AnimatedContainer(
                      duration: const Duration(milliseconds: 380), height: 5,
                      margin: EdgeInsets.only(right: i == 3 ? 0 : 6),
                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(99),
                          gradient: i < _strength ? context.springFlood : null,
                          color: i < _strength ? null : Colors.white.withValues(alpha: 0.14)),
                    )),
                ]),
              ])),
            ]),
          );
        // 06 — OTP circles pop up, then merge into a verified pill.
        case SpringInputStyle.otpMorph:
          final code = _controller.text;
          final done = code.length >= 6;
          return Column(children: [
            GestureDetector(
              onTap: () => _focus.requestFocus(),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 500), curve: Curves.easeOutCubic,
                padding: EdgeInsets.symmetric(horizontal: done ? 22 : 6, vertical: 10),
                decoration: BoxDecoration(
                  gradient: done ? context.springFlood : null,
                  color: done ? null : Colors.transparent,
                  borderRadius: BorderRadius.circular(99),
                  boxShadow: done
                      ? [BoxShadow(color: context.springPrimary.withValues(alpha: 0.4), blurRadius: 24, offset: const Offset(0, 8))]
                      : const [],
                ),
                child: SpringDecorative(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
                  for (var i = 0; i < 6; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 340), curve: Curves.easeOutBack,
                      width: done ? 26 : 46, height: 52,
                      margin: EdgeInsets.symmetric(horizontal: done ? 1 : 4),
                      transform: Matrix4.translationValues(0, i < code.length && !done ? -6 : 0, 0),
                      decoration: BoxDecoration(
                        color: done ? Colors.transparent : context.springOpaqueCard,
                        shape: BoxShape.circle,
                        border: done ? null : Border.all(
                            color: i == code.length ? context.springPrimary
                                : context.springSubInk.withValues(alpha: 0.3),
                            width: i == code.length ? 2.4 : 1.2),
                      ),
                      alignment: Alignment.center,
                      child: Text(i < code.length ? code[i] : '·',
                          style: TextStyle(color: done ? Colors.white : context.springInk,
                              fontSize: 21, fontWeight: FontWeight.w900)),
                    ),
                  AnimatedSize(duration: const Duration(milliseconds: 400), curve: Curves.easeOutBack,
                      child: done
                          ? const Padding(padding: EdgeInsets.only(left: 8),
                              child: Icon(Icons.verified_rounded, color: Colors.white, size: 26))
                          : const SizedBox()),
                    ]),
                  ),
                ),
              ),
            ),
            SizedBox(height: 1, child: Opacity(opacity: 0, child: _field(context,
                semanticsLabel: 'One-time code, 6 digits',
                keyboard: TextInputType.number, maxLength: 6,
                onChanged: (v) {
                  final d = v.replaceAll(RegExp(r'[^0-9]'), '');
                  if (d != v) _controller.text = d;
                  _changed(d);
                }))),
            Semantics(
              liveRegion: true,
              child: Text(
                done
                    ? 'Verified — welcome back'
                    : 'Tap the circles, type 6 digits',
                style: TextStyle(
                  color: done
                      ? context.springPrimary
                      : context.springSubInk,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ),
          ]);
        // 07 — PIN: glass keys, dots grow and connect.
        case SpringInputStyle.pinPad:
          final pin = _controller.text;
          return Column(children: [
            Semantics(
              label: '${pin.length} of 4 PIN digits entered',
              liveRegion: true,
              child: ExcludeSemantics(
                child: SizedBox(height: 34, child: Stack(alignment: Alignment.center, children: [
              AnimatedContainer(duration: const Duration(milliseconds: 400),
                  width: pin.isEmpty ? 0 : (pin.length - 1) * 44.0, height: 3,
                  decoration: BoxDecoration(gradient: context.springFlood, borderRadius: BorderRadius.circular(99))),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                for (var i = 0; i < 4; i++)
                  AnimatedContainer(duration: const Duration(milliseconds: 300), curve: Curves.easeOutBack,
                    width: i < pin.length ? 22 : 14, height: i < pin.length ? 22 : 14,
                    margin: const EdgeInsets.symmetric(horizontal: 11),
                    decoration: BoxDecoration(shape: BoxShape.circle,
                        gradient: i < pin.length ? context.springFlood : null,
                        color: i < pin.length ? null : context.springOpaqueCard,
                        border: Border.all(color: context.springPrimary.withValues(alpha: 0.5), width: 1.6)),
                    child: i < pin.length
                        ? const Icon(Icons.check_rounded, color: Colors.white, size: 13) : null),
              ]),
                ])),
              ),
            ),
            const SizedBox(height: 14),
            for (final row in const [['1','2','3'],['4','5','6'],['7','8','9'],['','0','⌫']])
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                for (final k in row)
                  Padding(
                    padding: const EdgeInsets.all(5),
                    child: k.isEmpty
                        ? const SpringDecorative(
                            child: SizedBox(width: 66, height: 56),
                          )
                        : _springA11y(
                            label: k == '⌫'
                                ? 'Delete digit'
                                : 'PIN digit $k',
                            onActivate: () {
                              SpringHaptics.selection();
                              var v = _controller.text;
                              if (k == '⌫') {
                                if (v.isNotEmpty) {
                                  v = v.substring(0, v.length - 1);
                                }
                              } else if (v.length < 4) {
                                v += k;
                              }
                              _controller.text = v;
                              _changed(v);
                            },
                            touchTarget: true,
                            child: GestureDetector(
                    onTap: k.isEmpty ? null : () {
                      SpringHaptics.selection();
                      var v = _controller.text;
                      if (k == '⌫') {
                        if (v.isNotEmpty) v = v.substring(0, v.length - 1);
                      } else if (v.length < 4) {
                        v += k;
                      }
                      _controller.text = v;
                      _changed(v);
                    },
                    child: AnimatedContainer(duration: const Duration(milliseconds: 220),
                      width: 66, height: 56, alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: k.isEmpty ? Colors.transparent : context.springOpaqueCard,
                        borderRadius: BorderRadius.circular(20),
                        border: k.isEmpty ? null : Border.all(color: context.springSubInk.withValues(alpha: 0.18)),
                        boxShadow: k.isEmpty ? const [] : [BoxShadow(
                            color: Colors.black.withValues(alpha: context.springIsDark ? 0.3 : 0.07),
                            blurRadius: 12, offset: const Offset(0, 5))],
                      ),
                      child: Text(k, style: TextStyle(color: context.springInk, fontSize: 21, fontWeight: FontWeight.w800))),
                            ),
                          ),
                  ),
              ]),
          ]);
        // 08 — giant centred amount, step pills on both sides.
        case SpringInputStyle.amountRoll:
          final amount = int.tryParse(_controller.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
          Widget step(IconData icon, int delta) => _springA11y(
                label: delta > 0
                    ? 'Increase amount by $delta'
                    : 'Decrease amount by ${-delta}',
                enabled: delta > 0 || amount > 0,
                value: '\$$amount',
                onActivate: () {
                  SpringHaptics.selection();
                  _controller.text = '${math.max(0, amount + delta)}';
                  _changed(_controller.text);
                },
                touchTarget: true,
                child: GestureDetector(
                onTap: () {
                  SpringHaptics.selection();
                  _controller.text = '${math.max(0, amount + delta)}';
                  _changed(_controller.text);
                },
                child: Container(width: 52, height: 52,
                    decoration: BoxDecoration(gradient: context.springFlood, shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: context.springPrimary.withValues(alpha: 0.35), blurRadius: 16, offset: const Offset(0, 6))]),
                    child: Icon(icon, color: Colors.white, size: 26)),
                ),
              );
          return Column(children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              step(Icons.remove_rounded, -50),
              const SizedBox(width: 14),
              SizedBox(width: 170, child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(r'$', style: TextStyle(color: context.springPrimary, fontSize: 34, fontWeight: FontWeight.w900)),
                Flexible(child: _field(context, hint: '0', semanticsLabel: 'Amount in dollars', keyboard: TextInputType.number,
                    fontSize: 44, weight: FontWeight.w900, align: TextAlign.center)),
              ])),
              const SizedBox(width: 14),
              step(Icons.add_rounded, 50),
              ]),
            ),
            const SizedBox(height: 10),
            Wrap(spacing: 8, children: [
              for (final v in [100, 250, 500, 1000])
                _springA11y(
                  label: 'Set amount to \$$v',
                  selected: amount == v,
                  onActivate: () {
                    _controller.text = '$v';
                    _changed('$v');
                  },
                  touchTarget: true,
                  child: GestureDetector(
                  onTap: () { _controller.text = '$v'; _changed('$v'); },
                  child: AnimatedContainer(duration: const Duration(milliseconds: 280),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                        gradient: amount == v ? context.springFlood : null,
                        color: amount == v ? null : context.springSurface,
                        borderRadius: BorderRadius.circular(99)),
                    child: Text('\$$v', style: TextStyle(
                        color: amount == v ? Colors.white : context.springInk, fontWeight: FontWeight.w900)),
                  ),
                  ),
                ),
            ]),
          ]);
        // 09 — country code morphs inside the field; glass selector unfolds.
        case SpringInputStyle.phoneCountry:
          const countries = [
            ('🇮🇳', '+91', 'India', '98765 43210'),
            ('🇺🇸', '+1', 'United States', '555 010 2030'),
            ('🇬🇧', '+44', 'United Kingdom', '07123 456789'),
            ('🇦🇪', '+971', 'UAE', '050 123 4567'),
          ];
          final country = countries[_selected];
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic,
              padding: const EdgeInsets.fromLTRB(8, 6, 16, 6),
              decoration: BoxDecoration(
                color: context.springOpaqueCard,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                    color: _focused || _open
                        ? context.springPrimary
                        : context.springSubInk.withValues(alpha: 0.22),
                    width: 1.6),
                boxShadow: [BoxShadow(
                    color: context.springPrimary.withValues(alpha: _focused || _open ? 0.28 : 0.06),
                    blurRadius: 24, offset: const Offset(0, 10))],
              ),
              child: Row(children: [
                _springA11y(
                  label: 'Country code, ${country.$3} ${country.$2}',
                  expanded: _open,
                  onActivate: () {
                    SpringHaptics.selection();
                    setState(() => _open = !_open);
                  },
                  touchTarget: true,
                  child: GestureDetector(
                  onTap: () {
                    SpringHaptics.selection();
                    setState(() => _open = !_open);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    decoration: BoxDecoration(
                        gradient: context.springFlood,
                        borderRadius: BorderRadius.circular(18)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 380),
                        transitionBuilder: (c, a) => SlideTransition(
                            position: Tween(begin: const Offset(0, 0.7), end: Offset.zero)
                                .animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
                            child: FadeTransition(opacity: a, child: c)),
                        child: Text('${country.$1} ${country.$2}',
                            key: ValueKey(_selected),
                            style: const TextStyle(color: Colors.white,
                                fontWeight: FontWeight.w900, fontSize: 15)),
                      ),
                      const SizedBox(width: 4),
                      AnimatedRotation(
                        turns: _open ? 0.5 : 0,
                        duration: const Duration(milliseconds: 380),
                        curve: Curves.easeOutCubic,
                        child: const Icon(Icons.keyboard_arrow_down_rounded,
                            color: Colors.white, size: 19),
                      ),
                    ]),
                  ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: _field(context, hint: country.$4,
                    keyboard: TextInputType.phone, fontSize: 18)),
                AnimatedScale(
                  scale: _controller.text.replaceAll(RegExp(r'[^0-9]'), '').length >= 10 ? 1 : 0.6,
                  duration: const Duration(milliseconds: 360), curve: Curves.easeOutBack,
                  child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 300),
                      opacity: _controller.text.replaceAll(RegExp(r'[^0-9]'), '').length >= 10 ? 1 : 0.25,
                      child: Icon(Icons.check_circle_rounded, color: context.springPrimary)),
                ),
              ]),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 480), curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: _open
                  ? Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: _glassShell(context, Padding(
                        padding: const EdgeInsets.all(8),
                        child: Column(children: [
                          for (var i = 0; i < countries.length; i++)
                            TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0, end: 1),
                              duration: Duration(milliseconds: 300 + i * 80),
                              curve: Curves.easeOutCubic,
                              builder: (context, t, child) => Transform.translate(
                                  offset: Offset((1 - t) * -26, 0),
                                  child: Opacity(opacity: t.clamp(0, 1), child: child)),
                              child: _springA11y(
                                label:
                                    '${countries[i].$3}, ${countries[i].$2}',
                                selected: i == _selected,
                                inMutuallyExclusiveGroup: true,
                                onActivate: () {
                                  SpringHaptics.selection();
                                  setState(() {
                                    _selected = i;
                                    _open = false;
                                  });
                                  _changed(
                                    '${countries[i].$2} ${_controller.text}',
                                  );
                                },
                                touchTarget: true,
                                child: GestureDetector(
                                onTap: () {
                                  SpringHaptics.selection();
                                  setState(() { _selected = i; _open = false; });
                                  _changed('${countries[i].$2} ${_controller.text}');
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 320),
                                  curve: Curves.easeOutCubic,
                                  margin: const EdgeInsets.only(bottom: 6),
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                  decoration: BoxDecoration(
                                      gradient: i == _selected ? context.springFlood : null,
                                      color: i == _selected ? null : context.springSurface,
                                      borderRadius: BorderRadius.circular(16)),
                                  child: Row(children: [
                                    Text(countries[i].$1, style: const TextStyle(fontSize: 20)),
                                    const SizedBox(width: 12),
                                    Expanded(child: Text(countries[i].$3,
                                        style: TextStyle(
                                            color: i == _selected ? Colors.white : context.springInk,
                                            fontWeight: FontWeight.w800))),
                                    Text(countries[i].$2,
                                        style: TextStyle(
                                            color: i == _selected ? Colors.white : context.springSubInk,
                                            fontWeight: FontWeight.w900)),
                                    const SizedBox(width: 8),
                                    AnimatedScale(
                                      scale: i == _selected ? 1 : 0,
                                      duration: const Duration(milliseconds: 320),
                                      curve: Curves.easeOutBack,
                                      child: const Icon(Icons.check_circle_rounded,
                                          color: Colors.white, size: 20),
                                    ),
                                  ]),
                                ),
                                ),
                              ),
                            ),
                        ]),
                      ), radius: 22),
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ]);
        // 10 — tag bubbles of different sizes over a dashed input.
        case SpringInputStyle.tagCloud:
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(spacing: 9, runSpacing: 9, crossAxisAlignment: WrapCrossAlignment.center, children: [
              for (var i = 0; i < _tags.length; i++)
                _springA11y(
                  label: 'Remove tag ${_tags[i]}',
                  onActivate: () => setState(() => _tags.removeAt(i)),
                  touchTarget: true,
                  child: GestureDetector(
                  onTap: () => setState(() => _tags.removeAt(i)),
                  child: AnimatedContainer(duration: const Duration(milliseconds: 320), curve: Curves.easeOutBack,
                    padding: EdgeInsets.symmetric(horizontal: 14 + (i % 3) * 3, vertical: 9 + (i % 2) * 3),
                    decoration: BoxDecoration(
                        gradient: i.isEven ? context.springFlood : null,
                        color: i.isEven ? null : context.springSurface,
                        borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(99), topRight: const Radius.circular(99),
                            bottomRight: const Radius.circular(99),
                            bottomLeft: Radius.circular(i.isEven ? 6 : 99))),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Text(_tags[i], style: TextStyle(
                          color: i.isEven ? Colors.white : context.springInk,
                          fontWeight: FontWeight.w900, fontSize: 13 + (i % 3))),
                      const SizedBox(width: 6),
                      Icon(Icons.close_rounded, size: 14,
                          color: i.isEven ? Colors.white : context.springMutedIcon),
                    ]),
                  ),
                  ),
                ),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: context.springPrimary.withValues(alpha: 0.55), width: 1.4)),
                child: _field(context, hint: 'Add a tag…'),
              )),
              const SizedBox(width: 10),
              _springA11y(
                label: 'Add tag',
                onActivate: () {
                  final t = _controller.text.trim();
                  if (t.isNotEmpty) {
                    setState(() => _tags.add(t));
                    _controller.clear();
                    _changed(_tags.join(','));
                  }
                },
                touchTarget: true,
                child: GestureDetector(
                  onTap: () {
                    final t = _controller.text.trim();
                    if (t.isNotEmpty) {
                      setState(() => _tags.add(t));
                      _controller.clear();
                      _changed(_tags.join(','));
                    }
                  },
                  child: _gradCircle(context, Icons.add_rounded, size: 48),
                ),
              ),
            ]),
          ]);
        // 11 — clean glass chat pill; mic morphs into a flying send plane.
        case SpringInputStyle.chatGlass:
          final has = _controller.text.trim().isNotEmpty;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic,
            padding: const EdgeInsets.fromLTRB(18, 7, 7, 7),
            decoration: BoxDecoration(
              color: context.springOpaqueCard,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(
                  color: _focused
                      ? context.springPrimary
                      : context.springSubInk.withValues(alpha: 0.2),
                  width: 1.6),
              boxShadow: [BoxShadow(
                  color: context.springPrimary.withValues(alpha: _focused ? 0.3 : 0.07),
                  blurRadius: 24, offset: const Offset(0, 10))],
            ),
            child: Row(children: [
              AnimatedScale(
                scale: _focused ? 1.12 : 1,
                duration: const Duration(milliseconds: 360), curve: Curves.easeOutBack,
                child: Icon(Icons.emoji_emotions_rounded,
                    color: _focused ? context.springPrimary : context.springMutedIcon),
              ),
              const SizedBox(width: 8),
              Expanded(child: _field(context, hint: 'Message…', fontSize: 16)),
              _springA11y(
                label: has ? 'Send message' : 'Voice message',
                enabled: has,
                onActivate: has
                    ? () {
                        SpringHaptics.medium();
                        _changed(_controller.text.trim());
                        _controller.clear();
                      }
                    : null,
                touchTarget: true,
                child: GestureDetector(
                onTap: has
                    ? () {
                        SpringHaptics.medium();
                        _changed(_controller.text.trim());
                        _controller.clear();
                      }
                    : null,
                child: AnimatedContainer(
                    duration: const Duration(milliseconds: 380), curve: Curves.easeOutBack,
                    width: has ? 50 : 46, height: 46,
                    decoration: BoxDecoration(
                        gradient: context.springFlood,
                        borderRadius: BorderRadius.circular(99),
                        boxShadow: [BoxShadow(
                            color: context.springPrimary.withValues(alpha: has ? 0.45 : 0.2),
                            blurRadius: 18, offset: const Offset(0, 7))]),
                    child: AnimatedSwitcher(duration: const Duration(milliseconds: 320),
                        transitionBuilder: (c, a) => RotationTransition(
                            turns: Tween(begin: -0.35, end: 0.0).animate(a),
                            child: ScaleTransition(scale: a, child: c)),
                        child: Icon(has ? Icons.send_rounded : Icons.mic_rounded,
                            key: ValueKey(has), color: Colors.white, size: 21))),
                ),
              ),
            ]),
          );
        // 11 — premium envelope: detailed folds, 3D flap, letter, sparkles.
        case SpringInputStyle.emailVerify:
          final peek = _controller.text.contains('@') ? 0.35 : 0.0;
          return Column(children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic,
              padding: const EdgeInsets.fromLTRB(12, 8, 14, 8),
              decoration: BoxDecoration(
                color: context.springOpaqueCard, borderRadius: BorderRadius.circular(24),
                border: Border.all(
                    color: _validEmail
                        ? context.springPrimary
                        : context.springSubInk.withValues(alpha: 0.25),
                    width: 1.6),
                boxShadow: [BoxShadow(
                    color: context.springPrimary.withValues(alpha: _validEmail ? 0.32 : 0.06),
                    blurRadius: 24, offset: const Offset(0, 10))],
              ),
              child: Row(children: [
                SpringDecorative(
                  child: RepaintBoundary(
                    child: TweenAnimationBuilder<double>(
                  tween: Tween(end: _validEmail ? 1.0 : peek),
                  duration: _motionDuration(
                    context,
                    const Duration(milliseconds: 950),
                  ),
                  curve: Curves.easeOutCubic,
                  builder: (context, t, _) {
                    final flap = (t / 0.45).clamp(0.0, 1.0);
                    final letter = ((t - 0.32) / 0.68).clamp(0.0, 1.0);
                    final letterEase = Curves.easeOutBack.transform(letter);
                    final sparkle = ((t - 0.55) / 0.45).clamp(0.0, 1.0);
                    Widget flapLayer(bool front) => Positioned(
                          left: 6, right: 6, bottom: 22,
                          child: Opacity(
                            opacity: front ? (flap < 0.5 ? 1 : 0) : (flap < 0.5 ? 0 : 1),
                            child: Transform(
                              alignment: Alignment.topCenter,
                              transform: Matrix4.identity()
                                ..setEntry(3, 2, 0.004)
                                ..rotateX(-flap * math.pi * 0.92),
                              child: ClipPath(
                                clipper: _FlapClipper(),
                                child: Container(
                                  height: 19,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        context.springPrimary,
                                        context.springDeep,
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                    return SizedBox(
                      width: 64, height: 54,
                      child: Stack(clipBehavior: Clip.none, children: [
                        // soft floor shadow
                        Positioned(left: 10, right: 10, bottom: 1,
                            child: Container(height: 6,
                                decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.22),
                                    borderRadius: BorderRadius.circular(99)))),
                        flapLayer(false),
                        // letter with lines + check seal
                        Positioned(
                          left: 13, right: 13,
                          bottom: 10 + 17 * letterEase,
                          child: Transform.rotate(
                            angle: -0.06 * letter,
                            child: Container(
                              height: 30, padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(5),
                                  boxShadow: [BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.20),
                                      blurRadius: 7, offset: const Offset(0, 3))]),
                              child: Stack(children: [
                                Column(crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                  for (final w in [18.0, 24.0, 13.0])
                                    Container(width: w, height: 2.4,
                                        margin: const EdgeInsets.only(bottom: 3.4),
                                        decoration: BoxDecoration(
                                            color: context.springDeep
                                                .withValues(alpha: 0.28),
                                            borderRadius: BorderRadius.circular(99))),
                                ]),
                                Align(alignment: Alignment.bottomRight,
                                    child: Transform.scale(
                                      scale: letterEase.clamp(0.0, 1.15),
                                      child: Container(
                                        width: 15, height: 15,
                                        decoration: BoxDecoration(
                                            gradient: context.springFlood,
                                            shape: BoxShape.circle),
                                        child: const Icon(Icons.check_rounded,
                                            color: Colors.white, size: 10),
                                      ),
                                    )),
                              ]),
                            ),
                          ),
                        ),
                        // envelope body with fold lines
                        Positioned(left: 6, right: 6, bottom: 4,
                            child: Container(
                              height: 36,
                              decoration: BoxDecoration(
                                  gradient: context.springFlood,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                      color: Colors.white.withValues(alpha: 0.35))),
                              child: CustomPaint(
                                  painter: _EnvelopeFoldsPainter(
                                      Colors.white.withValues(alpha: 0.45))),
                            )),
                        flapLayer(true),
                        // wax seal on flap tip, fades as it opens
                        Positioned(left: 0, right: 0, bottom: 20,
                            child: Center(child: Opacity(
                              opacity: (1 - flap * 2).clamp(0.0, 1.0),
                              child: Container(
                                width: 11, height: 11,
                                decoration: BoxDecoration(
                                    color: context.springAccent,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                        color: Colors.white.withValues(alpha: 0.7),
                                        width: 1.2)),
                                child: const Icon(Icons.favorite_rounded,
                                    color: Colors.white, size: 6),
                              ),
                            ))),
                        // sparkle burst when valid
                        for (var i = 0; i < (_isLite(context) ? 3 : 6); i++)
                          Positioned(
                            left: 32 +
                                math.cos(i * (_isLite(context) ? 2.1 : 1.05)) *
                                    (16 + 14 * sparkle),
                            top: 14 +
                                math.sin(i * (_isLite(context) ? 2.1 : 1.05)) *
                                    (10 + 9 * sparkle),
                            child: Opacity(
                              opacity: math.sin(sparkle * math.pi).clamp(0.0, 1.0),
                              child: Transform.scale(
                                scale: 0.4 + 0.6 * math.sin(sparkle * math.pi),
                                child: Icon(Icons.auto_awesome_rounded,
                                    size: i.isEven ? 11 : 8,
                                    color: context.springAccent),
                              ),
                            ),
                          ),
                      ]),
                    );
                  },
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: _field(context, hint: widget.hint,
                    keyboard: TextInputType.emailAddress, fontSize: 16)),
                AnimatedSwitcher(duration: const Duration(milliseconds: 380),
                    transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                    child: _validEmail
                        ? Container(key: const ValueKey('ok'),
                            width: 28, height: 28,
                            decoration: BoxDecoration(
                                gradient: context.springFlood, shape: BoxShape.circle),
                            child: const Icon(Icons.check_rounded,
                                color: Colors.white, size: 17))
                        : Icon(Icons.mail_outline_rounded, key: const ValueKey('no'),
                            color: context.springMutedIcon, size: 24)),
              ]),
            ),
            const SizedBox(height: 8),
            AnimatedSwitcher(duration: const Duration(milliseconds: 320),
              child: Text(
                  _validEmail ? 'Looks perfect — ready to send' : 'Type a valid email to open the envelope',
                  key: ValueKey(_validEmail),
                  style: TextStyle(
                      color: _validEmail ? context.springPrimary : context.springSubInk,
                      fontWeight: FontWeight.w800, fontSize: 13))),
          ]);
        // 13 — arc gauge counter beside a borderless writing area.
        case SpringInputStyle.counterRing:
          final len = _controller.text.length;
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Semantics(
              label: '$len of 120 characters',
              child: ExcludeSemantics(
                child: SizedBox(width: 92, height: 92, child: Stack(alignment: Alignment.center, children: [
              TweenAnimationBuilder<double>(
                tween: Tween(end: len / 120),
                duration: _motionDuration(
                  context,
                  const Duration(milliseconds: 450),
                ),
                curve: Curves.easeOutCubic,
                builder: (context, t, _) => RepaintBoundary(
                  child: CustomPaint(
                    size: const Size(92, 92),
                    painter: _ArcPainter(
                      t,
                      context.springPrimary,
                      context.springAccent,
                      context.springSurface,
                    ),
                  ),
                ),
              ),
              Column(mainAxisSize: MainAxisSize.min, children: [
                Text('$len', style: TextStyle(color: context.springInk, fontSize: 22, fontWeight: FontWeight.w900)),
                Text('/ 120', style: TextStyle(color: context.springSubInk, fontSize: 11, fontWeight: FontWeight.w800)),
              ]),
                ])),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(color: context.springSurface, borderRadius: BorderRadius.circular(22)),
              child: _field(context, hint: 'Write something premium…', maxLines: 4, maxLength: 120),
            )),
          ]);
        // 14 — dropdown fans out as stacked rotated cards.
        case SpringInputStyle.dropdownGlass:
          return Column(children: [
            _springA11y(
              label: 'Category, ${_options[_selected]}',
              expanded: _open,
              onActivate: () {
                SpringHaptics.selection();
                setState(() => _open = !_open);
              },
              onIncrease: _selected < _options.length - 1
                  ? () {
                      setState(() => _selected++);
                      _changed(_options[_selected]);
                    }
                  : null,
              onDecrease: _selected > 0
                  ? () {
                      setState(() => _selected--);
                      _changed(_options[_selected]);
                    }
                  : null,
              touchTarget: true,
              child: GestureDetector(
              onTap: () { SpringHaptics.selection(); setState(() => _open = !_open); },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                decoration: BoxDecoration(gradient: context.springFlood, borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(color: context.springPrimary.withValues(alpha: 0.35), blurRadius: 22, offset: const Offset(0, 9))]),
                child: Row(children: [
                  const Icon(Icons.layers_rounded, color: Colors.white),
                  const SizedBox(width: 12),
                  Expanded(child: AnimatedSwitcher(duration: const Duration(milliseconds: 320),
                      transitionBuilder: (c, a) => FadeTransition(opacity: a, child: c),
                      child: Text(_options[_selected], key: ValueKey(_selected),
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 17)))),
                  AnimatedRotation(turns: _open ? 0.5 : 0, duration: const Duration(milliseconds: 380),
                      child: const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white)),
                ]),
              ),
              ),
            ),
            AnimatedSize(duration: const Duration(milliseconds: 480), curve: Curves.easeOutCubic,
              child: _open
                  ? Padding(padding: const EdgeInsets.only(top: 12), child: Column(children: [
                      for (var i = 0; i < _options.length; i++)
                        TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: 1),
                          duration: Duration(milliseconds: 320 + i * 90), curve: Curves.easeOutBack,
                          builder: (context, t, child) => Transform.translate(
                              offset: Offset((1 - t) * (i.isEven ? -36 : 36), 0),
                              child: Opacity(opacity: t.clamp(0, 1), child: child)),
                          child: _springA11y(
                            label: _options[i],
                            selected: i == _selected,
                            inMutuallyExclusiveGroup: true,
                            onActivate: () {
                              setState(() {
                                _selected = i;
                                _open = false;
                              });
                              _changed(_options[i]);
                            },
                            touchTarget: true,
                            child: GestureDetector(
                            onTap: () { setState(() { _selected = i; _open = false; }); _changed(_options[i]); },
                            child: Container(
                              margin: EdgeInsets.only(bottom: 8, left: i * 10.0, right: (3 - i) * 10.0),
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                              decoration: BoxDecoration(
                                  color: context.springOpaqueCard, borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: i == _selected
                                      ? context.springPrimary : context.springSubInk.withValues(alpha: 0.18), width: 1.5)),
                              child: Row(children: [
                                Icon([Icons.person_rounded, Icons.work_rounded, Icons.flight_rounded, Icons.family_restroom_rounded][i],
                                    color: context.springPrimary),
                                const SizedBox(width: 12),
                                Expanded(child: Text(_options[i],
                                    style: TextStyle(color: context.springInk, fontWeight: FontWeight.w800))),
                                if (i == _selected) Icon(Icons.check_circle_rounded, color: context.springPrimary),
                              ]),
                            ),
                            ),
                          ),
                        ),
                    ]))
                  : const SizedBox(width: double.infinity)),
          ]);
        // 15 — tilting live card above the number field.
        case SpringInputStyle.cardField:
          String fmt(String v) {
            final d = v.replaceAll(RegExp(r'[^0-9]'), '');
            final b = StringBuffer();
            for (var i = 0; i < d.length && i < 16; i++) {
              if (i > 0 && i % 4 == 0) b.write('  ');
              b.write(d[i]);
            }
            return b.toString();
          }
          final tilt = _reduceMotion(context)
              ? 0.0
              : (_focused ? -0.06 : 0.03);
          return Column(children: [
            // The preview echoes the field below; announce it once.
            SpringDecorative(
              child: RepaintBoundary(
                child: AnimatedContainer(
              duration: _motionDuration(
                context,
                const Duration(milliseconds: 600),
              ),
              curve: Curves.easeOutCubic,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0012)
                ..rotateX(tilt)
                ..rotateZ(_focused ? -0.012 : 0.012),
              transformAlignment: Alignment.center,
              height: 118, width: double.infinity, padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(gradient: context.springFlood, borderRadius: BorderRadius.circular(24),
                  boxShadow: [BoxShadow(color: context.springPrimary.withValues(alpha: 0.45), blurRadius: 30, offset: const Offset(0, 14))]),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(width: 38, height: 27, decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.85), borderRadius: BorderRadius.circular(6))),
                  const Spacer(),
                  const Icon(Icons.contactless_rounded, color: Colors.white, size: 26),
                ]),
                const Spacer(),
                Text(_controller.text.isEmpty ? '••••  ••••  ••••  ••••' : _controller.text,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900,
                        fontSize: 17, letterSpacing: 1.6)),
                const SizedBox(height: 4),
                const Text('SPRING BANK', style: TextStyle(color: Colors.white70,
                    fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 2.4)),
              ]),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(color: context.springOpaqueCard, borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _focused ? context.springPrimary : context.springSubInk.withValues(alpha: 0.22), width: 1.6)),
              child: Row(children: [
                Icon(Icons.credit_card_rounded, color: context.springPrimary),
                const SizedBox(width: 10),
                Expanded(child: _field(context, hint: 'Card number', keyboard: TextInputType.number,
                    onChanged: (v) {
                      final f = fmt(v);
                      _controller.value = TextEditingValue(
                          text: f, selection: TextSelection.collapsed(offset: f.length));
                      _changed(f);
                    })),
              ]),
            ),
          ]);
        // 16 — address search with staggered suggestion rows (no map).
        case SpringInputStyle.addressSuggest:
          final q = _controller.text.toLowerCase();
          final hits = _places.where((p) => q.isEmpty || p.toLowerCase().contains(q)).toList();
          return Column(children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(color: context.springOpaqueCard,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                      color: _focused ? context.springPrimary : context.springSubInk.withValues(alpha: 0.22),
                      width: 1.6),
                  boxShadow: [BoxShadow(
                      color: context.springPrimary.withValues(alpha: _focused ? 0.28 : 0.06),
                      blurRadius: 22, offset: const Offset(0, 9))]),
              child: Row(children: [
                AnimatedScale(
                  scale: _focused ? 1.18 : 1,
                  duration: const Duration(milliseconds: 360), curve: Curves.easeOutBack,
                  child: Icon(Icons.location_on_rounded, color: context.springPrimary)),
                const SizedBox(width: 8),
                Expanded(child: _field(context, hint: 'Search address')),
                Icon(Icons.my_location_rounded, color: context.springMutedIcon, size: 20),
              ]),
            ),
            AnimatedSize(duration: const Duration(milliseconds: 440), curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: _focused
                  ? Padding(padding: const EdgeInsets.only(top: 10), child: Column(children: [
                      for (var i = 0; i < hits.length; i++)
                        TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: 1),
                          duration: Duration(milliseconds: 300 + i * 80),
                          curve: Curves.easeOutCubic,
                          builder: (context, t, child) => Transform.translate(
                              offset: Offset(0, (1 - t) * 14),
                              child: Opacity(opacity: t.clamp(0, 1), child: child)),
                          child: _springA11y(
                            label: hits[i],
                            selected: _controller.text == hits[i],
                            onActivate: () {
                              _controller.text = hits[i];
                              _focus.unfocus();
                              _changed(hits[i]);
                            },
                            touchTarget: true,
                            child: GestureDetector(
                            onTap: () { _controller.text = hits[i]; _focus.unfocus(); _changed(hits[i]); },
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              decoration: BoxDecoration(color: context.springSurface,
                                  borderRadius: BorderRadius.circular(18)),
                              child: Row(children: [
                                _gradCircle(context, Icons.place_rounded, size: 34),
                                const SizedBox(width: 12),
                                Expanded(child: Text(hits[i],
                                    style: TextStyle(color: context.springInk, fontWeight: FontWeight.w800))),
                                Text('${(i + 1) * 2}.4 km',
                                    style: TextStyle(color: context.springSubInk,
                                        fontWeight: FontWeight.w800, fontSize: 12)),
                                const SizedBox(width: 6),
                                Icon(Icons.arrow_outward_rounded, color: context.springMutedIcon, size: 17),
                              ]),
                            ),
                            ),
                          ),
                        ),
                    ]))
                  : const SizedBox(width: double.infinity)),
          ]);
        // 17 — voice orb with expanding rings and orbiting bars.
        case SpringInputStyle.voiceWave:
          return Column(children: [
            SizedBox(height: 132, child: RepaintBoundary(child: AnimatedBuilder(animation: _pulse, builder: (context, _) {
              final t = _pulse.value;
              return Stack(alignment: Alignment.center, children: [
                if (_listening)
                  for (var r = 0; r < (_isLite(context) ? 2 : 3); r++)
                    Container(
                      width: 84 + r * 34 + t * 16, height: 84 + r * 34 + t * 16,
                      decoration: BoxDecoration(shape: BoxShape.circle,
                          border: Border.all(
                              color: context.springPrimary.withValues(alpha: 0.35 - r * 0.1), width: 2)),
                    ),
                if (_listening)
                  for (var i = 0; i < (_isLite(context) ? 12 : 24); i++)
                    Transform.rotate(
                      angle: i * math.pi / (_isLite(context) ? 6 : 12),
                      child: Transform.translate(
                        offset: const Offset(0, -58),
                        child: Container(width: 4,
                            height: 8 + 20 * (0.5 + 0.5 * math.sin(t * math.pi * 2 + i * 0.8)).abs(),
                            decoration: BoxDecoration(gradient: context.springFlood,
                                borderRadius: BorderRadius.circular(99))),
                      ),
                    ),
                _springA11y(
                  label: _listening
                      ? 'Stop listening'
                      : 'Start voice input',
                  toggled: _listening,
                  onActivate: () {
                    SpringHaptics.medium();
                    setState(() => _listening = !_listening);
                    if (!_listening) {
                      _controller.text = 'Premium animation';
                      _changed(_controller.text);
                    }
                  },
                  touchTarget: true,
                  child: GestureDetector(
                  onTap: () {
                    SpringHaptics.medium();
                    setState(() => _listening = !_listening);
                    if (!_listening) {
                      _controller.text = 'Premium animation';
                      _changed(_controller.text);
                    }
                  },
                  child: AnimatedContainer(duration: const Duration(milliseconds: 380), curve: Curves.easeOutBack,
                    width: _listening ? 76 : 66, height: _listening ? 76 : 66,
                    decoration: BoxDecoration(gradient: context.springFlood, shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: context.springPrimary.withValues(alpha: 0.5),
                            blurRadius: 28, offset: const Offset(0, 10))]),
                    child: Icon(_listening ? Icons.stop_rounded : Icons.mic_rounded,
                        color: Colors.white, size: 32)),
                  ),
                ),
              ]);
            }))),
            Text(_listening ? 'Listening… tap to stop' : 'Tap the orb and speak',
                style: TextStyle(color: _listening ? context.springPrimary : context.springSubInk,
                    fontWeight: FontWeight.w900)),
            if (_controller.text.isNotEmpty && !_listening)
              Padding(padding: const EdgeInsets.only(top: 8),
                  child: Text('“${_controller.text}”',
                      style: TextStyle(color: context.springInk, fontWeight: FontWeight.w800, fontSize: 16))),
          ]);
        // 18 — spectrum bar, morphing colour blob preview.
        case SpringInputStyle.colorSwatch:
          final picked = _swatches[_selected];
          return Column(children: [
            Row(children: [
              AnimatedContainer(duration: const Duration(milliseconds: 550), curve: Curves.easeOutBack,
                width: 74, height: 74,
                decoration: BoxDecoration(color: picked,
                    borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(20 + _selected * 6.0),
                        topRight: Radius.circular(44 - _selected * 5.0),
                        bottomRight: Radius.circular(20 + _selected * 6.0),
                        bottomLeft: Radius.circular(44 - _selected * 5.0)),
                    boxShadow: [BoxShadow(color: picked.withValues(alpha: 0.5), blurRadius: 24, offset: const Offset(0, 10))]),
                child: const Icon(Icons.palette_rounded, color: Colors.white, size: 30)),
              const SizedBox(width: 16),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                AnimatedSwitcher(duration: const Duration(milliseconds: 320),
                    transitionBuilder: (c, a) => FadeTransition(opacity: a, child: c),
                    child: Text('#${picked.value.toRadixString(16).substring(2).toUpperCase()}',
                        key: ValueKey(_selected),
                        style: TextStyle(color: context.springInk, fontSize: 24,
                            fontWeight: FontWeight.w900, letterSpacing: 1.4))),
                Text('Tap the spectrum to pick', style: TextStyle(color: context.springSubInk, fontSize: 13)),
              ])),
            ]),
            const SizedBox(height: 16),
            _SpringAdjustable(
              label: 'Colour',
              value:
                  '#${picked.value.toRadixString(16).substring(2).toUpperCase()}',
              increasedValue:
                  'Colour ${(_selected + 2).clamp(1, _swatches.length)} '
                  'of ${_swatches.length}',
              decreasedValue:
                  'Colour ${_selected.clamp(1, _swatches.length)} '
                  'of ${_swatches.length}',
              onIncrease: _selected < _swatches.length - 1
                  ? () {
                      SpringHaptics.selection();
                      setState(() => _selected++);
                      _changed(_swatches[_selected].toString());
                    }
                  : null,
              onDecrease: _selected > 0
                  ? () {
                      SpringHaptics.selection();
                      setState(() => _selected--);
                      _changed(_swatches[_selected].toString());
                    }
                  : null,
              touchTarget: true,
              child: LayoutBuilder(builder: (context, c) {
              final seg = c.maxWidth / _swatches.length;
              return GestureDetector(
                onTapDown: (d) {
                  final i = (d.localPosition.dx / seg).floor().clamp(0, _swatches.length - 1);
                  SpringHaptics.selection();
                  setState(() => _selected = i);
                  _changed(_swatches[i].toString());
                },
                onHorizontalDragUpdate: (d) {
                  final i = (d.localPosition.dx / seg).floor().clamp(0, _swatches.length - 1);
                  if (i != _selected) {
                    SpringHaptics.selection();
                    setState(() => _selected = i);
                    _changed(_swatches[i].toString());
                  }
                },
                child: Stack(clipBehavior: Clip.none, children: [
                  Container(height: 34,
                      decoration: BoxDecoration(
                          gradient: LinearGradient(colors: _swatches),
                          borderRadius: BorderRadius.circular(99))),
                  AnimatedPositioned(duration: const Duration(milliseconds: 420), curve: Curves.easeOutBack,
                    left: _selected * seg + seg / 2 - 23, top: -7,
                    child: Container(width: 46, height: 46,
                        decoration: BoxDecoration(color: picked, shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3.5),
                            boxShadow: [BoxShadow(color: picked.withValues(alpha: 0.55), blurRadius: 18, offset: const Offset(0, 6))]),
                        child: const Icon(Icons.check_rounded, color: Colors.white, size: 20))),
                ]),
              );
              }),
            ),
          ]);
        // 19 — reel floating label: label rises + shrinks, hint stays visible.
        case SpringInputStyle.floatingLabelGlass:
          final up = _focused || _controller.text.isNotEmpty;
          return _glassShell(context, Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic,
                style: TextStyle(color: up ? context.springPrimary : context.springSubInk,
                    fontSize: up ? 11 : 15, fontWeight: FontWeight.w900,
                    letterSpacing: up ? 1.6 : 0),
                child: Text(up ? 'FULL NAME' : 'Full name')),
              _field(context, hint: 'Mia Park', fontSize: 18),
            ]),
          ), border: up ? context.springPrimary : null, glow: up ? 0.22 : 0);
        // 20 — reel underline grow: gradient grows both ways from tap point.
        case SpringInputStyle.underlineGrow:
          final active = _focused || _controller.text.isNotEmpty;
          return Listener(
            onPointerDown: (e) {
              final box = context.findRenderObject() as RenderBox?;
              if (box != null && box.size.width > 0) {
                setState(() => _tapFraction =
                    (e.localPosition.dx / box.size.width).clamp(0.0, 1.0).toDouble());
              }
            },
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('YOUR NAME', style: TextStyle(color: context.springPrimary,
                  fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 2)),
              _field(context, hint: 'Mia Park', fontSize: 22, weight: FontWeight.w800),
              LayoutBuilder(builder: (context, c) {
                final origin = c.maxWidth * _tapFraction;
                return Stack(children: [
                  Container(height: 2, color: context.springSubInk.withValues(alpha: 0.2)),
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 560), curve: Curves.easeOutCubic,
                    left: active ? 0 : origin, width: active ? c.maxWidth : 0, top: 0,
                    child: Container(height: 3.5, decoration: BoxDecoration(
                        gradient: context.springFlood, borderRadius: BorderRadius.circular(99)))),
                ]);
              }),
            ]),
          );
        // 21 — reel glow border: focus light blooms around frosted glass.
        case SpringInputStyle.glowBorder:
          return AnimatedBuilder(animation: _pulse, builder: (context, _) {
            final glow = _focused ? 0.38 + _pulse.value * 0.18 : 0.05;
            return _glassShell(context, Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(children: [
                Icon(Icons.auto_awesome_rounded, color: context.springPrimary),
                const SizedBox(width: 10),
                Expanded(child: _field(context, hint: 'SPRING25', fontSize: 18)),
                AnimatedScale(scale: _focused ? 1 : 0.6,
                    duration: const Duration(milliseconds: 360), curve: Curves.easeOutBack,
                    child: Icon(Icons.bolt_rounded, color: context.springAccent)),
              ]),
            ), border: _focused ? context.springPrimary : null, glow: glow);
          });
        // 22 — reel live validation: red hint until valid, then check pops.
        case SpringInputStyle.liveValidation:
          final typed = _controller.text.isNotEmpty;
          final ok = _validEmail;
          final stateColor = !typed ? null : (ok ? const Color(0xFF22A35B) : const Color(0xFFE5484D));
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _glassShell(context, Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(children: [
                Icon(Icons.alternate_email_rounded,
                    color: stateColor ?? context.springMutedIcon),
                const SizedBox(width: 10),
                Expanded(child: _field(context, hint: 'mia@email.com',
                    keyboard: TextInputType.emailAddress, fontSize: 17)),
                AnimatedSwitcher(duration: const Duration(milliseconds: 380),
                    transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                    child: ok
                        ? const Icon(Icons.check_circle_rounded,
                            key: ValueKey('ok'), color: Color(0xFF22A35B), size: 26)
                        : typed
                            ? const Icon(Icons.error_rounded,
                                key: ValueKey('bad'), color: Color(0xFFE5484D), size: 24)
                            : const SizedBox(key: ValueKey('none'), width: 24)),
              ]),
            ), border: stateColor, glow: typed ? 0.16 : 0),
            AnimatedSize(duration: const Duration(milliseconds: 360), curve: Curves.easeOutCubic,
              child: typed
                  ? Padding(padding: const EdgeInsets.only(top: 8, left: 6),
                      child: Text(ok ? 'Perfect — email looks valid' : 'Add an @ and a domain, e.g. mia@email.com',
                          style: TextStyle(color: stateColor, fontWeight: FontWeight.w800, fontSize: 13)))
                  : const SizedBox(width: double.infinity)),
          ]);
        // 23 — reel password reveal: eye morphs, dots become letters.
        case SpringInputStyle.passwordReveal:
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _glassShell(context, Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(children: [
                Icon(Icons.lock_rounded, color: context.springPrimary),
                const SizedBox(width: 10),
                Expanded(child: _field(context, hint: 'Password', obscure: _obscure, fontSize: 18)),
                _springA11y(
                  label: _obscure ? 'Show password' : 'Hide password',
                  toggled: !_obscure,
                  onActivate: () {
                    SpringHaptics.selection();
                    setState(() => _obscure = !_obscure);
                  },
                  touchTarget: true,
                  child: GestureDetector(
                  onTap: () { SpringHaptics.selection(); setState(() => _obscure = !_obscure); },
                  child: AnimatedContainer(duration: const Duration(milliseconds: 360),
                      curve: Curves.easeOutBack, width: 44, height: 44,
                      decoration: BoxDecoration(
                          gradient: _obscure ? null : context.springFlood,
                          color: _obscure ? context.springSurface : null,
                          shape: BoxShape.circle),
                      child: AnimatedSwitcher(duration: const Duration(milliseconds: 320),
                          transitionBuilder: (c, a) => RotationTransition(
                              turns: Tween(begin: -0.25, end: 0.0).animate(a),
                              child: ScaleTransition(scale: a, child: c)),
                          child: Icon(_obscure ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                              key: ValueKey(_obscure),
                              color: _obscure ? context.springMutedIcon : Colors.white)))),
                  ),
              ]),
            ), border: _focused ? context.springPrimary : null, glow: _focused ? 0.2 : 0),
            const SizedBox(height: 10),
            Row(children: [
              for (var i = 0; i < 4; i++)
                Expanded(child: AnimatedContainer(duration: const Duration(milliseconds: 380),
                    height: 6, margin: EdgeInsets.only(right: i == 3 ? 0 : 6),
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(99),
                        gradient: i < _strength ? context.springFlood : null,
                        color: i < _strength ? null : context.springSurface))),
              const SizedBox(width: 10),
              Text(['Weak', 'Fair', 'Good', 'Strong', 'Excellent'][_strength],
                  style: TextStyle(color: context.springPrimary, fontWeight: FontWeight.w900, fontSize: 12)),
            ]),
          ]);
        // 24 — reel char counter: ring turns pink past the 30 limit.
        case SpringInputStyle.charCounterPink:
          const limit = 30;
          final len = _controller.text.length;
          final over = len > limit;
          const pink = Color(0xFFEC4899);
          return _glassShell(context, Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(child: _field(context, hint: 'Coffee first, then code, always!',
                  maxLines: 2, fontSize: 16)),
              const SizedBox(width: 10),
              Semantics(
                label: over
                    ? '${len - limit} characters over the $limit limit'
                    : '${limit - len} of $limit characters remaining',
                child: ExcludeSemantics(
                  child: SizedBox(width: 52, height: 52, child: Stack(alignment: Alignment.center, children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(end: (len / limit).clamp(0.0, 1.0).toDouble()),
                  duration: _motionDuration(
                    context,
                    const Duration(milliseconds: 420),
                  ),
                  curve: Curves.easeOutCubic,
                  builder: (context, t, _) => RepaintBoundary(
                    child: CustomPaint(
                      size: const Size(52, 52),
                      painter: _ArcPainter(
                        t,
                        over ? pink : context.springPrimary,
                        over ? pink : context.springAccent,
                        context.springSurface,
                      ),
                    ),
                  ),
                ),
                Text('${limit - len}', style: TextStyle(
                    color: over ? pink : context.springInk,
                    fontWeight: FontWeight.w900, fontSize: 14)),
                  ])),
                ),
              ),
            ]),
          ), border: over ? pink : (_focused ? context.springPrimary : null),
              glow: over ? 0.3 : (_focused ? 0.16 : 0));
        // 25 — reel date mask: slashes appear, active segment lights up.
        case SpringInputStyle.dateMask:
          final digits = _controller.text.replaceAll(RegExp(r'[^0-9]'), '');
          final seg = digits.length < 2 ? 0 : (digits.length < 4 ? 1 : 2);
          String part(int a, int b, String ph) =>
              digits.length > a ? digits.substring(a, math.min(b, digits.length)).padRight(ph.length, '–') : ph;
          Widget segment(String text, int i) => AnimatedContainer(
                duration: const Duration(milliseconds: 360), curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                    gradient: _focused && seg == i ? context.springFlood : null,
                    color: _focused && seg == i ? null : context.springSurface,
                    borderRadius: BorderRadius.circular(16)),
                child: Text(text, style: TextStyle(
                    color: _focused && seg == i ? Colors.white : context.springInk,
                    fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: 2)));
          return Column(children: [
            Stack(children: [
              SpringDecorative(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                segment(part(0, 2, 'DD'), 0),
                Text(' / ', style: TextStyle(color: context.springMutedIcon,
                    fontSize: 22, fontWeight: FontWeight.w900)),
                segment(part(2, 4, 'MM'), 1),
                Text(' / ', style: TextStyle(color: context.springMutedIcon,
                    fontSize: 22, fontWeight: FontWeight.w900)),
                segment(part(4, 8, 'YYYY'), 2),
                  ]),
                ),
              ),
              Positioned.fill(child: Opacity(opacity: 0, child: _field(context,
                  semanticsLabel: 'Date, day month year',
                  keyboard: TextInputType.number, maxLength: 10,
                  onChanged: (v) {
                    final d = v.replaceAll(RegExp(r'[^0-9]'), '');
                    final cut = d.length > 8 ? d.substring(0, 8) : d;
                    final masked = [
                      if (cut.isNotEmpty) cut.substring(0, math.min(2, cut.length)),
                      if (cut.length > 2) cut.substring(2, math.min(4, cut.length)),
                      if (cut.length > 4) cut.substring(4),
                    ].join('/');
                    _controller.value = TextEditingValue(text: masked,
                        selection: TextSelection.collapsed(offset: masked.length));
                    _changed(masked);
                  }))),
            ]),
            const SizedBox(height: 8),
            Text(digits.length == 8 ? 'Date complete' : 'Type the date — slashes are automatic',
                style: TextStyle(color: digits.length == 8 ? context.springPrimary : context.springSubInk,
                    fontWeight: FontWeight.w800, fontSize: 13)),
          ]);
        // 26 — reel stepper: numbers without typing, rolling glass stepper.
        case SpringInputStyle.stepperGlass:
          Widget stepBtn(IconData icon, int delta) => _springA11y(
                label: delta > 0 ? 'Add a guest' : 'Remove a guest',
                value: '$_stepValue guests',
                enabled: delta > 0 ? _stepValue < 10 : _stepValue > 0,
                onActivate: () {
                  SpringHaptics.selection();
                  setState(() => _stepValue =
                      (_stepValue + delta).clamp(0, 10).toInt());
                  _changed('$_stepValue');
                },
                touchTarget: true,
                child: GestureDetector(
                onTap: () {
                  SpringHaptics.selection();
                  setState(() => _stepValue = (_stepValue + delta).clamp(0, 10).toInt());
                  _changed('$_stepValue');
                },
                child: AnimatedContainer(duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutBack, width: 54, height: 54,
                    decoration: BoxDecoration(gradient: context.springFlood, shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: context.springPrimary.withValues(alpha: 0.38),
                            blurRadius: 18, offset: const Offset(0, 7))]),
                    child: Icon(icon, color: Colors.white, size: 27)),
                ),
              );
          return _glassShell(context, Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(children: [
              stepBtn(Icons.remove_rounded, -1),
              Expanded(child: Column(children: [
                RollingNumber(value: _stepValue, style: TextStyle(
                    color: context.springInk, fontSize: 34, fontWeight: FontWeight.w900)),
                Text('GUESTS', style: TextStyle(color: context.springSubInk,
                    fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 2)),
                const SizedBox(height: 8),
                SpringDecorative(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  for (var i = 0; i < 10; i++)
                    AnimatedContainer(duration: const Duration(milliseconds: 320),
                        curve: Curves.easeOutCubic,
                        width: i < _stepValue ? 14 : 6, height: 6,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(borderRadius: BorderRadius.circular(99),
                            gradient: i < _stepValue ? context.springFlood : null,
                            color: i < _stepValue ? null : context.springSurface)),
                    ]),
                  ),
                ),
              ])),
              stepBtn(Icons.add_rounded, 1),
            ]),
          ), border: context.springPrimary.withValues(alpha: 0.45), glow: 0.14);
      }
    }));
  }
}

/// Vault dial: tick ring with a strength arc.
class _DialPainter extends CustomPainter {
  _DialPainter(this.t, this.primary, this.accent);
  final double t;
  final Color primary;
  final Color accent;
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 4;
    for (var i = 0; i < 24; i++) {
      final a = i * math.pi / 12;
      final on = i / 24 <= t;
      canvas.drawLine(
        c + Offset(math.cos(a) * (r - 7), math.sin(a) * (r - 7)),
        c + Offset(math.cos(a) * r, math.sin(a) * r),
        Paint()
          ..color = on ? accent : Colors.white.withValues(alpha: 0.22)
          ..strokeWidth = on ? 3 : 2
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.drawArc(Rect.fromCircle(center: c, radius: r - 13), -math.pi / 2,
        t * math.pi * 2, false,
        Paint()
          ..color = primary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(_DialPainter old) => old.t != t || old.primary != primary;
}

/// Counter arc gauge.
class _ArcPainter extends CustomPainter {
  _ArcPainter(this.t, this.primary, this.accent, this.track);
  final double t;
  final Color primary;
  final Color accent;
  final Color track;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(
        center: Offset(size.width / 2, size.height / 2), radius: size.width / 2 - 7);
    canvas.drawArc(rect, math.pi * 0.75, math.pi * 1.5, false,
        Paint()
          ..color = track
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9
          ..strokeCap = StrokeCap.round);
    if (t > 0) {
      canvas.drawArc(rect, math.pi * 0.75, math.pi * 1.5 * t.clamp(0, 1), false,
          Paint()
            ..shader = LinearGradient(colors: [primary, accent]).createShader(rect)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 9
            ..strokeCap = StrokeCap.round);
    }
  }

  @override
  bool shouldRepaint(_ArcPainter old) => old.t != t || old.primary != primary;
}

/// Envelope flap triangle.
class _FlapClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => Path()
    ..moveTo(0, 0)
    ..lineTo(size.width, 0)
    ..lineTo(size.width / 2, size.height)
    ..close();
  @override
  bool shouldReclip(_FlapClipper old) => false;
}

/// Envelope side/bottom fold lines.
class _EnvelopeFoldsPainter extends CustomPainter {
  const _EnvelopeFoldsPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(1, size.height - 1),
        Offset(size.width / 2, size.height * 0.42), paint);
    canvas.drawLine(Offset(size.width - 1, size.height - 1),
        Offset(size.width / 2, size.height * 0.42), paint);
    canvas.drawLine(Offset(1, 1), Offset(size.width * 0.30, size.height * 0.52), paint);
    canvas.drawLine(
        Offset(size.width - 1, 1), Offset(size.width * 0.70, size.height * 0.52), paint);
  }

  @override
  bool shouldRepaint(_EnvelopeFoldsPainter old) => old.color != color;
}
