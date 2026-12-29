part of 'inputs.dart';

// ---------------------------------------------------------------------------
// Text inputs
// ---------------------------------------------------------------------------

/// Focus-aware shell shared by the premium text inputs: card surface,
/// palette border and a soft glow while focused, in both themes.
Widget _fieldShell(BuildContext context, SpringPalette palette,
    {required bool focused, required Widget child, double radius = 20}) {
  return AnimatedContainer(
    duration: _motionDuration(
      context,
      const Duration(milliseconds: 300),
    ),
    curve: Curves.easeOutCubic,
    decoration: BoxDecoration(
      color: context.springCard,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: focused
            ? palette.primary
            : palette.primary.withValues(alpha: 0.18),
        width: focused ? 1.8 : 1.2,
      ),
      boxShadow: focused
          ? [
              BoxShadow(
                  color: palette.primary.withValues(alpha: 0.22),
                  blurRadius: 18,
                  offset: const Offset(0, 7)),
            ]
          : null,
    ),
    child: child,
  );
}

/// A pill search field: the icon springs on focus and a clear button
/// morphs in once there is text.
///
/// Controlled through [controller] and/or [onChanged].
class SpringSearchField extends StatefulWidget {
  /// Creates a search field.
  const SpringSearchField({
    super.key,
    this.controller,
    this.onChanged,
    this.onSubmitted,
    this.hint = 'Search',
    this.color,
  });

  /// Optional external controller.
  final TextEditingController? controller;

  /// Called on every keystroke and when cleared.
  final ValueChanged<String>? onChanged;

  /// Called when the keyboard search action is pressed.
  final ValueChanged<String>? onSubmitted;

  /// Placeholder text.
  final String hint;

  /// Recolors focus border and glow; null uses the active palette.
  final Color? color;

  @override
  State<SpringSearchField> createState() => _SpringSearchFieldState();
}

class _SpringSearchFieldState extends State<SpringSearchField> {
  late final TextEditingController _controller =
      widget.controller ?? TextEditingController();
  final FocusNode _focus = FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() => _focused = _focus.hasFocus));
    _controller.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, widget.color);
    final hasText = _controller.text.isNotEmpty;
    return _fieldShell(
      context,
      palette,
      focused: _focused,
      radius: 999,
      child: Row(
        children: [
          const SizedBox(width: 16),
          AnimatedRotation(
            turns: _focused ? 0.08 : 0,
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutBack,
            child: AnimatedScale(
              scale: _focused ? 1.2 : 1,
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutBack,
              child: SpringDecorative(
                child: Icon(
                  Icons.search_rounded,
                  color: _focused
                      ? palette.deep
                      : context.springSubInk.withValues(alpha: 0.6),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Semantics(
              label: widget.hint,
              child: TextField(
              controller: _controller,
              focusNode: _focus,
              onChanged: widget.onChanged,
              onSubmitted: widget.onSubmitted,
              textInputAction: TextInputAction.search,
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: context.springInk),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: widget.hint,
                hintStyle: TextStyle(
                    color: context.springSubInk.withValues(alpha: 0.5),
                    fontWeight: FontWeight.w600),
              ),
              ),
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            transitionBuilder: (child, animation) =>
                ScaleTransition(scale: animation, child: child),
            child: hasText
                ? _springA11y(
                    label: 'Clear search',
                    onActivate: () {
                      _controller.clear();
                      widget.onChanged?.call('');
                    },
                    touchTarget: true,
                    child: PressScale(
                    key: const ValueKey<String>('clear'),
                    onTap: () {
                      _controller.clear();
                      widget.onChanged?.call('');
                    },
                    child: Container(
                      margin: const EdgeInsets.only(right: 10),
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: palette.primary.withValues(alpha: 0.14),
                      ),
                      child: Icon(Icons.close_rounded,
                          size: 17, color: palette.deep),
                    ),
                    ),
                  )
                : const SizedBox(
                    key: ValueKey<String>('empty'), width: 14),
          ),
        ],
      ),
    );
  }
}

/// A tag/chip input: type and press enter (or comma) to add a chip,
/// tap a chip's cross to remove it.
///
/// Fully controlled: pass [value] and rebuild from [onChanged].
class SpringTagInput extends StatefulWidget {
  /// Creates a tag input.
  const SpringTagInput({
    super.key,
    required this.value,
    required this.onChanged,
    this.hint = 'Add a tag',
    this.color,
    this.maxTags,
  });

