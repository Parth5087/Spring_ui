import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/glass.dart';
import '../theme/spring_palettes.dart';

/// Modern premium input styles. Every style is mechanically distinct.
enum SpringInputStyle {
  floatingGlass, neonBorder, underlineMorph, searchExpand, passwordVault,
  otpMorph, pinPad, amountRoll, phoneCountry, tagCloud, chatGlass,
  emailVerify, counterRing, dropdownGlass, cardField, addressSuggest,
  voiceWave, colorSwatch,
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
      vsync: this, duration: const Duration(milliseconds: 1400))
    ..repeat(reverse: true);
  bool _obscure = true;
  bool _open = false;
  bool _listening = false;
  int _selected = 0;
  final List<String> _tags = ['Flutter', 'Design'];
  static const _options = ['Personal', 'Work', 'Travel', 'Family'];
  static const _places = ['MG Road, Bengaluru', 'Marine Drive, Mumbai', 'Connaught Place, Delhi'];
  static const _swatches = [Color(0xFF4584F7), Color(0xFF8B5CF6), Color(0xFFEC4899), Color(0xFFF59E0B), Color(0xFF10B981), Color(0xFF111827)];

  @override
  void initState() {
    super.initState();
    _focus.addListener(() { if (mounted) setState(() {}); });
    _controller.addListener(() { if (mounted) setState(() {}); });
  }

  @override
  void dispose() {
    _pulse.dispose();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _changed(String v) => widget.onChanged?.call(v);
  bool get _focused => _focus.hasFocus;
  bool get _validEmail => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(_controller.text.trim());
  int get _strength {
    final t = _controller.text;
    var s = 0;
    if (t.length >= 6) s++;
    if (t.length >= 10) s++;
    if (RegExp(r'[0-9]').hasMatch(t)) s++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(t)) s++;
    return s;
  }

  BoxDecoration _box(BuildContext context, {double radius = 20, bool gradientBorder = false}) {
    return BoxDecoration(
      color: context.springOpaqueCard,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: _focused ? context.springPrimary : context.springSubInk.withValues(alpha: 0.22),
        width: _focused ? 1.6 : 1,
      ),
      boxShadow: _focused
          ? [BoxShadow(color: context.springPrimary.withValues(alpha: 0.28), blurRadius: 22, offset: const Offset(0, 8))]
          : [BoxShadow(color: Colors.black.withValues(alpha: context.springIsDark ? 0.25 : 0.06), blurRadius: 14, offset: const Offset(0, 6))],
    );
  }

  Widget _field(BuildContext context, {
    IconData? icon, String? hint, bool obscure = false, Widget? suffix,
    TextInputType? keyboard, int maxLines = 1, int? maxLength,
    ValueChanged<String>? onChanged,
  }) {
    return TextField(
      controller: _controller,
      focusNode: _focus,
      obscureText: obscure,
      keyboardType: keyboard,
      maxLines: maxLines,
      maxLength: maxLength,
      onChanged: onChanged ?? _changed,
      onSubmitted: widget.onSubmitted,
      style: TextStyle(color: context.springInk, fontSize: 16, fontWeight: FontWeight.w600),
      cursorColor: context.springPrimary,
      decoration: InputDecoration(
        isDense: true,
        counterText: '',
        border: InputBorder.none,
        hintText: hint ?? widget.hint,
        hintStyle: TextStyle(color: context.springSubInk.withValues(alpha: 0.65)),
        prefixIcon: icon == null ? null : Icon(icon, color: _focused ? context.springPrimary : context.springMutedIcon),
        suffixIcon: suffix,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
    );
  }

  Widget _shell(BuildContext context, Widget child, {double radius = 20}) =>
      AnimatedContainer(duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic,
          decoration: _box(context, radius: radius), child: child);

  Widget _chip(BuildContext context, String text, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: () { HapticFeedback.selectionClick(); onTap(); },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280), curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          gradient: selected ? context.springFlood : null,
          color: selected ? null : context.springSurface,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: selected ? Colors.transparent : context.springSubInk.withValues(alpha: 0.2)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (selected) const Icon(Icons.check_rounded, size: 14, color: Colors.white),
          if (selected) const SizedBox(width: 4),
          Text(text, style: TextStyle(color: selected ? Colors.white : context.springInk, fontWeight: FontWeight.w700, fontSize: 13)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(color: widget.color, child: Builder(builder: (context) {
      switch (widget.style) {
        case SpringInputStyle.floatingGlass:
          final up = _focused || _controller.text.isNotEmpty;
          return _shell(context, Stack(children: [
            Padding(padding: const EdgeInsets.only(top: 14), child: _field(context, icon: Icons.mail_rounded, hint: up ? widget.hint : '')),
            AnimatedPositioned(duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic,
              left: 52, top: up ? 8 : 24,
              child: AnimatedDefaultTextStyle(duration: const Duration(milliseconds: 300),
                style: TextStyle(color: up ? context.springPrimary : context.springSubInk, fontSize: up ? 11 : 15, fontWeight: FontWeight.w800, letterSpacing: up ? 1.2 : 0),
                child: Text(up ? widget.label.toUpperCase() : widget.label))),
          ]), radius: 22);
        case SpringInputStyle.neonBorder:
          return AnimatedBuilder(animation: _pulse, builder: (context, child) {
            final t = _focused ? _pulse.value : 0.25;
            return Container(
              padding: const EdgeInsets.all(1.8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: LinearGradient(colors: [context.springPrimary, context.springAccent, context.springDeep],
                    begin: Alignment(-1 + t * 2, -1), end: Alignment(1, 1 - t)),
                boxShadow: [BoxShadow(color: context.springPrimary.withValues(alpha: _focused ? 0.45 : 0.15), blurRadius: 24)],
              ),
              child: Container(decoration: BoxDecoration(color: context.springOpaqueCard, borderRadius: BorderRadius.circular(20)),
                  child: _field(context, icon: Icons.bolt_rounded)),
            );
          });
        case SpringInputStyle.underlineMorph:
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.label.toUpperCase(), style: TextStyle(color: context.springPrimary, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.4)),
            _field(context),
            LayoutBuilder(builder: (context, c) => Stack(children: [
              Container(height: 2, color: context.springSubInk.withValues(alpha: 0.2)),
              AnimatedContainer(duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic,
                  height: 3, width: _focused ? c.maxWidth : 42,
                  decoration: BoxDecoration(gradient: context.springFlood, borderRadius: BorderRadius.circular(99))),
            ])),
          ]);
        case SpringInputStyle.searchExpand:
          return Column(children: [
            AnimatedContainer(duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic,
              width: _open || _focused ? double.infinity : 190,
              child: _shell(context, _field(context, icon: Icons.search_rounded, hint: 'Search',
                suffix: IconButton(onPressed: () => setState(() => _open = !_open),
                    icon: AnimatedRotation(turns: _open ? 0.125 : 0, duration: const Duration(milliseconds: 300),
                        child: Icon(Icons.tune_rounded, color: context.springPrimary)))) , radius: 99)),
            AnimatedSize(duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic,
              child: (_open || _controller.text.isNotEmpty)
                  ? Padding(padding: const EdgeInsets.only(top: 12), child: Wrap(spacing: 8, runSpacing: 8, children: [
                      for (final s in ['Widgets', 'Liquid glass', 'Animation', 'Premium'])
                        _chip(context, s, _controller.text == s, () { _controller.text = s; _changed(s); }),
                    ]))
                  : const SizedBox(width: double.infinity)),
          ]);
        case SpringInputStyle.passwordVault:
          return Column(children: [
            _shell(context, _field(context, icon: Icons.lock_rounded, hint: 'Create password', obscure: _obscure,
              suffix: IconButton(onPressed: () => setState(() => _obscure = !_obscure),
                  icon: AnimatedSwitcher(duration: const Duration(milliseconds: 280),
                      transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                      child: Icon(_obscure ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                          key: ValueKey(_obscure), color: context.springPrimary))))),
            const SizedBox(height: 10),
            Row(children: [
              for (var i = 0; i < 4; i++) Expanded(child: AnimatedContainer(
                duration: const Duration(milliseconds: 350), height: 6,
                margin: EdgeInsets.only(right: i == 3 ? 0 : 6),
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(99),
                    gradient: i < _strength ? context.springFlood : null,
                    color: i < _strength ? null : context.springSurface))),
              const SizedBox(width: 10),
              Text(['Weak', 'Fair', 'Good', 'Strong', 'Vault'][_strength],
                  style: TextStyle(color: context.springPrimary, fontWeight: FontWeight.w800, fontSize: 12)),
            ]),
          ]);
        case SpringInputStyle.otpMorph:
          final code = _controller.text;
          final done = code.length >= 6;
          return Column(children: [
            GestureDetector(onTap: () => _focus.requestFocus(), child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 0; i < 6; i++) AnimatedContainer(
                duration: const Duration(milliseconds: 320), curve: Curves.easeOutBack,
                width: 44, height: 56, margin: const EdgeInsets.symmetric(horizontal: 4),
                transform: Matrix4.translationValues(0, i < code.length ? -4 : 0, 0),
                decoration: BoxDecoration(
                  gradient: done ? context.springFlood : null,
                  color: done ? null : context.springOpaqueCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: i == code.length ? context.springPrimary : context.springSubInk.withValues(alpha: 0.25), width: i == code.length ? 2 : 1)),
                alignment: Alignment.center,
                child: Text(i < code.length ? code[i] : '•',
                    style: TextStyle(color: done ? Colors.white : context.springInk, fontSize: 22, fontWeight: FontWeight.w900)),
              ),
            ])),
            SizedBox(height: 1, child: Opacity(opacity: 0, child: _field(context, keyboard: TextInputType.number, maxLength: 6,
                onChanged: (v) { final d = v.replaceAll(RegExp(r'[^0-9]'), ''); if (d != v) _controller.text = d; _changed(d); }))),
            AnimatedSize(duration: const Duration(milliseconds: 350), child: done
                ? Padding(padding: const EdgeInsets.only(top: 10), child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.verified_rounded, color: context.springPrimary, size: 18),
                    const SizedBox(width: 6),
                    Text('Verified', style: TextStyle(color: context.springPrimary, fontWeight: FontWeight.w900)),
                  ]))
                : const SizedBox(width: double.infinity)),
          ]);
        case SpringInputStyle.pinPad:
          final pin = _controller.text;
          return Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 0; i < 4; i++) AnimatedContainer(duration: const Duration(milliseconds: 280), curve: Curves.easeOutBack,
                width: i < pin.length ? 18 : 13, height: i < pin.length ? 18 : 13,
                margin: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(shape: BoxShape.circle,
                    gradient: i < pin.length ? context.springFlood : null,
                    color: i < pin.length ? null : context.springSurface,
                    border: Border.all(color: context.springSubInk.withValues(alpha: 0.3)))),
            ]),
            const SizedBox(height: 16),
            for (final row in const [['1','2','3'],['4','5','6'],['7','8','9'],['','0','⌫']])
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                for (final k in row) Padding(padding: const EdgeInsets.all(5), child: GestureDetector(
                  onTap: k.isEmpty ? null : () {
                    HapticFeedback.selectionClick();
                    var v = _controller.text;
                    if (k == '⌫') { if (v.isNotEmpty) v = v.substring(0, v.length - 1); }
                    else if (v.length < 4) v += k;
                    _controller.text = v; _changed(v);
                  },
                  child: Container(width: 62, height: 52, alignment: Alignment.center,
                    decoration: BoxDecoration(color: k.isEmpty ? Colors.transparent : context.springSurface, borderRadius: BorderRadius.circular(18)),
                    child: Text(k, style: TextStyle(color: context.springInk, fontSize: 20, fontWeight: FontWeight.w800))),
                )),
              ]),
          ]);
        case SpringInputStyle.amountRoll:
          final amount = int.tryParse(_controller.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
          return _shell(context, Row(children: [
            Padding(padding: const EdgeInsets.only(left: 18), child: Text(r'$', style: TextStyle(color: context.springPrimary, fontSize: 26, fontWeight: FontWeight.w900))),
            Expanded(child: _field(context, hint: '0', keyboard: TextInputType.number)),
            Column(mainAxisSize: MainAxisSize.min, children: [
              IconButton(visualDensity: VisualDensity.compact, onPressed: () { _controller.text = '${amount + 50}'; _changed(_controller.text); }, icon: Icon(Icons.keyboard_arrow_up_rounded, color: context.springPrimary)),
              IconButton(visualDensity: VisualDensity.compact, onPressed: () { _controller.text = '${math.max(0, amount - 50)}'; _changed(_controller.text); }, icon: Icon(Icons.keyboard_arrow_down_rounded, color: context.springPrimary)),
            ]),
          ]), radius: 24);
        case SpringInputStyle.phoneCountry:
          const codes = ['+91', '+1', '+44', '+971'];
          return Column(children: [
            _shell(context, Row(children: [
              GestureDetector(onTap: () => setState(() => _selected = (_selected + 1) % codes.length),
                child: AnimatedContainer(duration: const Duration(milliseconds: 300), margin: const EdgeInsets.all(8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(gradient: context.springFlood, borderRadius: BorderRadius.circular(14)),
                  child: Text(codes[_selected], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)))),
              Expanded(child: _field(context, hint: 'Phone number', keyboard: TextInputType.phone)),
            ])),
            Padding(padding: const EdgeInsets.only(top: 8), child: Text('Tap the code to change country',
                style: TextStyle(color: context.springSubInk, fontSize: 12))),
          ]);
        case SpringInputStyle.tagCloud:
          return _shell(context, Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final t in _tags) GestureDetector(onTap: () => setState(() => _tags.remove(t)),
                child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(gradient: context.springFlood, borderRadius: BorderRadius.circular(99)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(t, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
                    const SizedBox(width: 5), const Icon(Icons.close_rounded, size: 14, color: Colors.white),
                  ]))),
            ]),
            _field(context, hint: 'Add a tag and press enter', onChanged: _changed),
            Align(alignment: Alignment.centerRight, child: TextButton(
              onPressed: () { final t = _controller.text.trim(); if (t.isNotEmpty) { setState(() => _tags.add(t)); _controller.clear(); _changed(_tags.join(',')); } },
              child: Text('Add tag', style: TextStyle(color: context.springPrimary, fontWeight: FontWeight.w900)))),
          ])));
        case SpringInputStyle.chatGlass:
          final has = _controller.text.trim().isNotEmpty;
          return _shell(context, Row(children: [
            IconButton(onPressed: () {}, icon: Icon(Icons.add_circle_rounded, color: context.springPrimary)),
            Expanded(child: _field(context, hint: 'Message…')),
            Padding(padding: const EdgeInsets.all(6), child: AnimatedContainer(duration: const Duration(milliseconds: 320), curve: Curves.easeOutBack,
              width: 44, height: 44, decoration: BoxDecoration(gradient: context.springFlood, shape: BoxShape.circle),
              child: AnimatedSwitcher(duration: const Duration(milliseconds: 260),
                transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                child: Icon(has ? Icons.send_rounded : Icons.mic_rounded, key: ValueKey(has), color: Colors.white, size: 20)))),
          ]), radius: 99);
        case SpringInputStyle.emailVerify:
          return _shell(context, _field(context, icon: Icons.alternate_email_rounded, keyboard: TextInputType.emailAddress,
            suffix: AnimatedSwitcher(duration: const Duration(milliseconds: 350),
              transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
              child: _validEmail
                  ? Icon(Icons.check_circle_rounded, key: const ValueKey('ok'), color: context.springPrimary)
                  : Icon(Icons.circle_outlined, key: const ValueKey('no'), color: context.springMutedIcon))));
        case SpringInputStyle.counterRing:
          final len = _controller.text.length;
          return _shell(context, Stack(children: [
            _field(context, hint: 'Write something premium…', maxLines: 3, maxLength: 120),
            Positioned(right: 12, bottom: 10, child: SizedBox(width: 38, height: 38, child: Stack(alignment: Alignment.center, children: [
              CircularProgressIndicator(value: len / 120, strokeWidth: 3.5, color: context.springPrimary,
                  backgroundColor: context.springSurface),
              Text('$len', style: TextStyle(color: context.springInk, fontSize: 10, fontWeight: FontWeight.w900)),
            ]))),
          ]), radius: 24);
        case SpringInputStyle.dropdownGlass:
          return Column(children: [
            GestureDetector(onTap: () => setState(() => _open = !_open),
              child: _shell(context, Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
                child: Row(children: [
                  Icon(Icons.layers_rounded, color: context.springPrimary),
                  const SizedBox(width: 12),
                  Expanded(child: Text(_options[_selected], style: TextStyle(color: context.springInk, fontWeight: FontWeight.w800, fontSize: 16))),
                  AnimatedRotation(turns: _open ? 0.5 : 0, duration: const Duration(milliseconds: 320),
                      child: Icon(Icons.keyboard_arrow_down_rounded, color: context.springPrimary)),
                ])))),
            AnimatedSize(duration: const Duration(milliseconds: 400), curve: Curves.easeOutCubic,
              child: _open ? Padding(padding: const EdgeInsets.only(top: 8), child: _shell(context, Column(children: [
                for (var i = 0; i < _options.length; i++) ListTile(
                  dense: true, title: Text(_options[i], style: TextStyle(color: context.springInk, fontWeight: i == _selected ? FontWeight.w900 : FontWeight.w600)),
                  trailing: i == _selected ? Icon(Icons.check_rounded, color: context.springPrimary) : null,
                  onTap: () { setState(() { _selected = i; _open = false; }); _changed(_options[i]); }),
              ]))) : const SizedBox(width: double.infinity)),
          ]);
        case SpringInputStyle.cardField:
          String fmt(String v) {
            final d = v.replaceAll(RegExp(r'[^0-9]'), '');
            final b = StringBuffer();
            for (var i = 0; i < d.length && i < 16; i++) { if (i > 0 && i % 4 == 0) b.write(' '); b.write(d[i]); }
            return b.toString();
          }
          return Column(children: [
            AnimatedContainer(duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic,
              height: 92, width: double.infinity, padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(gradient: context.springFlood, borderRadius: BorderRadius.circular(22),
                  boxShadow: [BoxShadow(color: context.springPrimary.withValues(alpha: 0.35), blurRadius: 24, offset: const Offset(0, 10))]),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.credit_card_rounded, color: Colors.white),
                const Spacer(),
                Text(_controller.text.isEmpty ? '•••• •••• •••• ••••' : _controller.text,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, letterSpacing: 1.4)),
              ])),
            const SizedBox(height: 12),
            _shell(context, _field(context, icon: Icons.credit_card_rounded, hint: 'Card number', keyboard: TextInputType.number,
                onChanged: (v) { final f = fmt(v); _controller.value = TextEditingValue(text: f, selection: TextSelection.collapsed(offset: f.length)); _changed(f); })),
          ]);
        case SpringInputStyle.addressSuggest:
          final q = _controller.text.toLowerCase();
          final hits = _places.where((p) => q.isEmpty || p.toLowerCase().contains(q)).toList();
          return Column(children: [
            _shell(context, _field(context, icon: Icons.location_on_rounded, hint: 'Search address')),
            AnimatedSize(duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic,
              child: _focused ? Padding(padding: const EdgeInsets.only(top: 8), child: _shell(context, Column(children: [
                for (final p in hits) ListTile(dense: true,
                  leading: Icon(Icons.place_rounded, color: context.springPrimary),
                  title: Text(p, style: TextStyle(color: context.springInk, fontWeight: FontWeight.w700)),
                  onTap: () { _controller.text = p; _focus.unfocus(); _changed(p); }),
              ]))) : const SizedBox(width: double.infinity)),
          ]);
        case SpringInputStyle.voiceWave:
          return _shell(context, Row(children: [
            Expanded(child: _listening
                ? AnimatedBuilder(animation: _pulse, builder: (context, _) => Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    for (var i = 0; i < 18; i++) Container(
                      width: 4, margin: const EdgeInsets.symmetric(horizontal: 2),
                      height: 10 + 26 * (0.5 + 0.5 * math.sin(_pulse.value * math.pi * 2 + i * 0.7)).abs(),
                      decoration: BoxDecoration(gradient: context.springFlood, borderRadius: BorderRadius.circular(99))),
                  ]))
                : _field(context, hint: 'Tap mic and speak')),
            Padding(padding: const EdgeInsets.all(6), child: GestureDetector(
              onTap: () { setState(() => _listening = !_listening); if (!_listening) { _controller.text = 'Premium animation'; _changed(_controller.text); } },
              child: AnimatedContainer(duration: const Duration(milliseconds: 320), width: 46, height: 46,
                decoration: BoxDecoration(gradient: context.springFlood, shape: BoxShape.circle),
                child: Icon(_listening ? Icons.stop_rounded : Icons.mic_rounded, color: Colors.white)))),
          ]), radius: 99);
        case SpringInputStyle.colorSwatch:
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _shell(context, Row(children: [
              AnimatedContainer(duration: const Duration(milliseconds: 350), width: 42, height: 42, margin: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: _swatches[_selected], borderRadius: BorderRadius.circular(14))),
              Expanded(child: Text('#${_swatches[_selected].value.toRadixString(16).substring(2).toUpperCase()}',
                  style: TextStyle(color: context.springInk, fontWeight: FontWeight.w900, letterSpacing: 1.2))),
            ])),
            const SizedBox(height: 12),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              for (var i = 0; i < _swatches.length; i++) GestureDetector(
                onTap: () { setState(() => _selected = i); _changed(_swatches[i].toString()); },
                child: AnimatedContainer(duration: const Duration(milliseconds: 320), curve: Curves.easeOutBack,
                  width: i == _selected ? 46 : 38, height: i == _selected ? 46 : 38,
                  decoration: BoxDecoration(color: _swatches[i], shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: i == _selected ? 3 : 1)),
                  child: i == _selected ? const Icon(Icons.check_rounded, color: Colors.white, size: 18) : null)),
            ]),
          ]);
      }
    }));
  }
}