  /// Current tags.
  final List<String> value;

  /// Called with the new tag list on add or remove.
  final ValueChanged<List<String>> onChanged;

  /// Placeholder for the inline text field.
  final String hint;

  /// Recolors chips and focus border; null uses the active palette.
  final Color? color;

  /// Optional cap on the number of tags.
  final int? maxTags;

  @override
  State<SpringTagInput> createState() => _SpringTagInputState();
}

class _SpringTagInputState extends State<SpringTagInput> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focus = FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() => _focused = _focus.hasFocus));
  }

  @override
  void dispose() {
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _add(String raw) {
    final tag = raw.trim().replaceAll(',', '');
    _controller.clear();
    if (tag.isEmpty) return;
    if (widget.maxTags != null && widget.value.length >= widget.maxTags!) {
      return;
    }
    final exists =
        widget.value.any((t) => t.toLowerCase() == tag.toLowerCase());
    if (!exists) widget.onChanged([...widget.value, tag]);
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, widget.color);
    return _fieldShell(
      context,
      palette,
      focused: _focused,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final tag in widget.value)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  gradient: palette.flood,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: [
                    BoxShadow(
                        color: palette.deep.withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 3)),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 180),
                      child: Text(
                        tag,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    _springA11y(
                      label: 'Remove tag $tag',
                      onActivate: () => widget.onChanged(
                        widget.value.where((t) => t != tag).toList(),
                      ),
                      touchTarget: true,
                      child: PressScale(
                        onTap: () => widget.onChanged(
                          widget.value.where((t) => t != tag).toList(),
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          size: 15,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            SizedBox(
              width: 140,
              child: Semantics(
                label: widget.hint,
                value: widget.value.isEmpty
                    ? 'No tags'
                    : '${widget.value.length} tags: '
                        '${widget.value.join(', ')}',
                child: TextField(
                controller: _controller,
                focusNode: _focus,
                onSubmitted: _add,
                onChanged: (text) {
                  if (text.endsWith(',')) _add(text);
                },
                textInputAction: TextInputAction.done,
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: context.springInk),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  isDense: true,
                  hintText: widget.hint,
                  hintStyle: TextStyle(
                      color: context.springSubInk.withValues(alpha: 0.5),
                      fontWeight: FontWeight.w600),
                ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A currency amount field with big digits and live thousand
/// grouping as you type.
///
/// Controlled through [value] and [onChanged] (a [double]).
class SpringAmountField extends StatefulWidget {
  /// Creates an amount field.
  const SpringAmountField({
    super.key,
    required this.value,
    required this.onChanged,
    this.currencySymbol = '\$',
    this.label = 'Amount',
    this.color,
  });

  /// Current amount.
  final double value;

  /// Called with the parsed amount on every keystroke.
  final ValueChanged<double> onChanged;

  /// Symbol shown in the gradient chip, e.g. `₹`, `€`, `\$`.
  final String currencySymbol;

  /// Label above the digits.
  final String label;

  /// Recolors chip, border and glow; null uses the active palette.
  final Color? color;

  @override
  State<SpringAmountField> createState() => _SpringAmountFieldState();
}

class _SpringAmountFieldState extends State<SpringAmountField> {
  late final TextEditingController _controller =
      TextEditingController(text: _format(widget.value));
  final FocusNode _focus = FocusNode();
  bool _focused = false;

  static String _group(String digits) {
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  static String _format(double value) {
    if (value == 0) return '';
    final whole = value.truncate().abs().toString();
    final cents = ((value.abs() - value.abs().truncate()) * 100).round();
    return cents == 0
        ? _group(whole)
        : '${_group(whole)}.${cents.toString().padLeft(2, '0')}';
  }

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() => _focused = _focus.hasFocus));
  }

  @override
  void didUpdateWidget(SpringAmountField oldWidget) {
    super.didUpdateWidget(oldWidget);
    final parsed =
        double.tryParse(_controller.text.replaceAll(',', '')) ?? 0;
    if ((widget.value - parsed).abs() > 0.005 && !_focused) {
      _controller.text = _format(widget.value);
    }
  }

  @override
  void dispose() {
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String text) {
    final clean = text.replaceAll(RegExp(r'[^0-9.]'), '');
    final parts = clean.split('.');
    final whole = parts.first.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    final fraction =
        parts.length > 1 ? parts.sublist(1).join().substring(
            0, math.min(2, parts.sublist(1).join().length)) : null;
    final formatted = fraction == null
        ? _group(whole)
        : '${_group(whole.isEmpty ? '0' : whole)}.$fraction';
    if (formatted != text) {
      _controller.value = TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
    }
    widget.onChanged(double.tryParse(clean) ?? 0);
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, widget.color);
    return _fieldShell(
      context,
      palette,
      focused: _focused,
      radius: 24,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Row(
          children: [
            AnimatedScale(
              scale: _focused ? 1.12 : 1,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutBack,
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: palette.flood,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                        color: palette.deep.withValues(alpha: 0.35),
                        blurRadius: 12,
                        offset: const Offset(0, 5)),
                  ],
                ),
                child: Center(
                  child: SpringDecorative(
                    child: Text(
                      widget.currencySymbol,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  SpringDecorative(
                    child: Text(
                      widget.label.toUpperCase(),
                      style: TextStyle(
                        fontSize: 10,
                        letterSpacing: 1.4,
                        fontWeight: FontWeight.w800,
                        color: context.springSubInk,
                      ),
                    ),
                  ),
                  Semantics(
                    label: '${widget.label} in ${widget.currencySymbol}',
                    child: TextField(
                    controller: _controller,
                    focusNode: _focus,
                    onChanged: _onChanged,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    style: TextStyle(
                        fontSize: 27,
                        fontWeight: FontWeight.w900,
                        color: context.springInk),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      isDense: true,
                      hintText: '0',
                      hintStyle: TextStyle(
                          color: context.springSubInk.withValues(alpha: 0.4),
                          fontWeight: FontWeight.w900),
                    ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A phone field with a country-code chip, live digit grouping and a
/// success check once ten digits are entered.
///
/// [onChanged] receives the formatted number including the country
/// code, e.g. `+91 98765 43210`.
class SpringPhoneField extends StatefulWidget {
  /// Creates a phone field.
  const SpringPhoneField({
    super.key,
    this.controller,
    this.onChanged,
    this.countryCode = '+91',
    this.hint = 'Phone number',
    this.color,
  });

  /// Optional external controller (holds the grouped digits).
  final TextEditingController? controller;

  /// Called with `countryCode + grouped digits` on every keystroke.
  final ValueChanged<String>? onChanged;

  /// Country code shown in the chip; `+91` groups as 5-5, others
  /// group as 3-3-4.
  final String countryCode;

  /// Placeholder text.
  final String hint;

  /// Recolors chip, border and glow; null uses the active palette.
  final Color? color;

  @override
  State<SpringPhoneField> createState() => _SpringPhoneFieldState();
}

class _SpringPhoneFieldState extends State<SpringPhoneField> {
  late final TextEditingController _controller =
      widget.controller ?? TextEditingController();
  final FocusNode _focus = FocusNode();
  bool _focused = false;

  String get _digits => _controller.text.replaceAll(RegExp(r'\D'), '');

  String _grouped(String digits) {
    final sizes =
        widget.countryCode == '+91' ? const [5, 5, 5] : const [3, 3, 4, 5];
    final parts = <String>[];
    var start = 0;
    for (final size in sizes) {
      if (start >= digits.length) break;
      final end = math.min(start + size, digits.length);
      parts.add(digits.substring(start, end));
      start = end;
    }
    return parts.join(' ');
  }

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() => _focused = _focus.hasFocus));
    _controller.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  void _onChanged(String text) {
    final digits = text.replaceAll(RegExp(r'\D'), '');
    final capped = digits.substring(0, math.min(15, digits.length));
    final formatted = _grouped(capped);
    if (formatted != text) {
      _controller.value = TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
    }
    widget.onChanged?.call(
        formatted.isEmpty ? '' : '${widget.countryCode} $formatted');
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, widget.color);
    final complete = _digits.length >= 10;
    return _fieldShell(
      context,
      palette,
      focused: _focused,
      child: Row(
        children: [
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              gradient: palette.flood,
              borderRadius: BorderRadius.circular(12),
            ),
            child: SpringDecorative(
              child: Text(
                widget.countryCode,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Semantics(
              label: '${widget.hint}, country code ${widget.countryCode}',
              child: TextField(
              controller: _controller,
              focusNode: _focus,
              onChanged: _onChanged,
              keyboardType: TextInputType.phone,
              style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: context.springInk),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: widget.hint,
                hintStyle: TextStyle(
                    color: context.springSubInk.withValues(alpha: 0.5),
                    fontWeight: FontWeight.w600),
              ),
              ),
            ),
          ),
          Semantics(
            label: complete ? 'Phone number complete' : null,
            liveRegion: true,
            child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 320),
            transitionBuilder: (child, animation) => ScaleTransition(
              scale: CurvedAnimation(
                  parent: animation, curve: Curves.easeOutBack),
              child: child,
            ),
            child: complete
                ? Padding(
                    key: const ValueKey<String>('ok'),
                    padding: const EdgeInsets.only(right: 14),
                    child: Icon(Icons.check_circle_rounded,
                        color: SpringColors.success, size: 24),
                  )
                : const SizedBox(
                    key: ValueKey<String>('pending'), width: 14),
            ),
          ),
        ],
      ),
    );
  }
}

/// Premium OTP verification: six glass boxes, auto-advance, paste,
/// verifying spinner morphing to a success check, resend countdown.
class OtpVerification extends StatefulWidget {
  const OtpVerification({
    super.key,
    this.length = 6,
    this.onVerified,
    this.color,
  });

  final int length;
  final ValueChanged<String>? onVerified;
  final Color? color;

  @override
  State<OtpVerification> createState() => _OtpVerificationState();
}

class _OtpVerificationState extends State<OtpVerification> {
  late final _c =
      List.generate(widget.length, (_) => TextEditingController());
  late final _f = List.generate(widget.length, (_) => FocusNode());
  int _state = 0; // 0 idle 1 verifying 2 verified

  @override
  void dispose() {
    for (final e in _c) {
      e.dispose();
    }
    for (final e in _f) {
      e.dispose();
    }
    super.dispose();
  }

  void _changed(int i, String v) {
    if (v.length > 1) {
      for (var k = 0; k < widget.length && k < v.length; k++) {
        _c[k].text = v[k];
      }
    }
    if (v.isNotEmpty && i < widget.length - 1) {
      _f[i + 1].requestFocus();
    }
    setState(() {});
    final code = _c.map((e) => e.text).join();
    if (code.length == widget.length) {
      setState(() => _state = 1);
      Future.delayed(const Duration(milliseconds: 900), () {
        if (mounted) {
          setState(() => _state = 2);
          widget.onVerified?.call(code);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, widget.color);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Fixed 48px boxes scale down on narrow screens instead
        // of overflowing at six digits.
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < widget.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: AnimatedContainer(
                    duration: _motionDuration(
                      context,
                      const Duration(milliseconds: 320),
                    ),
                    curve: Curves.easeOutBack,
                    width: 48,
                    height: 58,
                    decoration: BoxDecoration(
                      gradient:
                          _c[i].text.isNotEmpty ? palette.flood : null,
                      color: _c[i].text.isNotEmpty
                          ? null
                          : context.springSurface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: _f[i].hasFocus
                            ? palette.primary
                            : context.springSubInk
                                .withValues(alpha: 0.25),
                        width: 1.6,
                      ),
                    ),
                    child: Semantics(
                      label: 'Digit ${i + 1} of ${widget.length}',
                      child: TextField(
                        controller: _c[i],
                        focusNode: _f[i],
                        textAlign: TextAlign.center,
                        maxLength: widget.length,
                        keyboardType: TextInputType.number,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: _c[i].text.isNotEmpty
                              ? Colors.white
                              : context.springInk,
                        ),
                        decoration: const InputDecoration(
                          counterText: '',
                          border: InputBorder.none,
                        ),
                        onChanged: (v) => _changed(i, v),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Semantics(
          liveRegion: true,
          child: AnimatedSwitcher(
            duration: _motionDuration(
              context,
              const Duration(milliseconds: 420),
            ),
            child: _state == 1
                ? const SizedBox(
                    key: ValueKey('v'),
                    width: 26,
                    height: 26,
                    child: CircularProgressIndicator(strokeWidth: 3),
                  )
                : _state == 2
                    ? Row(
                        key: const ValueKey('ok'),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.check_circle_rounded,
                            color: palette.primary,
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            'Verified',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ],
                      )
                    : Text(
                        'Enter the ${widget.length}-digit code',
                        key: const ValueKey('idle'),
                      ),
          ),
        ),
      ],
    );
  }
}
