import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  /// Playground settings. A notifier (not plain state) so the
  /// panel on home and inside category routes always shows the
  /// current values, whichever screen changed them.
  final ValueNotifier<_PlaygroundConfig> _configNotifier =
      ValueNotifier(const _PlaygroundConfig());

  _PlaygroundConfig get _config => _configNotifier.value;

  /// Favourite demo keys (`category|title`), kept for this session.
  final Set<String> _favourites = <String>{};

  /// Recently opened demo keys, most recent first, this session only.
  final List<String> _recent = <String>[];

  void _toggleTheme() => setState(() => _dark = !_dark);

  void _selectPalette(SpringPalette palette) =>
      setState(() => _palette = palette);

  @override
  void initState() {
    super.initState();
    // Rebuild the scopes whenever the playground changes.
    _configNotifier.addListener(_onConfigChanged);
  }

  @override
  void dispose() {
    _configNotifier.removeListener(_onConfigChanged);
    _configNotifier.dispose();
    super.dispose();
  }

  void _onConfigChanged() {
    if (mounted) setState(() {});
  }

  void _toggleFavourite(_DemoRef ref) {
    final key = _demoKey(ref);
    setState(() {
      if (!_favourites.remove(key)) {
        _favourites.add(key);
      }
    });
  }

  void _recordViewed(_DemoRef ref) {
    final key = _demoKey(ref);
    if (_recent.isNotEmpty && _recent.first == key) return;
    setState(() {
      _recent.remove(key);
      _recent.insert(0, key);
      if (_recent.length > 12) {
        _recent.removeRange(12, _recent.length);
      }
    });
  }

  void _clearRecent() => setState(_recent.clear);

  @override
  Widget build(BuildContext context) {
    return SpringPaletteScope(
      palette: _palette,
      child: SpringMotionScope(
        theme: _config.motionTheme,
        child: SpringHapticsScope(
          config: _config.hapticsConfig,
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
              colorScheme: ColorScheme.fromSeed(
                seedColor: _palette.primary,
              ),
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
            // The frame overlay sits inside MaterialApp so it has a
            // MediaQuery and covers every route.
            builder: (context, child) {
              return SpringFrameOverlay(
                enabled: _config.frameOverlay,
                // Bottom corner, clear of the hanging bulb.
                alignment: Alignment.bottomRight,
                child: child ?? const SizedBox.shrink(),
              );
            },
            home: _HomeScreen(
              isDark: _dark,
              onToggleTheme: _toggleTheme,
              palette: _palette,
              onPaletteChanged: _selectPalette,
              configNotifier: _configNotifier,
              favourites: _favourites,
              recent: _recent,
              onToggleFavourite: _toggleFavourite,
              onRecordViewed: _recordViewed,
              onClearRecent: _clearRecent,
            ),
          ),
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
      _Demo('Liquid Floating Nav', 'Droplet stretches between tabs', () => const _NavVariantDemo(kind: 'nextgen:liquidFloating')),
      _Demo('Magnetic Dock Nav', 'Slide to magnify the dock', () => const _NavVariantDemo(kind: 'nextgen:magneticDock')),
      _Demo('Glass Capsule Nav', 'Drag the clear oval lens', () => const _NavVariantDemo(kind: 'nextgen:glassCapsule')),
      _Demo('Segmented Dynamic Nav', 'Selected segment widens', () => const _NavVariantDemo(kind: 'nextgen:segmentedDynamic')),
      _Demo('Orbit Navigation', 'Satellite orbits selection', () => const _NavVariantDemo(kind: 'nextgen:orbitNavigation')),
      _Demo('Cyber Neon Nav', 'Neon brackets track you', () => const _NavVariantDemo(kind: 'nextgen:cyberNeon')),
      _Demo('Morphing Blob Nav', 'Blob necks and merges', () => const _NavVariantDemo(kind: 'nextgen:morphingBlob')),
      _Demo('Wave Indicator Nav', 'Glowing wave travels below', () => const _NavVariantDemo(kind: 'nextgen:waveIndicator')),
      _Demo('Layered Card Nav', 'Selected card lifts front', () => const _NavVariantDemo(kind: 'nextgen:layeredCard')),
      _Demo('Minimal Luxury Nav', 'Orange rule, minimal bar', () => const _NavVariantDemo(kind: 'nextgen:minimalLuxury')),
      _Demo('Hop Nav', 'Ball hops between tabs', () => const _NavVariantDemo(kind: 'nextgen:hop')),
      _Demo('Liquid Notch Nav', 'Notch melts and rises', () => const _NavVariantDemo(kind: 'nextgen:liquidNotch')),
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
      _Demo('Glassy Tabs V5', 'Frosted gradient lens', () => const _NewTabsDemo(kind: 'glassy5')),
      _Demo('Glassy Tabs V7', 'Clear glass oval lens', () => const _NewTabsDemo(kind: 'glassy7')),
    ],
  ),
  _Category(
    name: 'Toggles',
    blurb: 'Only switches, every style',
    icon: Icons.toggle_on_rounded,
    demos: [
      _Demo('Power Dial Toggle', 'Power',
          () => const _LabelledToggleDemo(
              label: 'Power', style: SpringToggleStyle.powerDial)),
      _Demo('Day / Night Toggle', 'Dark mode',
          () => const _LabelledToggleDemo(
              label: 'Dark mode', style: SpringToggleStyle.dayNight)),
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
      _Demo('Orbit Knob Toggle', 'Satellite orbit',
          () => const _LabelledToggleDemo(
              label: 'Orbit mode', style: SpringToggleStyle.orbitKnob)),
      _Demo('Neon Glow Toggle', 'Neon tube',
          () => const _LabelledToggleDemo(
              label: 'Neon lights', style: SpringToggleStyle.neonGlow)),
      _Demo('Skeu Metal Toggle', 'Brushed metal',
          () => const _LabelledToggleDemo(
              label: 'Metal finish', style: SpringToggleStyle.skeuMetal)),
      _Demo('Emoji Face Toggle', 'Wake up',
          () => const _LabelledToggleDemo(
              label: 'Wake up', style: SpringToggleStyle.emojiFace)),
      _Demo('Stretch Pill Toggle', 'Stretches mid-flight',
          () => const _LabelledToggleDemo(
              label: 'Stretch', style: SpringToggleStyle.stretchPill)),
      _Demo('Check Morph Toggle', 'Check draws in',
          () => const _LabelledToggleDemo(
              label: 'Verified', style: SpringToggleStyle.checkMorph)),
      _Demo('Aurora Ring Toggle', 'Aurora ring',
          () => const _LabelledToggleDemo(
              label: 'Aurora', style: SpringToggleStyle.auroraRing)),
      _Demo('Heartbeat Toggle', 'ECG line',
          () => const _LabelledToggleDemo(
              label: 'Heart rate', style: SpringToggleStyle.heartbeatPulse)),
      _Demo('Magnet Snap Toggle', 'Snaps to the magnet',
          () => const _LabelledToggleDemo(
              label: 'Magnet', style: SpringToggleStyle.magnetSnap)),
      _Demo('Liquid Blob Toggle', 'Splits and merges',
          () => const _LabelledToggleDemo(
              label: 'Liquid', style: SpringToggleStyle.liquidBlobSplit)),
      _Demo('Day Arc Toggle', 'Sun arcs across',
          () => const _LabelledToggleDemo(
              label: 'Day mode', style: SpringToggleStyle.dayArc)),
      _Demo('Lock Toggle', 'Locks when on',
          () => const _LabelledToggleDemo(
              label: 'Locked', style: SpringToggleStyle.lockUnlock)),
      _Demo('Volume Bars Toggle', 'Bars rise',
          () => const _LabelledToggleDemo(
              label: 'Sound', style: SpringToggleStyle.volumeBars)),
      _Demo('Confetti Pop Toggle', 'Party pop',
          () => const _LabelledToggleDemo(
              label: 'Celebrate', style: SpringToggleStyle.confettiPop)),
      _Demo('Eclipse Toggle', 'Glass eclipse: sun to moon',
          () => const _LabelledToggleDemo(
              label: 'Eclipse', style: SpringToggleStyle.eclipse)),
      _Demo('Half Turn Toggle', 'NO spins to ON',
          () => const _LabelledToggleDemo(
              label: 'Half turn', style: SpringToggleStyle.halfTurn)),
      _Demo('Squeeze Toggle', 'Track hugs the knob',
          () => const _LabelledToggleDemo(
              label: 'Squeeze', style: SpringToggleStyle.squeeze)),
      _Demo('Roll Out Toggle', 'Unrolls its track',
          () => const _LabelledToggleDemo(
              label: 'Roll out', style: SpringToggleStyle.rollOut)),
      _Demo('Pass It On Toggle', 'Knobs pass the light',
          () => const _LabelledToggleDemo(
              label: 'Pass it on', style: SpringToggleStyle.passItOn)),
      _Demo('Unfold Toggle', 'Paper folds open',
          () => const _LabelledToggleDemo(
              label: 'Unfold', style: SpringToggleStyle.unfold)),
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
      _Demo('Magnetic Check', 'Tap it', () => const _CheckboxDemo(style: SpringCheckboxStyle.magnetic, label: 'Magnetic Check')),
      _Demo('Flip 3D Check', 'Tap it', () => const _CheckboxDemo(style: SpringCheckboxStyle.flip3d, label: 'Flip 3D Check')),
      _Demo('Shape Shift Check', 'Tap it', () => const _CheckboxDemo(style: SpringCheckboxStyle.shapeShift, label: 'Shape Shift Check')),
      _Demo('Gooey Check', 'Tap it', () => const _CheckboxDemo(style: SpringCheckboxStyle.gooey, label: 'Gooey Check')),
      _Demo('Neon Trace Check', 'Tap it', () => const _CheckboxDemo(style: SpringCheckboxStyle.neonTrace, label: 'Neon Trace Check')),
      _Demo('Stamp Check', 'Tap it', () => const _CheckboxDemo(style: SpringCheckboxStyle.stamp, label: 'Stamp Check')),
      _Demo(
        'Orbit Radio',
        'Choose one',
        () => _StateDemo<String>(
          initial: 'a',
          builder: (v, set) => Column(
            children: [
              SpringRadio<String>(
                value: 'a',
                groupValue: v,
                label: 'Option A',
                style: SpringRadioStyle.orbit,
                onChanged: (x) => set(x!)
              ),
              SpringRadio<String>(
                value: 'b',
                groupValue: v,
                label: 'Option B',
                style: SpringRadioStyle.orbit,
                onChanged: (x) => set(x!)
              )
            ]
          )
        )
      ),
      _Demo(
        'Eclipse Radio',
        'Choose one',
        () => _StateDemo<String>(
          initial: 'a',
          builder: (v, set) => Column(
            children: [
              SpringRadio<String>(
                value: 'a',
                groupValue: v,
                label: 'Option A',
                style: SpringRadioStyle.eclipse,
                onChanged: (x) => set(x!)
              ),
              SpringRadio<String>(
                value: 'b',
                groupValue: v,
                label: 'Option B',
                style: SpringRadioStyle.eclipse,
                onChanged: (x) => set(x!)
              )
            ]
          )
        )
      ),
      _Demo(
        'Sonar Radio',
        'Choose one',
        () => _StateDemo<String>(
          initial: 'a',
          builder: (v, set) => Column(
            children: [
              SpringRadio<String>(
                value: 'a',
                groupValue: v,
                label: 'Option A',
                style: SpringRadioStyle.sonar,
                onChanged: (x) => set(x!)
              ),
              SpringRadio<String>(
                value: 'b',
                groupValue: v,
                label: 'Option B',
                style: SpringRadioStyle.sonar,
                onChanged: (x) => set(x!)
              )
            ]
          )
        )
      ),
      _Demo(
        'Morph Pill Radio',
        'Choose one',
        () => _StateDemo<String>(
          initial: 'a',
          builder: (v, set) => Column(
            children: [
              SpringRadio<String>(
                value: 'a',
                groupValue: v,
                label: 'Option A',
                style: SpringRadioStyle.morphPill,
                onChanged: (x) => set(x!)
              ),
              SpringRadio<String>(
                value: 'b',
                groupValue: v,
                label: 'Option B',
                style: SpringRadioStyle.morphPill,
                onChanged: (x) => set(x!)
              )
            ]
          )
        )
      ),
      _Demo('Confetti Check', 'Tap it', () => const _CheckboxDemo(style: SpringCheckboxStyle.confettiCheck, label: 'Confetti Check')),
      _Demo('Draw Path Check', 'Tap it', () => const _CheckboxDemo(style: SpringCheckboxStyle.drawPathCheck, label: 'Draw Path Check')),
      _Demo('Star Burst Check', 'Tap it', () => const _CheckboxDemo(style: SpringCheckboxStyle.starBurstCheck, label: 'Star Burst Check')),
      _Demo(
        'Liquid Drop Radio',
        'Choose one',
        () => _StateDemo<String>(
          initial: 'a',
          builder: (v, set) => Column(
            children: [
              SpringRadio<String>(
                value: 'a',
                groupValue: v,
                label: 'Option A',
                style: SpringRadioStyle.liquidDropRadio,
                onChanged: (x) => set(x!)
              ),
              SpringRadio<String>(
                value: 'b',
                groupValue: v,
                label: 'Option B',
                style: SpringRadioStyle.liquidDropRadio,
                onChanged: (x) => set(x!)
              )
            ]
          )
        )
      ),
      _Demo(
        'Elastic Band Radio',
        'Choose one',
        () => _StateDemo<String>(
          initial: 'a',
          builder: (v, set) => Column(
            children: [
              SpringRadio<String>(
                value: 'a',
                groupValue: v,
                label: 'Option A',
                style: SpringRadioStyle.elasticBandRadio,
                onChanged: (x) => set(x!)
              ),
              SpringRadio<String>(
                value: 'b',
                groupValue: v,
                label: 'Option B',
                style: SpringRadioStyle.elasticBandRadio,
                onChanged: (x) => set(x!)
              )
            ]
          )
        )
      ),
      _Demo(
        'Wave Ring Radio',
        'Choose one',
        () => _StateDemo<String>(
          initial: 'a',
          builder: (v, set) => Column(
            children: [
              SpringRadio<String>(
                value: 'a',
                groupValue: v,
                label: 'Option A',
                style: SpringRadioStyle.waveRingRadio,
                onChanged: (x) => set(x!)
              ),
              SpringRadio<String>(
                value: 'b',
                groupValue: v,
                label: 'Option B',
                style: SpringRadioStyle.waveRingRadio,
                onChanged: (x) => set(x!)
              )
            ]
          )
        )
      ),
    ],
  ),
  _Category(
    name: 'Quantity Selectors',
    blurb: 'Only steppers and counters',
    icon: Icons.exposure_rounded,
    demos: [
      _Demo('Pill Stepper', 'Tap + / −',
          () => const _QuantityDemo(style: QuantityStepperStyle.pill)),
      _Demo('Rolling Stepper', 'Watch it roll',
          () => const _QuantityDemo(style: QuantityStepperStyle.rolling)),
      _Demo('Expand Stepper', 'Tap Add',
          () => const _QuantityDemo(style: QuantityStepperStyle.expand)),
      _Demo('Dial Stepper', 'Tap + / −', () => const _QuantityDemo(style: QuantityStepperStyle.dial)),
      _Demo('Split Stepper', 'Tap + / −', () => const _QuantityDemo(style: QuantityStepperStyle.split)),
      _Demo('Ticker Stepper', 'Tap + / −', () => const _QuantityDemo(style: QuantityStepperStyle.ticker)),
      _Demo('Elastic Mercury Stepper', 'Tap + / −', () => const _QuantityDemo(style: QuantityStepperStyle.elasticMercury)),
      _Demo('Coin Stack Stepper', 'Stack the coins', () => const _QuantityDemo(style: QuantityStepperStyle.coinStack)),
      _Demo('Stretch Drag Stepper', 'Drag the pill', () => const _QuantityDemo(style: QuantityStepperStyle.stretchDrag)),
      _Demo('Blur Roll Stepper', 'Watch it sharpen', () => const _QuantityDemo(style: QuantityStepperStyle.blurRoll)),
      _Demo('Liquid Fill Stepper', 'Fill it up', () => const _QuantityDemo(style: QuantityStepperStyle.liquidFillStepper)),
      _Demo('Orbit Stepper', 'Tap the orbit', () => const _QuantityDemo(style: QuantityStepperStyle.orbitStepper)),
      _Demo('Hold Repeat Stepper', 'Press and hold', () => const _QuantityDemo(style: QuantityStepperStyle.holdRepeat)),
      _Demo('Morph Add Stepper', 'Tap Add', () => const _QuantityDemo(style: QuantityStepperStyle.morphAdd)),
      _Demo('Wave Number Stepper', 'Watch the wave', () => const _QuantityDemo(style: QuantityStepperStyle.waveNumber)),
      _Demo('Glass Lens Stepper', 'Tap + / −', () => const _QuantityDemo(style: QuantityStepperStyle.glassLens)),
      _Demo('Scroll Picker Stepper', 'Swipe the drum', () => const _QuantityDemo(style: QuantityStepperStyle.scrollPicker)),
      _Demo('Quick Presets Stepper', 'Tap a pack size', () => const _QuantityDemo(style: QuantityStepperStyle.quickPresets)),
      _Demo('Stock Selector Stepper', 'Tap the dots', () => const _QuantityDemo(style: QuantityStepperStyle.stockSelector)),
      _Demo('Case Unit Stepper', 'Pieces or cases', () => const _QuantityDemo(style: QuantityStepperStyle.caseUnit)),
      _Demo('Stepper Glass Stepper', 'Tap − / + · number rolls, no typing', () => SpringModernInput(style:SpringInputStyle.stepperGlass,onChanged:(_ ){})),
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
      _Demo('Aurora Slider', 'Drag it', () => _StateDemo<double>(initial:0.5,builder:(v,set)=>SpringSlider(value:v,label:'Aurora',style:SpringSliderStyle.aurora,onChanged:set))),
      _Demo('Ruler Slider', 'Drag it', () => _StateDemo<double>(initial:0.5,builder:(v,set)=>SpringSlider(value:v,label:'Ruler',style:SpringSliderStyle.ruler,onChanged:set))),
      _Demo('Orb Slider', 'Drag it', () => _StateDemo<double>(initial:0.5,builder:(v,set)=>SpringSlider(value:v,label:'Orb',style:SpringSliderStyle.orb,onChanged:set))),
      _Demo('Wave Slider', 'Drag it', () => _StateDemo<double>(initial:0.5,builder:(v,set)=>SpringSlider(value:v,label:'Wave',style:SpringSliderStyle.wave,onChanged:set))),
      _Demo(
        'Liquid Glass Slider',
        'Drag the lens',
        () => _StateDemo<double>(
          initial: 0.5,
          builder: (v, set) => SpringSlider(
            value: v,
            label: 'Liquid Glass',
            style: SpringSliderStyle.liquidGlass,
            onChanged: set
          )
        )
      ),
      _Demo('Gooey Slider', 'Stretch it', () => _StateDemo<double>(initial:0.5,builder:(v,set)=>SpringSlider(value:v,label:'Gooey',style:SpringSliderStyle.gooey,onChanged:set))),
      _Demo('Wave Tide Slider', 'Ride the tide', () => _StateDemo<double>(initial:0.5,builder:(v,set)=>SpringSlider(value:v,label:'Wave Tide',style:SpringSliderStyle.waveTide,onChanged:set))),
      _Demo(
        'Magnetic Snap Slider',
        'Snap to dots',
        () => _StateDemo<double>(
          initial: 0.5,
          builder: (v, set) => SpringSlider(
            value: v,
            label: 'Magnetic Snap',
            style: SpringSliderStyle.magneticSnap,
            onChanged: set
          )
        )
      ),
      _Demo('Neon Glow Slider', 'Drag the bolt', () => _StateDemo<double>(initial:0.5,builder:(v,set)=>SpringSlider(value:v,label:'Neon Glow',style:SpringSliderStyle.neonGlow,onChanged:set))),
      _Demo('Bubble Pop Slider', 'Pop the bubble', () => _StateDemo<double>(initial:0.5,builder:(v,set)=>SpringSlider(value:v,label:'Bubble Pop',style:SpringSliderStyle.bubblePop,onChanged:set))),
      _Demo('Range Dual Slider', 'Drag either thumb', () => const _RangeSliderDemo()),
      _Demo(
        'Vertical Glass Slider',
        'Slide up and down',
        () => _StateDemo<double>(
          initial: 0.5,
          builder: (v, set) => SpringSlider(
            value: v,
            label: 'Vertical Glass',
            style: SpringSliderStyle.verticalGlass,
            onChanged: set
          )
        )
      ),
      _Demo(
        'Elastic Rope Slider',
        'Stretch the rope',
        () => _StateDemo<double>(
          initial: 0.5,
          builder: (v, set) => SpringSlider(
            value: v,
            label: 'Elastic Rope',
            style: SpringSliderStyle.elasticRope,
            onChanged: set
          )
        )
      ),
      _Demo(
        'Particle Trail Slider',
        'Drag for sparkles',
        () => _StateDemo<double>(
          initial: 0.5,
          builder: (v, set) => SpringSlider(
            value: v,
            label: 'Particle Trail',
            style: SpringSliderStyle.particleTrail,
            onChanged: set
          )
        )
      ),
      _Demo('Arc Slider', 'Sweep the arc', () => _StateDemo<double>(initial:0.5,builder:(v,set)=>SpringSlider(value:v,label:'Arc',style:SpringSliderStyle.arcSlider,onChanged:set))),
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
      _Demo('Heart Rating', 'Tap or slide', () => _StateDemo<int>(initial:3,builder:(v,set)=>SpringRating(value:v,style:SpringRatingStyle.hearts,onChanged:set))),
      _Demo('Mood Rating', 'Tap or slide', () => _StateDemo<int>(initial:3,builder:(v,set)=>SpringRating(value:v,style:SpringRatingStyle.moodFaces,onChanged:set))),
      _Demo('Signal Rating', 'Tap or slide', () => _StateDemo<int>(initial:3,builder:(v,set)=>SpringRating(value:v,style:SpringRatingStyle.signalBars,onChanged:set))),
      _Demo('Gem Rating', 'Tap or slide', () => _StateDemo<int>(initial:3,builder:(v,set)=>SpringRating(value:v,style:SpringRatingStyle.gems,onChanged:set))),
      _Demo('Rating Stars', 'Drag the stars', () => _StateDemo<int>(initial:3,builder:(v,set)=>SpringRatingStars(value:v,onChanged:set))),
      _Demo('Glass Lens Rating', 'Slide the lens', () => _StateDemo<int>(initial:3,builder:(v,set)=>SpringRating(value:v,style:SpringRatingStyle.glassLens,onChanged:set))),
      _Demo('Liquid Fill Stars', 'Stars fill up', () => _StateDemo<int>(initial:3,builder:(v,set)=>SpringRating(value:v,style:SpringRatingStyle.liquidFillStars,onChanged:set))),
      _Demo('Orbit Stars', 'Satellites orbit', () => _StateDemo<int>(initial:3,builder:(v,set)=>SpringRating(value:v,style:SpringRatingStyle.orbitStars,onChanged:set))),
      _Demo('Gooey Stars', 'Stretch and snap', () => _StateDemo<int>(initial:3,builder:(v,set)=>SpringRating(value:v,style:SpringRatingStyle.gooeyStars,onChanged:set))),
      _Demo('Confetti Rating', 'Rate with confetti', () => _StateDemo<int>(initial:3,builder:(v,set)=>SpringRating(value:v,style:SpringRatingStyle.confettiRating,onChanged:set))),
      _Demo(
        'Emoji Morph Rating',
        'Faces morph',
        () => _StateDemo<int>(
          initial: 3,
          builder: (v, set) => SpringRating(
            value: v,
            style: SpringRatingStyle.emojiMorph,
            labels: const [
              'Awful',
              'Bad',
              'Okay',
              'Good',
              'Great'
            ],
            onChanged: set
          )
        )
      ),
      _Demo('Star Bounce Rating', 'Stars hop, shadows shrink', () => _StateDemo<int>(initial:3,builder:(v,set)=>SpringRating(value:v,style:SpringRatingStyle.starBounce,onChanged:set))),
      _Demo('Score Pill Rating', 'Slide the score pill', () => _StateDemo<int>(initial:3,builder:(v,set)=>SpringRating(value:v,style:SpringRatingStyle.scorePill,onChanged:set))),
      _Demo('Mood Gauge Rating', 'Drag the needle', () => _StateDemo<int>(initial:3,builder:(v,set)=>SpringRating(value:v,style:SpringRatingStyle.moodGauge,onChanged:set))),
      _Demo('Score Fly Rating', 'Star flies to average', () => _StateDemo<int>(initial:3,builder:(v,set)=>SpringRating(value:v,style:SpringRatingStyle.scoreFly,onChanged:set))),
      _Demo('Rating Tags', 'Pick your tags', () => _StateDemo<int>(initial:3,builder:(v,set)=>SpringRating(value:v,style:SpringRatingStyle.ratingTags,onChanged:set))),
      _Demo('Score Wheel Rating', 'Flick the drum', () => _StateDemo<int>(initial:3,builder:(v,set)=>SpringRating(value:v,style:SpringRatingStyle.scoreWheel,onChanged:set))),
      _Demo('Half Stars Rating', 'Drag for half stars', () => _StateDemo<int>(initial:3,builder:(v,set)=>SpringRating(value:v,style:SpringRatingStyle.halfStars,onChanged:set))),
      _Demo('Mood Slider Rating', 'Slide your mood', () => _StateDemo<int>(initial:3,builder:(v,set)=>SpringRating(value:v,style:SpringRatingStyle.moodSlider,onChanged:set))),
      _Demo('Review Bars Rating', 'Live review summary', () => _StateDemo<int>(initial:3,builder:(v,set)=>SpringRating(value:v,style:SpringRatingStyle.reviewBars,onChanged:set))),
      _Demo('Thanks Morph Rating', '5 stars morph to Thanks', () => _StateDemo<int>(initial:3,builder:(v,set)=>SpringRating(value:v,style:SpringRatingStyle.thanksMorph,onChanged:set))),
    ],
  ),
  _Category(
    name: 'Inputs',
    blurb: 'Only modern animated inputs',
    icon: Icons.keyboard_rounded,
    demos: [
      _Demo('Floating Glass Field', 'Tap field · label floats up & shrinks', () => SpringModernInput(style:SpringInputStyle.floatingGlass,onChanged:(_ ){})),
      _Demo('Neon Border Field', 'Focus · gradient border flows & glows', () => SpringModernInput(style:SpringInputStyle.neonBorder,onChanged:(_ ){})),
      _Demo('Underline Morph Field', 'Focus · stub line stretches full width', () => SpringModernInput(style:SpringInputStyle.underlineMorph,onChanged:(_ ){})),
      _Demo('Search Expand Field', 'Tap tune · pill widens, filter chips open', () => SpringModernInput(style:SpringInputStyle.searchExpand,onChanged:(_ ){})),
      _Demo('Password Vault Field', 'Type · 4 strength bars fill, eye reveals', () => SpringModernInput(style:SpringInputStyle.passwordVault,onChanged:(_ ){})),
      _Demo('OTP Morph Field', 'Type 6 digits · boxes lift, then Verified', () => SpringModernInput(style:SpringInputStyle.otpMorph,onChanged:(_ ){})),
      _Demo('PIN Glass Pad', 'Tap glass keys · 4 dots grow as PIN fills', () => SpringModernInput(style:SpringInputStyle.pinPad,onChanged:(_ ){})),
      _Demo('Phone Country Field', 'Tap code · glass selector unfolds', () => SpringModernInput(style:SpringInputStyle.phoneCountry,onChanged:(_ ){})),
      _Demo('Tag Cloud Input', 'Type + Add tag · tap a chip to remove it', () => SpringModernInput(style:SpringInputStyle.tagCloud,onChanged:(_ ){})),
      _Demo('Chat Glass Composer', 'Type a message · mic morphs into send', () => SpringModernInput(style:SpringInputStyle.chatGlass,onChanged:(_ ){})),
      _Demo('Email Verify Field', 'Type a valid email · outline morphs to check', () => SpringModernInput(style:SpringInputStyle.emailVerify,onChanged:(_ ){})),
      _Demo('Counter Ring Field', 'Type up to 120 · ring & count fill together', () => SpringModernInput(style:SpringInputStyle.counterRing,onChanged:(_ ){})),
      _Demo('Dropdown Glass Select', 'Tap field · options unfold, chevron flips', () => SpringModernInput(style:SpringInputStyle.dropdownGlass,onChanged:(_ ){})),
      _Demo('Card Field', 'Type number · groups in 4s on the live card', () => SpringModernInput(style:SpringInputStyle.cardField,onChanged:(_ ){})),
      _Demo('Address Suggest Field', 'Focus & type · suggestions stagger in', () => SpringModernInput(style:SpringInputStyle.addressSuggest,onChanged:(_ ){})),
      _Demo('Voice Wave Input', 'Tap mic · waveform dances, stop fills text', () => SpringModernInput(style:SpringInputStyle.voiceWave,onChanged:(_ ){})),
      _Demo('Color Swatch Input', 'Tap a swatch · it grows, hex code updates', () => SpringModernInput(style:SpringInputStyle.colorSwatch,onChanged:(_ ){})),
      _Demo('Floating Label Glass', 'Focus · label rises, hint stays', () => SpringModernInput(style:SpringInputStyle.floatingLabelGlass,onChanged:(_ ){})),
      _Demo('Underline Grow Field', 'Tap anywhere · line grows from tap point', () => SpringModernInput(style:SpringInputStyle.underlineGrow,onChanged:(_ ){})),
      _Demo('Glow Border Field', 'Focus · glass border blooms with light', () => SpringModernInput(style:SpringInputStyle.glowBorder,onChanged:(_ ){})),
      _Demo('Live Validation Field', 'Type email · red hint, then green check', () => SpringModernInput(style:SpringInputStyle.liveValidation,onChanged:(_ ){})),
      _Demo('Password Reveal Field', 'Tap eye · dots become letters', () => SpringModernInput(style:SpringInputStyle.passwordReveal,onChanged:(_ ){})),
      _Demo('Char Counter Pink', 'Type past 30 · ring turns pink', () => SpringModernInput(style:SpringInputStyle.charCounterPink,onChanged:(_ ){})),
      _Demo('Date Mask Field', 'Type date · slashes appear automatically', () => SpringModernInput(style:SpringInputStyle.dateMask,onChanged:(_ ){})),
    ],
  ),
  _Category(
    name: 'Date & Time Pickers',
    blurb: 'Date first, then schedule, then time',
    icon: Icons.calendar_month_rounded,
    demos: [
      _Demo('Liquid Glass Calendar', 'Tap or slide a range · Done morphs', () => const LiquidGlassCalendar()),
      _Demo('Date Range Glass', 'Tap start then end · slide across rows', () => SpringDateTimePicker(style:SpringDateTimeStyle.rangeGlass,onChanged:(_ ){})),
      _Demo('Wheel Date Picker', 'Spin 3D drums · weekday updates live', () => SpringDateTimePicker(style:SpringDateTimeStyle.wheelDate,onChanged:(_ ){})),
      _Demo('Week Strip Picker', 'Swipe strip · tapped day lifts and tilts', () => SpringDateTimePicker(style:SpringDateTimeStyle.weekStrip,onChanged:(_ ){})),
      _Demo('Month Year Picker', 'Tap month · page flips, year rolls', () => SpringDateTimePicker(style:SpringDateTimeStyle.monthYear,onChanged:(_ ){})),
      _Demo('Quick Date Chips', 'Tap a shortcut · same-size text chips', () => SpringDateTimePicker(style:SpringDateTimeStyle.quickChips,onChanged:(_ ){})),
      _Demo('Glass Capsule Calendar', 'Tap capsule · morphs open, Done drains', () => SpringDateTimePicker(style:SpringDateTimeStyle.capsuleMorph,onChanged:(_ ){})),
      _Demo('Lens Glide Calendar', 'Tap a date · glass lens glides over', () => SpringDateTimePicker(style:SpringDateTimeStyle.lensGlide,onChanged:(_ ){})),
      _Demo('Page Curl Calendar', 'Drag the page · flips like real paper', () => SpringDateTimePicker(style:SpringDateTimeStyle.pageCurl,onChanged:(_ ){})),
      _Demo('Tear-Off Calendar', 'Pull the sheet · rips along the perforation', () => SpringDateTimePicker(style:SpringDateTimeStyle.tearOff,onChanged:(_ ){})),
      _Demo('Spiral Flip Calendar', 'Drag page up · flips over the rings', () => SpringDateTimePicker(style:SpringDateTimeStyle.spiralFlip,onChanged:(_ ){})),
      _Demo('Orbit Date', 'Drag the orbit · day swings to the front', () => SpringDateTimePicker(style:SpringDateTimeStyle.orbitDate,onChanged:(_ ){})),
      _Demo('Origami Month', 'Unfold creased panels · month lies flat', () => SpringDateTimePicker(style:SpringDateTimeStyle.origamiMonth,onChanged:(_ ){})),
      _Demo('Arch Week Picker', 'Slide · days ride an arch', () => SpringDateTimePicker(style:SpringDateTimeStyle.archWeek,onChanged:(_ ){})),
      _Demo('Cylinder Drum Date', 'Spin · 3D drum, rubber ends', () => SpringDateTimePicker(style:SpringDateTimeStyle.cylinderDrum,onChanged:(_ ){})),
      _Demo('Schedule Picker', 'Same-size day cards · small time chips', () => const SchedulePicker()),
      _Demo('Time Slot Grid', 'Tap a slot · full slots are struck through', () => SpringDateTimePicker(style:SpringDateTimeStyle.slotGrid,onChanged:(_ ){})),
      _Demo('Alarm Repeat Picker', 'Tap weekdays · bell swings', () => SpringDateTimePicker(style:SpringDateTimeStyle.alarmRepeat,onChanged:(_ ){})),
      _Demo('Drag Timeline', 'Drag fixed block · your durations', () => SpringDateTimePicker(style:SpringDateTimeStyle.dragTimeline,durations:const [0.5,1,1.5,2],onChanged:(_ ){})),
      _Demo('Clock Dial Picker', 'Minute-by-minute · hour follows', () => SpringDateTimePicker(style:SpringDateTimeStyle.clockDial,onChanged:(_ ){})),
      _Demo('Time Wheel Picker', 'Spin 3D drums · hour / 5-min steps / AM-PM', () => SpringDateTimePicker(style:SpringDateTimeStyle.timeWheel,onChanged:(_ ){})),
      _Demo('Duration Picker', 'Spin drums · knob rides the bar, end time updates', () => SpringDateTimePicker(style:SpringDateTimeStyle.duration,onChanged:(_ ){})),
      _Demo('Liquid Ruler Dial', 'Drag ruler · liquid sloshes', () => SpringDateTimePicker(style:SpringDateTimeStyle.rulerDial,onChanged:(_ ){})),
      _Demo('Sun Moon Sky Arc', 'Drag or tap sky · real dawn to night', () => SpringDateTimePicker(style:SpringDateTimeStyle.skyArc,onChanged:(_ ){})),
      _Demo('Sundial Time', 'Drag the sun · shadow points to the hour', () => SpringDateTimePicker(style:SpringDateTimeStyle.sundial,onChanged:(_ ){})),
      _Demo('Water Clock', 'Drag the surface · level reads the time', () => SpringDateTimePicker(style:SpringDateTimeStyle.waterClock,onChanged:(_ ){})),
      _Demo('Hour Minute Morph Clock', 'Short hour creeps · long minute turns', () => SpringDateTimePicker(style:SpringDateTimeStyle.hourMinuteMorph,onChanged:(_ ){})),
      _Demo('Flip Clock Time', 'Step 15 min · shaded flip cards', () => SpringDateTimePicker(style:SpringDateTimeStyle.flipClock,onChanged:(_ ){})),
      _Demo('Odometer Duration', 'Step · digit columns roll', () => SpringDateTimePicker(style:SpringDateTimeStyle.odometer,onChanged:(_ ){})),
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
                builder: (context) => SpringActionButton(
                  label: 'Open sheet',
                  icon: Icons.keyboard_arrow_up_rounded,
                  onTap: () => showSpringSheet(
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
      _Demo('Orbit Button', 'Tap it', () => SpringOrbitButton(label:'Launch',icon:Icons.rocket_launch_rounded,onTap:(){})),
      _Demo('Ripple Fill Button', 'Tap anywhere', () => SpringRippleFillButton(label:'Continue',onTap:(){})),
      _Demo(
        'Split Action Button',
        'Tap the chevron',
        () => SpringSplitActionButton(
          label: 'Save',
          onTap: () {},
          actions: const [
            SpringButtonAction(
              icon: Icons.copy_rounded,
              label: 'Save a copy'
            )
          ],
          onSelected: (_) {}
        )
      ),
      _Demo('Count Stepper Button', 'Change guests', () => _StateDemo<int>(initial:2,builder:(v,set)=>SpringCountStepperButton(value:v,label:'Guests',onChanged:set))),
      _Demo(
        'Expand FAB Button',
        'Open it',
        () => SpringExpandFabButton(
          actions: const [
            SpringButtonAction(
              icon: Icons.camera_alt_rounded,
              label: 'Camera'
            ),
            SpringButtonAction(
              icon: Icons.photo_rounded,
              label: 'Photo'
            )
          ],
          onSelected: (_) {}
        )
      ),
      _Demo(
        'Progress Ring Button',
        'Tap to advance',
        () => _StateDemo<double>(
          initial: 0.65,
          builder: (v, set) => SpringProgressRingButton(
            progress: v,
            label: 'Downloading',
            onTap: () => set(v >= 1 ? 0.2 : (v + 0.2).clamp(0, 1))
          )
        )
      ),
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
      _Demo('Menu Close Icon', 'Tap it', () => _StateDemo<bool>(initial:false,builder:(v,set)=>SpringMenuCloseIcon(isOpen:v,onChanged:set))),
      _Demo('Play Pause Icon', 'Tap it', () => _StateDemo<bool>(initial:false,builder:(v,set)=>SpringPlayPauseIcon(isPlaying:v,onChanged:set))),
      _Demo('Heart Burst Icon', 'Tap it', () => _StateDemo<bool>(initial:false,builder:(v,set)=>SpringHeartBurstIcon(isLiked:v,onChanged:set))),
      _Demo('Volume Mute Icon', 'Tap it', () => _StateDemo<bool>(initial:false,builder:(v,set)=>SpringVolumeMuteIcon(isMuted:v,onChanged:set))),
      _Demo('Sun Moon Icon', 'Tap it', () => _StateDemo<bool>(initial:false,builder:(v,set)=>SpringSunMoonIcon(isDark:v,onChanged:set))),
      _Demo('Plus Minus Icon', 'Tap it', () => _StateDemo<bool>(initial:false,builder:(v,set)=>SpringPlusMinusIcon(isExpanded:v,onChanged:set))),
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
      _Demo('Coverflow Dock', 'Drag and snap', () => CoverflowDock(onChanged: (_) {})),
      _Demo('Morphing Toolbar', 'Switch modes', () => MorphingToolbar(onAction: (_, __) {})),
      _Demo('Scroll-Hide Toolbar', 'Scroll inside', () => const ScrollHideToolbar()),
      _Demo('Command Palette Bar', 'Tap to search commands', () => CommandPaletteBar(onCommand: (_) {})),
      _Demo('Morphing Edit Toolbar', 'Tap + to expand editing grid', () => MorphingEditToolbar(onAction: (_) {})),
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
      _Demo('Swipe Action Row', 'Swipe both ways', () => const SwipeActionRow()),
      _Demo('Expandable Timeline List', 'Tap a stop', () => ExpandableTimelineList(onChanged: (_) {})),
      _Demo('Sticky Section List', 'Scroll inside', () => StickySectionList(onSelected: (_) {})),
      _Demo('Multi-Select List', 'Select items', () => MultiSelectList(onChanged: (_) {})),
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
      _Demo(
        'Stepper Progress',
        'Tap a step',
        () => _StateDemo<int>(
          initial: 1,
          builder: (v, set) => SpringStepperProgress(
            currentStep: v,
            totalSteps: 4,
            labels: const [
              'Cart',
              'Address',
              'Payment',
              'Done'
            ],
            onStepTap: set
          )
        )
      ),
      _Demo('Skeleton Shimmer', 'Loading', () => const SpringSkeletonShimmer(lines:3)),
      _Demo('Status Banner', 'Dismiss it', () => SpringStatusBanner(type:SpringStatusType.success,title:'Saved',message:'Your changes are live',onDismiss:(){})),
      _Demo(
        'Circular Progress',
        'Tap to advance',
        () => _StateDemo<double>(
          initial: 0.65,
          builder: (v, set) => GestureDetector(
            onTap: () => set(v >= 1 ? 0.2 : (v + 0.2).clamp(0, 1)),
            child: SpringCircularProgress(
              value: v,
              label: 'Uploading'
            )
          )
        )
      ),
      _Demo(
        'Satisfaction Gauge',
        'Drag the slider below',
        () => _StateDemo<double>(
          initial: 0.7,
          builder: (v, set) => Column(
            children: [
              SpringSatisfactionGauge(
                value: v,
                label: 'Satisfaction'
              ),
              Slider(
                value: v,
                onChanged: set
              )
            ]
          )
        )
      ),
      _Demo('Warning Banner', 'Dismiss it', () => SpringStatusBanner(type:SpringStatusType.warning,title:'Check connection',message:'You are offline',onDismiss:(){})),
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
      _Demo('Area Chart Scrub', 'Drag to scrub', () => const AreaChartScrub()),
      _Demo('Radial Progress Rings', 'Tap a legend', () => const RadialProgressRings()),
      _Demo('Stacked Bar Chart', 'Tap a day', () => const StackedBarChart()),
      _Demo('Radar Chart Pulse', 'Toggle Now/Before', () => const RadarChartPulse()),
      _Demo('Number Ticker Delta', 'Tap + / −', () => const NumberTickerDelta()),
      _Demo('Candlestick Chart', 'Drag across', () => const CandlestickChart()),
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
      _Demo('Swipe Action Card', 'Drag sideways', () => const SwipeActionCard()),
      _Demo('Ticket Stub Card', 'Tap to flip', () => const TicketStubCard()),
      _Demo('Credit Card Flip', 'Tap to flip', () => const CreditCardFlip()),
      _Demo('Product Card Add', 'Tap Add', () => const ProductCardAdd()),
      _Demo('Notification Stack Card', 'Tap to fan open', () => const NotificationStackCard()),
      _Demo('Pricing Plan Card', 'Toggle yearly', () => const PricingPlanCard()),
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
      _Demo('Comet Trail Loader', 'Tap it', () => const CometTrailLoader()),
      _Demo('Liquid Blob Loader', 'Tap it', () => const LiquidBlobLoader()),
      _Demo('Domino Wave Loader', 'Tap it', () => const DominoWaveLoader()),
      _Demo('Hourglass Flip Loader', 'Tap it', () => const HourglassFlipLoader()),
      _Demo('Segment Progress Loader', 'Tap it', () => const SegmentProgressLoader()),
      _Demo('Gyroscope Rings Loader', 'Tap it', () => const GyroscopeRingsLoader()),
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
      _Demo('Glass Prism Card', 'Drag to tilt', () => const GlassPrismCard()),
      _Demo('Magnetic Letters', 'Drag across', () => const MagneticLetters()),
      _Demo('Ink Bloom Surface', 'Tap anywhere', () => const InkBloomSurface()),
      _Demo('Neon Grid Horizon', 'Drag to steer', () => const NeonGridHorizon()),
      _Demo('Firefly Field', 'Tap to gather', () => const FireflyField()),
      _Demo('Kaleidoscope Wheel', 'Drag in a circle', () => const KaleidoscopeWheel()),
    ],
  ),
  _Category(
    name: 'Micro Animations',
    blurb: 'Scene stories + 6 live widgets',
    icon: Icons.movie_filter_rounded,
    demos: [
      _Demo('Add to Cart Scene', 'Product flies to cart',
          () => const SpringMicroAnimation(scene: SpringMicroScene.addToCart)),
      _Demo('Save Wishlist Scene', 'Heart pops, count up',
          () => const SpringMicroAnimation(scene: SpringMicroScene.saveWishlist)),
      _Demo('Secure Checkout Scene', 'Encrypts to verified',
          () => const SpringMicroAnimation(scene: SpringMicroScene.secureCheckout)),
      _Demo('Track Order Scene', 'Route draws to door',
          () => const SpringMicroAnimation(scene: SpringMicroScene.trackOrder)),
      _Demo('Out for Delivery Scene', 'Van drives across',
          () => const SpringMicroAnimation(scene: SpringMicroScene.outForDelivery)),
      _Demo('Package Delivered Scene', 'Parachute drop',
          () => const SpringMicroAnimation(scene: SpringMicroScene.packageDelivered)),
      _Demo('Discount Tag Scene', 'Tag swings, lights up',
          () => const SpringMicroAnimation(scene: SpringMicroScene.discountTag)),
      _Demo('Price Drop Scene', '249 to 199',
          () => const SpringMicroAnimation(scene: SpringMicroScene.priceDrop)),
      _Demo('Clip Coupon Scene', 'Scissors clip it',
          () => const SpringMicroAnimation(scene: SpringMicroScene.clipCoupon)),
      _Demo('Payment Success Scene', 'Card pays, check pops',
          () => const SpringMicroAnimation(scene: SpringMicroScene.paymentSuccess)),
      _Demo('Easy Returns Scene', 'Refund issued',
          () => const SpringMicroAnimation(scene: SpringMicroScene.easyReturns)),
      _Demo('Heart Beat Scene', 'ECG at 72 BPM',
          () => const SpringMicroAnimation(scene: SpringMicroScene.heartBeat)),
      _Demo('Pill Pop Scene', 'Capsules to bottle',
          () => const SpringMicroAnimation(scene: SpringMicroScene.pillPop)),
      _Demo('DNA Spin Scene', 'Helix analysing',
          () => const SpringMicroAnimation(scene: SpringMicroScene.dnaSpin)),
      _Demo('Syringe Fill Scene', 'Dose fills up',
          () => const SpringMicroAnimation(scene: SpringMicroScene.syringeFill)),
      _Demo('Temp Rise Scene', 'Rises to 98.6',
          () => const SpringMicroAnimation(scene: SpringMicroScene.tempRise)),
      _Demo('Doctor Call Scene', 'Video call connects',
          () => const SpringMicroAnimation(scene: SpringMicroScene.doctorCall)),
      _Demo('Lab Spin Scene', 'Centrifuge spinning',
          () => const SpringMicroAnimation(scene: SpringMicroScene.labSpin)),
      _Demo('Cross Build Scene', 'Cross assembles',
          () => const SpringMicroAnimation(scene: SpringMicroScene.crossBuild)),
      _Demo('Breath Bloom Scene', 'Breathe with flower',
          () => const SpringMicroAnimation(scene: SpringMicroScene.breathBloom)),
      _Demo('Step Ring Scene', 'Ring fills to goal',
          () => const SpringMicroAnimation(scene: SpringMicroScene.stepRing)),
      _Demo('Receipt Print Scene', 'Prints, then tears',
          () => const SpringMicroAnimation(scene: SpringMicroScene.receiptPrint)),
      _Demo('Brew Live Widget', 'Pour fills cup 0-240g',
          () => const SpringLiveWidget(style: SpringLiveWidgetStyle.brew)),
      _Demo('Line B Live Widget', 'Train station to station',
          () => const SpringLiveWidget(style: SpringLiveWidgetStyle.lineB)),
      _Demo('Calm Live Widget', 'Inhale, hold, exhale',
          () => const SpringLiveWidget(style: SpringLiveWidgetStyle.calm)),
      _Demo('Fern Live Widget', 'Grows as moisture rises',
          () => const SpringLiveWidget(style: SpringLiveWidgetStyle.fern)),
      _Demo('Tempo Live Widget', 'Metronome at 120 BPM',
          () => const SpringLiveWidget(style: SpringLiveWidgetStyle.tempo)),
      _Demo('Tide Live Widget', 'Sailboat rides the swell',
          () => const SpringLiveWidget(style: SpringLiveWidgetStyle.tide)),
    ],
  ),
  _Category(
    name: 'Feed Motion',
    blurb: 'Tilt shine, clip charts, morph, refresh, OTP, snackbars',
    icon: Icons.dynamic_feed_rounded,
    demos: [
      _Demo('Tilt Shine Card', 'Drag across · 9 shine finishes, parallax, spin',
          () => const _FeedDemo(kind: 'tilt')),
      _Demo('Clip Reveal Chart', 'Drag to scrub · 17 chart types',
          () => const _FeedDemo(kind: 'chart')),
      _Demo('Expandable Morph Card', 'Tap to morph · fullscreen/dialog/sheet/custom',
          () => const _FeedDemo(kind: 'expand')),
      _Demo('Pull Refresh Motion', 'Pull down · 3 motions × 10 indicators',
          () => const _FeedDemo(kind: 'pull')),
      _Demo('Feed OTP Styles', 'Tap keypad · enter 1234 · 10 styles',
          () => const _FeedDemo(kind: 'otp')),
      _Demo('Snackbar Style Gallery', 'Swipe away · all 36 styles inline',
          () => const _FeedDemo(kind: 'snack')),
    ],
  ),
];

/// Copyable usage snippet for every demo, keyed by demo title.
const Map<String, String> _demoSnippets = {
  'Liquid Glass Nav Bar': r'''LiquidGlassNavBar(
  items: const [
    NavItem(Icons.home_rounded, 'Home'),
    NavItem(Icons.route_rounded, 'Route'),
    NavItem(Icons.notifications_rounded, 'Alerts', badge: 3),
    NavItem(Icons.person_rounded, 'Profile'),
  ],
  index: _index,
  onChanged: (i) => setState(() => _index = i),
  // color: Colors.teal, height: 72, iconSize: 26,
)''',
  'Floating Pill Nav': r'''FloatingPillNavBar(
  items: const [
    NavItem(Icons.home_rounded, 'Home'),
    NavItem(Icons.route_rounded, 'Route'),
    NavItem(Icons.notifications_rounded, 'Alerts', badge: 3),
    NavItem(Icons.person_rounded, 'Profile'),
  ],
  index: _index,
  onChanged: (i) => setState(() => _index = i),
  // color: Colors.teal, height: 72, iconSize: 26,
)''',
  'Dot Indicator Nav': r'''DotIndicatorNavBar(
  items: const [
    NavItem(Icons.home_rounded, 'Home'),
    NavItem(Icons.route_rounded, 'Route'),
    NavItem(Icons.notifications_rounded, 'Alerts', badge: 3),
    NavItem(Icons.person_rounded, 'Profile'),
  ],
  index: _index,
  onChanged: (i) => setState(() => _index = i),
  // color: Colors.teal, height: 72, iconSize: 26,
)''',
  'Center FAB Nav': r'''CenterFabNavBar(
  items: const [
    NavItem(Icons.home_rounded, 'Home'),
    NavItem(Icons.route_rounded, 'Route'),
    NavItem(Icons.notifications_rounded, 'Alerts', badge: 3),
    NavItem(Icons.person_rounded, 'Profile'),
  ],
  index: _index,
  onChanged: (i) => setState(() => _index = i),
  onCenterTap: () {},
  // color: Colors.teal, height: 72, iconSize: 26,
)''',
  'Label Nav Bar': r'''LabelNavBar(
  items: const [
    NavItem(Icons.home_rounded, 'Home'),
    NavItem(Icons.route_rounded, 'Route'),
    NavItem(Icons.notifications_rounded, 'Alerts', badge: 3),
    NavItem(Icons.person_rounded, 'Profile'),
  ],
  index: _index,
  onChanged: (i) => setState(() => _index = i),
  // color: Colors.teal, height: 72, iconSize: 26,
)''',
  'Side Rail Nav': r'''SideRailNav(
  items: const [
    NavItem(Icons.home_rounded, 'Home'),
    NavItem(Icons.route_rounded, 'Route'),
    NavItem(Icons.notifications_rounded, 'Alerts', badge: 3),
    NavItem(Icons.person_rounded, 'Profile'),
  ],
  index: _index,
  onChanged: (i) => setState(() => _index = i),
  // color: Colors.teal, height: 72, iconSize: 26,
)''',
  'Scroll Shrink Nav': r'''ScrollShrinkNavBar(
  items: const [
    NavItem(Icons.home_rounded, 'Home'),
    NavItem(Icons.route_rounded, 'Route'),
    NavItem(Icons.notifications_rounded, 'Alerts', badge: 3),
    NavItem(Icons.person_rounded, 'Profile'),
  ],
  index: _index,
  onChanged: (i) => setState(() => _index = i),
  minimized: false,
  onSearchTap: () {},
  // color: Colors.teal, height: 72, iconSize: 26,
)''',
  'Gooey Center Nav': r'''GooeyCenterNavBar(
  items: const [
    NavItem(Icons.home_rounded, 'Home'),
    NavItem(Icons.route_rounded, 'Route'),
    NavItem(Icons.notifications_rounded, 'Alerts', badge: 3),
    NavItem(Icons.person_rounded, 'Profile'),
  ],
  index: _index,
  onChanged: (i) => setState(() => _index = i),
  actions: const [NavAction(Icons.camera_alt_rounded, 'Camera')],
  // color: Colors.teal, height: 72, iconSize: 26,
)''',
  'Sagging Ball Nav': r'''SaggingBallNavBar(
  items: const [
    NavItem(Icons.home_rounded, 'Home'),
    NavItem(Icons.route_rounded, 'Route'),
    NavItem(Icons.notifications_rounded, 'Alerts', badge: 3),
    NavItem(Icons.person_rounded, 'Profile'),
  ],
  index: _index,
  onChanged: (i) => setState(() => _index = i),
  // color: Colors.teal, height: 72, iconSize: 26,
)''',
  'Wavy Nav Bar': r'''WavyNavBar(
  items: const [
    NavItem(Icons.home_rounded, 'Home'),
    NavItem(Icons.route_rounded, 'Route'),
    NavItem(Icons.notifications_rounded, 'Alerts', badge: 3),
    NavItem(Icons.person_rounded, 'Profile'),
  ],
  index: _index,
  onChanged: (i) => setState(() => _index = i),
  // color: Colors.teal, height: 72, iconSize: 26,
)''',
  'Pogo Nav Bar': r'''PogoNavBar(
  items: const [
    NavItem(Icons.home_rounded, 'Home'),
    NavItem(Icons.route_rounded, 'Route'),
    NavItem(Icons.notifications_rounded, 'Alerts', badge: 3),
    NavItem(Icons.person_rounded, 'Profile'),
  ],
  index: _index,
  onChanged: (i) => setState(() => _index = i),
  // color: Colors.teal, height: 72, iconSize: 26,
)''',
  'Magnetic Nav Bar': r'''MagneticNavBar(
  items: const [
    NavItem(Icons.home_rounded, 'Home'),
    NavItem(Icons.route_rounded, 'Route'),
    NavItem(Icons.notifications_rounded, 'Alerts', badge: 3),
    NavItem(Icons.person_rounded, 'Profile'),
  ],
  index: _index,
  onChanged: (i) => setState(() => _index = i),
  // color: Colors.teal, height: 72, iconSize: 26,
)''',
  'Ink Wipe Nav Bar': r'''InkWipeNavBar(
  items: const [
    NavItem(Icons.home_rounded, 'Home'),
    NavItem(Icons.route_rounded, 'Route'),
    NavItem(Icons.notifications_rounded, 'Alerts', badge: 3),
    NavItem(Icons.person_rounded, 'Profile'),
  ],
  index: _index,
  onChanged: (i) => setState(() => _index = i),
  // color: Colors.teal, height: 72, iconSize: 26,
)''',
  'Dynamic Island Nav': r'''DynamicIslandNavBar(
  items: const [
    NavItem(Icons.home_rounded, 'Home'),
    NavItem(Icons.route_rounded, 'Route'),
    NavItem(Icons.notifications_rounded, 'Alerts', badge: 3),
    NavItem(Icons.person_rounded, 'Profile'),
  ],
  index: _index,
  onChanged: (i) => setState(() => _index = i),
  // color: Colors.teal, height: 72, iconSize: 26,
)''',
  'Orbit Nav': r'''OrbitNavBar(
  items: const [
    NavItem(Icons.home_rounded, 'Home'),
    NavItem(Icons.route_rounded, 'Route'),
    NavItem(Icons.notifications_rounded, 'Alerts', badge: 3),
    NavItem(Icons.person_rounded, 'Profile'),
  ],
  index: _index,
  onChanged: (i) => setState(() => _index = i),
  // color: Colors.teal, height: 72, iconSize: 26,
)''',
  'Elastic Rope Nav': r'''ElasticRopeNavBar(
  items: const [
    NavItem(Icons.home_rounded, 'Home'),
    NavItem(Icons.route_rounded, 'Route'),
    NavItem(Icons.notifications_rounded, 'Alerts', badge: 3),
    NavItem(Icons.person_rounded, 'Profile'),
  ],
  index: _index,
  onChanged: (i) => setState(() => _index = i),
  // color: Colors.teal, height: 72, iconSize: 26,
)''',
  'Liquid Split Nav': r'''LiquidSplitNavBar(
  items: const [
    NavItem(Icons.home_rounded, 'Home'),
    NavItem(Icons.route_rounded, 'Route'),
    NavItem(Icons.notifications_rounded, 'Alerts', badge: 3),
    NavItem(Icons.person_rounded, 'Profile'),
  ],
  index: _index,
  onChanged: (i) => setState(() => _index = i),
  // color: Colors.teal, height: 72, iconSize: 26,
)''',
  'Particle Trail Nav': r'''ParticleTrailNavBar(
  items: const [
    NavItem(Icons.home_rounded, 'Home'),
    NavItem(Icons.route_rounded, 'Route'),
    NavItem(Icons.notifications_rounded, 'Alerts', badge: 3),
    NavItem(Icons.person_rounded, 'Profile'),
  ],
  index: _index,
  onChanged: (i) => setState(() => _index = i),
  // color: Colors.teal, height: 72, iconSize: 26,
)''',
  'Minimal Luxury Nav': r'''NextGenNavBar(items:items,index:_index,style:NextGenNavStyle.minimalLuxury,onChanged:(i)=>setState(()=>_index=i))''',
  'Hop Nav': r'''NextGenNavBar(items:items,index:_index,style:NextGenNavStyle.hop,onChanged:(i)=>setState(()=>_index=i))''',
  'Liquid Notch Nav': r'''NextGenNavBar(items:items,index:_index,style:NextGenNavStyle.liquidNotch,onChanged:(i)=>setState(()=>_index=i))''',
  'Wave Indicator Nav': r'''NextGenNavBar(items:items,index:_index,style:NextGenNavStyle.waveIndicator,onChanged:(i)=>setState(()=>_index=i))''',
  'Layered Card Nav': r'''NextGenNavBar(items:items,index:_index,style:NextGenNavStyle.layeredCard,onChanged:(i)=>setState(()=>_index=i))''',
  'Morphing Blob Nav': r'''NextGenNavBar(items:items,index:_index,style:NextGenNavStyle.morphingBlob,onChanged:(i)=>setState(()=>_index=i))''',
  'Cyber Neon Nav': r'''NextGenNavBar(items:items,index:_index,style:NextGenNavStyle.cyberNeon,onChanged:(i)=>setState(()=>_index=i))''',
  'Orbit Navigation': r'''NextGenNavBar(items:items,index:_index,style:NextGenNavStyle.orbitNavigation,onChanged:(i)=>setState(()=>_index=i))''',
  'Segmented Dynamic Nav': r'''NextGenNavBar(items:items,index:_index,style:NextGenNavStyle.segmentedDynamic,onChanged:(i)=>setState(()=>_index=i))''',
  'Glass Capsule Nav': r'''NextGenNavBar(items:items,index:_index,style:NextGenNavStyle.glassCapsule,onChanged:(i)=>setState(()=>_index=i))''',
  'Magnetic Dock Nav': r'''NextGenNavBar(items:items,index:_index,style:NextGenNavStyle.magneticDock,onChanged:(i)=>setState(()=>_index=i))''',
  'Liquid Floating Nav': r'''NextGenNavBar(items:items,index:_index,style:NextGenNavStyle.liquidFloating,onChanged:(i)=>setState(()=>_index=i))''',
  'Liquid Tabs': r'''LiquidTabs(
  labels: const ['Overview', 'Activity', 'Profile'],
  index: _index,
  onChanged: (i) => setState(() => _index = i),
)''',
  'Directional Tabs': r'''DirectionalTabs()''',
  'Top Segment': r'''TopSegmentNav(
  labels: const ['Overview', 'Activity', 'Profile'],
  index: _index,
  onChanged: (i) => setState(() => _index = i),
)''',
  'Tap Pill Glide': r'''TapPillGlide()''',
  'Liquid Lens Tabs': r'''LiquidLensTabs(
  labels: const ['Overview', 'Activity', 'Profile'],
  index: _index,
  onChanged: (i) => setState(() => _index = i),
  // color: Colors.teal, height: 56,
)''',
  'Gooey Tabs': r'''GooeyTabs(
  labels: const ['Overview', 'Activity', 'Profile'],
  index: _index,
  onChanged: (i) => setState(() => _index = i),
  // color: Colors.teal, height: 56,
)''',
  'Underline Morph Tabs': r'''UnderlineMorphTabs(
  labels: const ['Overview', 'Activity', 'Profile'],
  index: _index,
  onChanged: (i) => setState(() => _index = i),
  // color: Colors.teal, height: 56,
)''',
  'Icon Expand Tabs': r'''IconExpandTabs(
  items: const [
    NavItem(Icons.home_rounded, 'Home'),
    NavItem(Icons.route_rounded, 'Route'),
    NavItem(Icons.person_rounded, 'Profile'),
  ],
  index: _index,
  onChanged: (i) => setState(() => _index = i),
)''',
  'Pill Slide Tabs': r'''PillSlideTabs(
  labels: const ['Overview', 'Activity', 'Profile'],
  index: _index,
  onChanged: (i) => setState(() => _index = i),
  // color: Colors.teal, height: 56,
)''',
  'Segmented Glass Tabs': r'''SegmentedGlassTabs(
  labels: const ['Overview', 'Activity', 'Profile'],
  index: _index,
  onChanged: (i) => setState(() => _index = i),
  // color: Colors.teal, height: 56,
)''',
  'Magnetic Snap Tabs': r'''MagneticSnapTabs(
  labels: const ['Overview', 'Activity', 'Profile'],
  index: _index,
  onChanged: (i) => setState(() => _index = i),
  // color: Colors.teal, height: 56,
)''',
  'Wave Fill Tabs': r'''WaveFillTabs(
  labels: const ['Overview', 'Activity', 'Profile'],
  index: _index,
  onChanged: (i) => setState(() => _index = i),
  // color: Colors.teal, height: 56,
)''',
  'Orbit Dot Tabs': r'''OrbitDotTabs(
  labels: const ['Overview', 'Activity', 'Profile'],
  index: _index,
  onChanged: (i) => setState(() => _index = i),
  // color: Colors.teal, height: 56,
)''',
  'Flip 3D Tabs': r'''Flip3DTabs(
  labels: const ['Overview', 'Activity', 'Profile'],
  index: _index,
  onChanged: (i) => setState(() => _index = i),
  // color: Colors.teal, height: 56,
)''',
  'Elastic Rope Tabs': r'''ElasticRopeTabs(
  labels: const ['Overview', 'Activity', 'Profile'],
  index: _index,
  onChanged: (i) => setState(() => _index = i),
  // color: Colors.teal, height: 56,
)''',
  'Particle Burst Tabs': r'''ParticleBurstTabs(
  labels: const ['Overview', 'Activity', 'Profile'],
  index: _index,
  onChanged: (i) => setState(() => _index = i),
  // color: Colors.teal, height: 56,
)''',
  'Text Scramble Tabs': r'''TextScrambleTabs(
  labels: const ['Overview', 'Activity', 'Profile'],
  index: _index,
  onChanged: (i) => setState(() => _index = i),
  // color: Colors.teal, height: 56,
)''',
  'Glassy Tabs V7': r'''GlassyTabsV7(labels:const ['Overview','Activity','Profile'],index:_index,onChanged:(i)=>setState(()=>_index=i))''',
  'Glassy Tabs V5': r'''GlassyTabsV5(labels:const ['Overview','Activity','Profile'],index:_index,onChanged:(i)=>setState(()=>_index=i))''',
  'Magnetic Dock': r'''MagneticDock()''',
  'Expanding Action Bar': r'''ExpandingActionBar()''',
  'Radial Menu': r'''RadialMenu()''',
  'Gooey FAB Menu': r'''GooeyFabMenu()''',
  'Quick Search': r'''QuickSearchExpand()''',
  'Origin Menu': r'''OriginMenu()''',
  'Spring Launch Pin': r'''SpringLaunchPin()''',
  'Elastic Drawer': r'''ElasticDrawer()''',
  'Swipe Delete Row': r'''SwipeDeleteRow( title: 'Saturday extra trip', subtitle: 'Dec 19 · 8:00 AM · Route 4', trailing: '2h', )''',
  'Reorder Stops': r'''ReorderStops()''',
  'Pagination Pill': r'''PaginationPill(page: _page, total: 8, onChanged: (p) {})''',
  'Accordion Reveal': r'''AccordionReveal()''',
  'Overscroll Cascade': r'''OverscrollCascade()''',
  'Power Dial Toggle': r'''SpringToggle(
  value: _on,
  style: SpringToggleStyle.powerDial,
  onChanged: (v) => setState(() => _on = v),
)''',
  'Day / Night Toggle': r'''SpringToggle(
  value: _on,
  style: SpringToggleStyle.dayNight,
  onChanged: (v) => setState(() => _on = v),
)''',
  'Liquid Fill Toggle': r'''SpringToggle(
  value: _on,
  style: SpringToggleStyle.liquidFill,
  onChanged: (v) => setState(() => _on = v),
  // color: Colors.teal,
)''',
  'Page Flip Toggle': r'''SpringToggle(
  value: _on,
  style: SpringToggleStyle.pageFlip,
  onChanged: (v) => setState(() => _on = v),
  // color: Colors.teal,
)''',
  'Bouncy Hop Toggle': r'''SpringToggle(
  value: _on,
  style: SpringToggleStyle.bouncyHop,
  onChanged: (v) => setState(() => _on = v),
  // color: Colors.teal,
)''',
  'Dot Matrix Toggle': r'''SpringToggle(
  value: _on,
  style: SpringToggleStyle.dotMatrix,
  onChanged: (v) => setState(() => _on = v),
  // color: Colors.teal,
)''',
  'Coin Roll Toggle': r'''SpringToggle(
  value: _on,
  style: SpringToggleStyle.coinRoll,
  onChanged: (v) => setState(() => _on = v),
  // color: Colors.teal,
)''',
  'Orbit Knob Toggle': r'''SpringToggle(
  value: _on,
  style: SpringToggleStyle.orbitKnob,
  onChanged: (v) => setState(() => _on = v),
  // color: Colors.teal,
)''',
  'Neon Glow Toggle': r'''SpringToggle(
  value: _on,
  style: SpringToggleStyle.neonGlow,
  onChanged: (v) => setState(() => _on = v),
  // color: Colors.teal,
)''',
  'Skeu Metal Toggle': r'''SpringToggle(
  value: _on,
  style: SpringToggleStyle.skeuMetal,
  onChanged: (v) => setState(() => _on = v),
  // color: Colors.teal,
)''',
  'Emoji Face Toggle': r'''SpringToggle(
  value: _on,
  style: SpringToggleStyle.emojiFace,
  onChanged: (v) => setState(() => _on = v),
  // color: Colors.teal,
)''',
  'Stretch Pill Toggle': r'''SpringToggle(
  value: _on,
  style: SpringToggleStyle.stretchPill,
  onChanged: (v) => setState(() => _on = v),
  // color: Colors.teal,
)''',
  'Check Morph Toggle': r'''SpringToggle(
  value: _on,
  style: SpringToggleStyle.checkMorph,
  onChanged: (v) => setState(() => _on = v),
  // color: Colors.teal,
)''',
  'Aurora Ring Toggle': r'''SpringToggle(
  value: _on,
  style: SpringToggleStyle.auroraRing,
  onChanged: (v) => setState(() => _on = v),
  // color: Colors.teal,
)''',
  'Heartbeat Toggle': r'''SpringToggle(
  value: _on,
  style: SpringToggleStyle.heartbeatPulse,
  onChanged: (v) => setState(() => _on = v),
  // color: Colors.teal,
)''',
  'Magnet Snap Toggle': r'''SpringToggle(
  value: _on,
  style: SpringToggleStyle.magnetSnap,
  onChanged: (v) => setState(() => _on = v),
  // color: Colors.teal,
)''',
  'Liquid Blob Toggle': r'''SpringToggle(
  value: _on,
  style: SpringToggleStyle.liquidBlobSplit,
  onChanged: (v) => setState(() => _on = v),
  // color: Colors.teal,
)''',
  'Day Arc Toggle': r'''SpringToggle(
  value: _on,
  style: SpringToggleStyle.dayArc,
  onChanged: (v) => setState(() => _on = v),
  // color: Colors.teal,
)''',
  'Lock Toggle': r'''SpringToggle(
  value: _on,
  style: SpringToggleStyle.lockUnlock,
  onChanged: (v) => setState(() => _on = v),
  // color: Colors.teal,
)''',
  'Volume Bars Toggle': r'''SpringToggle(
  value: _on,
  style: SpringToggleStyle.volumeBars,
  onChanged: (v) => setState(() => _on = v),
  // color: Colors.teal,
)''',
  'Confetti Pop Toggle': r'''SpringToggle(
  value: _on,
  style: SpringToggleStyle.confettiPop,
  onChanged: (v) => setState(() => _on = v),
  // color: Colors.teal,
)''',
  'Eclipse Toggle': r'''SpringToggle(
  value: _on,
  style: SpringToggleStyle.eclipse,
  onChanged: (v) => setState(() => _on = v),
  // color: Colors.teal,
)''',
  'Liquid Fill Checkbox': r'''SpringCheckbox(
  value: _checked,
  style: SpringCheckboxStyle.liquidFill,
  label: 'Accept terms',
  onChanged: (v) => setState(() => _checked = v),
)''',
  'Elastic Snap Checkbox': r'''SpringCheckbox(
  value: _checked,
  style: SpringCheckboxStyle.elasticSnap,
  label: 'Accept terms',
  onChanged: (v) => setState(() => _checked = v),
)''',
  'Ripple Select Checkbox': r'''SpringCheckbox(
  value: _checked,
  style: SpringCheckboxStyle.rippleSelect,
  label: 'Accept terms',
  onChanged: (v) => setState(() => _checked = v),
)''',
  'Border Chase Checkbox': r'''SpringCheckbox(
  value: _checked,
  style: SpringCheckboxStyle.borderChase,
  label: 'Accept terms',
  onChanged: (v) => setState(() => _checked = v),
)''',
  'Task Complete Checkbox': r'''SpringCheckbox(
  value: _checked,
  style: SpringCheckboxStyle.taskComplete,
  label: 'Accept terms',
  onChanged: (v) => setState(() => _checked = v),
)''',
  'Radio Bloom': r'''RadioBloom()''',
  'Pill Stepper': r'''QuantityStepper(
  value: _qty,
  style: QuantityStepperStyle.pill,
  onChanged: (v) => setState(() => _qty = v),
)''',
  'Rolling Stepper': r'''QuantityStepper(
  value: _qty,
  style: QuantityStepperStyle.rolling,
  onChanged: (v) => setState(() => _qty = v),
)''',
  'Expand Stepper': r'''QuantityStepper(
  value: _qty,
  style: QuantityStepperStyle.expand,
  onChanged: (v) => setState(() => _qty = v),
)''',
  'Velocity Tilt Slider': r'''VelocityTiltSlider()''',
  'Detent Scrubber': r'''DetentScrubber()''',
  'Equalizer Volume': r'''EqualizerVolume()''',
  'Liquid Rating': r'''LiquidRating()''',
  'Star Cascade': r'''StarCascade()''',
  'Liquid Glass Calendar': r'''LiquidGlassCalendar()''',
  'Schedule Picker': r'''SchedulePicker()''',
  'Floating Glass Field': r'''SpringModernInput(style: SpringInputStyle.floatingGlass, onChanged: (v) {})''',
  'Neon Border Field': r'''SpringModernInput(style: SpringInputStyle.neonBorder, onChanged: (v) {})''',
  'Underline Morph Field': r'''SpringModernInput(style: SpringInputStyle.underlineMorph, onChanged: (v) {})''',
  'Search Expand Field': r'''SpringModernInput(style: SpringInputStyle.searchExpand, onChanged: (v) {})''',
  'Password Vault Field': r'''SpringModernInput(style: SpringInputStyle.passwordVault, onChanged: (v) {})''',
  'OTP Morph Field': r'''SpringModernInput(style: SpringInputStyle.otpMorph, onChanged: (v) {})''',
  'PIN Glass Pad': r'''SpringModernInput(style: SpringInputStyle.pinPad, onChanged: (v) {})''',
  'Phone Country Field': r'''SpringModernInput(style: SpringInputStyle.phoneCountry, onChanged: (v) {})''',
  'Tag Cloud Input': r'''SpringModernInput(style: SpringInputStyle.tagCloud, onChanged: (v) {})''',
  'Chat Glass Composer': r'''SpringModernInput(style: SpringInputStyle.chatGlass, onChanged: (v) {})''',
  'Email Verify Field': r'''SpringModernInput(style: SpringInputStyle.emailVerify, onChanged: (v) {})''',
  'Counter Ring Field': r'''SpringModernInput(style: SpringInputStyle.counterRing, onChanged: (v) {})''',
  'Dropdown Glass Select': r'''SpringModernInput(style: SpringInputStyle.dropdownGlass, onChanged: (v) {})''',
  'Card Field': r'''SpringModernInput(style: SpringInputStyle.cardField, onChanged: (v) {})''',
  'Address Suggest Field': r'''SpringModernInput(style: SpringInputStyle.addressSuggest, onChanged: (v) {})''',
  'Voice Wave Input': r'''SpringModernInput(style: SpringInputStyle.voiceWave, onChanged: (v) {})''',
  'Color Swatch Input': r'''SpringModernInput(style: SpringInputStyle.colorSwatch, onChanged: (v) {})''',
  'Floating Label Glass': r'''SpringModernInput(style: SpringInputStyle.floatingLabelGlass, onChanged: (v) {})''',
  'Underline Grow Field': r'''SpringModernInput(style: SpringInputStyle.underlineGrow, onChanged: (v) {})''',
  'Glow Border Field': r'''SpringModernInput(style: SpringInputStyle.glowBorder, onChanged: (v) {})''',
  'Live Validation Field': r'''SpringModernInput(style: SpringInputStyle.liveValidation, onChanged: (v) {})''',
  'Password Reveal Field': r'''SpringModernInput(style: SpringInputStyle.passwordReveal, onChanged: (v) {})''',
  'Char Counter Pink': r'''SpringModernInput(style: SpringInputStyle.charCounterPink, onChanged: (v) {})''',
  'Date Mask Field': r'''SpringModernInput(style: SpringInputStyle.dateMask, onChanged: (v) {})''',
  'Stepper Glass Stepper': r'''SpringModernInput(style: SpringInputStyle.stepperGlass, onChanged: (v) {})''',
  'Date Range Glass': r'''SpringDateTimePicker(style: SpringDateTimeStyle.rangeGlass, onChanged: (d) {})''',
  'Wheel Date Picker': r'''SpringDateTimePicker(style: SpringDateTimeStyle.wheelDate, onChanged: (d) {})''',
  'Clock Dial Picker': r'''SpringDateTimePicker(style: SpringDateTimeStyle.clockDial, onChanged: (d) {})''',
  'Time Wheel Picker': r'''SpringDateTimePicker(style: SpringDateTimeStyle.timeWheel, onChanged: (d) {})''',
  'Week Strip Picker': r'''SpringDateTimePicker(style: SpringDateTimeStyle.weekStrip, onChanged: (d) {})''',
  'Month Year Picker': r'''SpringDateTimePicker(style: SpringDateTimeStyle.monthYear, onChanged: (d) {})''',
  'Duration Picker': r'''SpringDateTimePicker(style: SpringDateTimeStyle.duration, onChanged: (d) {})''',
  'Quick Date Chips': r'''SpringDateTimePicker(style: SpringDateTimeStyle.quickChips, onChanged: (d) {})''',
  'Time Slot Grid': r'''SpringDateTimePicker(style: SpringDateTimeStyle.slotGrid, onChanged: (d) {})''',
  'Alarm Repeat Picker': r'''SpringDateTimePicker(style: SpringDateTimeStyle.alarmRepeat, onChanged: (d) {})''',
  'Glass Capsule Calendar': r'''SpringDateTimePicker(style: SpringDateTimeStyle.capsuleMorph, onChanged: (d) {})''',
  'Lens Glide Calendar': r'''SpringDateTimePicker(style: SpringDateTimeStyle.lensGlide, onChanged: (d) {})''',
  'Page Curl Calendar': r'''SpringDateTimePicker(style: SpringDateTimeStyle.pageCurl, onChanged: (d) {})''',
  'Tear-Off Calendar': r'''SpringDateTimePicker(style: SpringDateTimeStyle.tearOff, onChanged: (d) {})''',
  'Spiral Flip Calendar': r'''SpringDateTimePicker(style: SpringDateTimeStyle.spiralFlip, onChanged: (d) {})''',
  'Orbit Date': r'''SpringDateTimePicker(style: SpringDateTimeStyle.orbitDate, onChanged: (d) {})''',
  'Origami Month': r'''SpringDateTimePicker(style: SpringDateTimeStyle.origamiMonth, onChanged: (d) {})''',
  'Arch Week Picker': r'''SpringDateTimePicker(style: SpringDateTimeStyle.archWeek, onChanged: (d) {})''',
  'Cylinder Drum Date': r'''SpringDateTimePicker(style: SpringDateTimeStyle.cylinderDrum, onChanged: (d) {})''',
  'Drag Timeline': r'''SpringDateTimePicker(style: SpringDateTimeStyle.dragTimeline, durations: [0.5, 1, 1.5, 2], onChanged: (d) {})''',
  'Liquid Ruler Dial': r'''SpringDateTimePicker(style: SpringDateTimeStyle.rulerDial, onChanged: (d) {})''',
  'Sun Moon Sky Arc': r'''SpringDateTimePicker(style: SpringDateTimeStyle.skyArc, onChanged: (d) {})''',
  'Sundial Time': r'''SpringDateTimePicker(style: SpringDateTimeStyle.sundial, onChanged: (d) {})''',
  'Water Clock': r'''SpringDateTimePicker(style: SpringDateTimeStyle.waterClock, onChanged: (d) {})''',
  'Hour Minute Morph Clock': r'''SpringDateTimePicker(style: SpringDateTimeStyle.hourMinuteMorph, onChanged: (d) {})''',
  'Flip Clock Time': r'''SpringDateTimePicker(style: SpringDateTimeStyle.flipClock, onChanged: (d) {})''',
  'Odometer Duration': r'''SpringDateTimePicker(style: SpringDateTimeStyle.odometer, onChanged: (d) {})''',
  'Button Styles 2026': r'''SpringButton(
  label: 'Get started',
  style: SpringButtonStyle.liquidGlass,
  onTap: () {},
)''',
  'App Button': r'''ButtonDemo()''',
  'Split Confirm': r'''SplitConfirm()''',
  'Slide to Confirm': r'''SlideToConfirm()''',
  'Hold to Confirm': r'''HoldToConfirm()''',
  'Magnetic Button': r'''MagneticButton()''',
  'Button to Progress': r'''ButtonToProgress()''',
  'Copy to Check': r'''CopyToCheck()''',
  'Bottom Sheet': r'''Builder(
  builder: (context) => SpringActionButton(
    label: 'Open sheet',
    icon: Icons.keyboard_arrow_up_rounded,
    onTap: () => showSpringSheet(
      context,
      title: 'Choose a trip',
      builder: (context) => const SchedulePicker(),
      …)''',
  'Morph Blob Button': r'''MorphBlobButton()''',
  'Add to Cart Fly': r'''AddToCartFly()''',
  'Shine Sweep Button': r'''ShineSweepButton()''',
  'Snow Cap Button': r'''Padding( padding: EdgeInsets.only(top: 16), child: SnowCapButton(), )''',
  'Bell Ring': r'''BellRing()''',
  'Bookmark Morph': r'''BookmarkMorph(saved: _saved, onTap: () {})''',
  'Share Morph': r'''ShareMorph()''',
  'Play / Pause Morph': r'''PlayPauseMorph(playing: _playing, onTap: () {})''',
  'Double Tap Heart': r'''DoubleTapHeart()''',
  'Liquid Heart': r'''LiquidHeart()''',
  'Magnetic Save': r'''MagneticSave()''',
  'Pull-Cord Bulb': r'''PullCordThemeSwitch(isDark: _dark, onToggle: () {})''',
  'Live Island': r'''LiveIsland()''',
  'Reaction Dock': r'''ReactionDock()''',
  'Toast Stack': r'''ToastStack()''',
  'Undo Countdown': r'''UndoCountdown()''',
  'Face ID Unlock': r'''FaceIdUnlock()''',
  'Dynamic Call': r'''DynamicCall()''',
  'Empty / Error State': r'''EmptyErrorState()''',
  'Offline Banner': r'''OfflineBanner()''',
  'Success Badge': r'''SuccessBadge()''',
  'Confetti Cannon': r'''ConfettiCannon()''',
  'Donut Chart': r'''DonutChart()''',
  'Bar Chart Grow': r'''BarChartGrow()''',
  'Heatmap Calendar': r'''HeatmapCalendar()''',
  'Sparkline Tile': r'''Row(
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
        title: 'On-time …)''',
  'Spring Gauge': r'''SpringGauge()''',
  'Booking Stepper': r'''BookingStepper()''',
  'Live Download': r'''LiveDownloadButton()''',
  'Balance + Family Split': r'''PassBalanceSplit()''',
  'Price Breakdown': r'''FareBreakdown()''',
  'Countdown Ring': r'''CountdownRing()''',
  'Live Route Timeline': r'''LiveRouteTimeline()''',
  'Flip Clock': r'''FlipClock()''',
  'Battery Charge': r'''BatteryCharge()''',
  'Slot Odometer': r'''SlotOdometer()''',
  'Profile Card': r'''GuardianProfileCard()''',
  'Avatar Stack': r'''StudentAvatarStack()''',
  'Bento Summary': r'''BentoTripSummary()''',
  'Swap Route Card': r'''SwapRouteCard()''',
  'Stacked Card Deck': r'''StackedCardDeck()''',
  'Holographic Tilt': r'''HoloTiltCard()''',
  'Aurora Mesh Card': r'''AuroraMeshCard()''',
  'Spotlight Card': r'''SpotlightCard()''',
  'Gradient Beam Card': r'''GradientBeamCard()''',
  'Shared Morph Card': r'''SharedMorphCard()''',
  'Parallax Header': r'''ParallaxHeader()''',
  'Particle Gift Card': r'''ParticleGiftCard()''',
  'Skeleton → Card': r'''SkeletonTripCard()''',
  'Loader Pack': r'''LoaderPack()''',
  'Typing Dots': r'''TypingDots()''',
  'Pulse Rings': r'''PulseRings()''',
  'Breathing AI Orb': r'''BreathingOrb()''',
  'AI Thinking': r'''AiThinking()''',
  'Pull Refresh Orb': r'''PullRefreshOrb()''',
  'Micro Board 56': r'''MicroBoard56()''',
  'Particle Field': r'''ParticleField()''',
  'Liquid Wave Ring': r'''LiquidWaveRing()''',
  'Text Scramble': r'''TextScramble()''',
  'Marquee Ticker': r'''MarqueeTicker()''',
  'Orbit Avatars': r'''OrbitAvatars()''',
  'Ripple Tap': r'''RippleTapSurface()''',
  'Starfield Warp': r'''StarfieldWarp()''',
  'Fractal Spiral': r'''FractalSpiral()''',
  'Voice Waveform': r'''VoiceWaveform()''',
  'Circular Text': r'''CircularTextBadge()''',
  'Magnetic Dot Grid': r'''MagneticDotGrid()''',
  'Gradient Avatar Ring': r'''GradientAvatarRing()''',
  'Neon Route': r'''NeonRoute()''',
  'Coverflow Dock': r'''CoverflowDock(onChanged: (_) {}''',
  'Morphing Toolbar': r'''MorphingToolbar(onAction: (_, __) {}''',
  'Scroll-Hide Toolbar': r'''const ScrollHideToolbar(''',
  'Command Palette Bar': r'''CommandPaletteBar(onCommand: (_) {}''',
  'Morphing Edit Toolbar': r'''MorphingEditToolbar(onAction: (_) {}''',
  'Swipe Action Row': r'''const SwipeActionRow(''',
  'Expandable Timeline List': r'''ExpandableTimelineList(onChanged: (_) {}''',
  'Sticky Section List': r'''StickySectionList(onSelected: (_) {}''',
  'Multi-Select List': r'''MultiSelectList(onChanged: (_) {}''',
  'Magnetic Check': r"""const _CheckboxDemo(style: SpringCheckboxStyle.magnetic, label: 'Magnetic Check')""",
  'Flip 3D Check': r"""const _CheckboxDemo(style: SpringCheckboxStyle.flip3d, label: 'Flip 3D Check')""",
  'Shape Shift Check': r"""const _CheckboxDemo(style: SpringCheckboxStyle.shapeShift, label: 'Shape Shift Check')""",
  'Gooey Check': r"""const _CheckboxDemo(style: SpringCheckboxStyle.gooey, label: 'Gooey Check')""",
  'Neon Trace Check': r"""const _CheckboxDemo(style: SpringCheckboxStyle.neonTrace, label: 'Neon Trace Check')""",
  'Stamp Check': r"""const _CheckboxDemo(style: SpringCheckboxStyle.stamp, label: 'Stamp Check')""",
  'Orbit Radio': r'''_StateDemo<String>(
  initial: 'a',
  builder: (v, set) => Column(
    children: [
      SpringRadio<String>(
        value: 'a',
        groupValue: v,
        label: 'Option A',
        style: SpringRadioStyle.orbit,
        onChanged: (x) => set(x!)
      ),
      SpringRadio<String>(
        value: 'b',
        groupValue: v,
        label: 'Option B',
        style: SpringRadioStyle.orbit,
        onChanged: (x) => set(x!)
      )
    ]
  )''',
  'Eclipse Radio': r'''_StateDemo<String>(
  initial: 'a',
  builder: (v, set) => Column(
    children: [
      SpringRadio<String>(
        value: 'a',
        groupValue: v,
        label: 'Option A',
        style: SpringRadioStyle.eclipse,
        onChanged: (x) => set(x!)
      ),
      SpringRadio<String>(
        value: 'b',
        groupValue: v,
        label: 'Option B',
        style: SpringRadioStyle.eclipse,
        onChanged: (x) => set(x!)
      )
    ]
  )''',
  'Sonar Radio': r'''_StateDemo<String>(
  initial: 'a',
  builder: (v, set) => Column(
    children: [
      SpringRadio<String>(
        value: 'a',
        groupValue: v,
        label: 'Option A',
        style: SpringRadioStyle.sonar,
        onChanged: (x) => set(x!)
      ),
      SpringRadio<String>(
        value: 'b',
        groupValue: v,
        label: 'Option B',
        style: SpringRadioStyle.sonar,
        onChanged: (x) => set(x!)
      )
    ]
  )''',
  'Morph Pill Radio': r'''_StateDemo<String>(
  initial: 'a',
  builder: (v, set) => Column(
    children: [
      SpringRadio<String>(
        value: 'a',
        groupValue: v,
        label: 'Option A',
        style: SpringRadioStyle.morphPill,
        onChanged: (x) => set(x!)
      ),
      SpringRadio<String>(
        value: 'b',
        groupValue: v,
        label: 'Option B',
        style: SpringRadioStyle.morphPill,
        onChanged: (x) => set(x!)
      )
    ]
  )''',
  'Confetti Check': r"""const _CheckboxDemo(style: SpringCheckboxStyle.confettiCheck, label: 'Confetti Check')""",
  'Draw Path Check': r"""const _CheckboxDemo(style: SpringCheckboxStyle.drawPathCheck, label: 'Draw Path Check')""",
  'Star Burst Check': r"""const _CheckboxDemo(style: SpringCheckboxStyle.starBurstCheck, label: 'Star Burst Check')""",
  'Liquid Drop Radio': r'''_StateDemo<String>(
  initial: 'a',
  builder: (v, set) => Column(
    children: [
      SpringRadio<String>(
        value: 'a',
        groupValue: v,
        label: 'Option A',
        style: SpringRadioStyle.liquidDropRadio,
        onChanged: (x) => set(x!)
      ),
      SpringRadio<String>(
        value: 'b',
        groupValue: v,
        label: 'Option B',
        style: SpringRadioStyle.liquidDropRadio,
        onChanged: (x) => set(x!)
      )
    ]
  )''',
  'Elastic Band Radio': r'''_StateDemo<String>(
  initial: 'a',
  builder: (v, set) => Column(
    children: [
      SpringRadio<String>(
        value: 'a',
        groupValue: v,
        label: 'Option A',
        style: SpringRadioStyle.elasticBandRadio,
        onChanged: (x) => set(x!)
      ),
      SpringRadio<String>(
        value: 'b',
        groupValue: v,
        label: 'Option B',
        style: SpringRadioStyle.elasticBandRadio,
        onChanged: (x) => set(x!)
      )
    ]
  )''',
  'Wave Ring Radio': r'''_StateDemo<String>(
  initial: 'a',
  builder: (v, set) => Column(
    children: [
      SpringRadio<String>(
        value: 'a',
        groupValue: v,
        label: 'Option A',
        style: SpringRadioStyle.waveRingRadio,
        onChanged: (x) => set(x!)
      ),
      SpringRadio<String>(
        value: 'b',
        groupValue: v,
        label: 'Option B',
        style: SpringRadioStyle.waveRingRadio,
        onChanged: (x) => set(x!)
      )
    ]
  )''',
  'Dial Stepper': r'''const _QuantityDemo(style: QuantityStepperStyle.dial''',
  'Split Stepper': r'''const _QuantityDemo(style: QuantityStepperStyle.split''',
  'Ticker Stepper': r'''const _QuantityDemo(style: QuantityStepperStyle.ticker''',
  'Elastic Mercury Stepper': r'''QuantityStepper(
  value: _qty,
  style: QuantityStepperStyle.elasticMercury,
  onChanged: (v) => setState(() => _qty = v),
)''',
  'Coin Stack Stepper': r'''QuantityStepper(
  value: _qty,
  style: QuantityStepperStyle.coinStack,
  onChanged: (v) => setState(() => _qty = v),
)''',
  'Stretch Drag Stepper': r'''QuantityStepper(
  value: _qty,
  style: QuantityStepperStyle.stretchDrag,
  onChanged: (v) => setState(() => _qty = v),
)''',
  'Blur Roll Stepper': r'''QuantityStepper(
  value: _qty,
  style: QuantityStepperStyle.blurRoll,
  onChanged: (v) => setState(() => _qty = v),
)''',
  'Liquid Fill Stepper': r'''QuantityStepper(
  value: _qty,
  style: QuantityStepperStyle.liquidFillStepper,
  onChanged: (v) => setState(() => _qty = v),
)''',
  'Orbit Stepper': r'''QuantityStepper(
  value: _qty,
  style: QuantityStepperStyle.orbitStepper,
  onChanged: (v) => setState(() => _qty = v),
)''',
  'Hold Repeat Stepper': r'''QuantityStepper(
  value: _qty,
  style: QuantityStepperStyle.holdRepeat,
  onChanged: (v) => setState(() => _qty = v),
)''',
  'Morph Add Stepper': r'''QuantityStepper(
  value: _qty,
  style: QuantityStepperStyle.morphAdd,
  onChanged: (v) => setState(() => _qty = v),
)''',
  'Wave Number Stepper': r'''QuantityStepper(
  value: _qty,
  style: QuantityStepperStyle.waveNumber,
  onChanged: (v) => setState(() => _qty = v),
)''',
  'Glass Lens Stepper': r'''QuantityStepper(
  value: _qty,
  style: QuantityStepperStyle.glassLens,
  onChanged: (v) => setState(() => _qty = v),
)''',
  'Scroll Picker Stepper': r'''QuantityStepper(
  value: _qty,
  style: QuantityStepperStyle.scrollPicker,
  onChanged: (v) => setState(() => _qty = v),
)''',
  'Quick Presets Stepper': r'''QuantityStepper(
  value: _qty,
  style: QuantityStepperStyle.quickPresets,
  onChanged: (v) => setState(() => _qty = v),
)''',
  'Stock Selector Stepper': r'''QuantityStepper(
  value: _qty,
  style: QuantityStepperStyle.stockSelector,
  onChanged: (v) => setState(() => _qty = v),
)''',
  'Case Unit Stepper': r'''QuantityStepper(
  value: _qty,
  style: QuantityStepperStyle.caseUnit,
  onChanged: (v) => setState(() => _qty = v),
)''',
  'Aurora Slider': r'''_StateDemo<double>(initial:0.5,builder:(v,set)=>SpringSlider(value:v,label:'Aurora',style:SpringSliderStyle.aurora,onChanged:set)''',
  'Ruler Slider': r'''_StateDemo<double>(initial:0.5,builder:(v,set)=>SpringSlider(value:v,label:'Ruler',style:SpringSliderStyle.ruler,onChanged:set)''',
  'Orb Slider': r'''_StateDemo<double>(initial:0.5,builder:(v,set)=>SpringSlider(value:v,label:'Orb',style:SpringSliderStyle.orb,onChanged:set)''',
  'Wave Slider': r'''_StateDemo<double>(initial:0.5,builder:(v,set)=>SpringSlider(value:v,label:'Wave',style:SpringSliderStyle.wave,onChanged:set)''',
  'Liquid Glass Slider': r'''SpringSlider(
  value: _value,
  label: 'Liquid Glass',
  style: SpringSliderStyle.liquidGlass,
  onChanged: (v) => setState(() => _value = v),
)''',
  'Gooey Slider': r'''SpringSlider(
  value: _value,
  label: 'Gooey',
  style: SpringSliderStyle.gooey,
  onChanged: (v) => setState(() => _value = v),
)''',
  'Wave Tide Slider': r'''SpringSlider(
  value: _value,
  label: 'Wave Tide',
  style: SpringSliderStyle.waveTide,
  onChanged: (v) => setState(() => _value = v),
)''',
  'Magnetic Snap Slider': r'''SpringSlider(
  value: _value,
  label: 'Magnetic Snap',
  style: SpringSliderStyle.magneticSnap,
  onChanged: (v) => setState(() => _value = v),
)''',
  'Neon Glow Slider': r'''SpringSlider(
  value: _value,
  label: 'Neon Glow',
  style: SpringSliderStyle.neonGlow,
  onChanged: (v) => setState(() => _value = v),
)''',
  'Bubble Pop Slider': r'''SpringSlider(
  value: _value,
  label: 'Bubble Pop',
  style: SpringSliderStyle.bubblePop,
  onChanged: (v) => setState(() => _value = v),
)''',
  'Range Dual Slider': r'''SpringSlider(
  value: _start,
  endValue: _end,
  label: 'Range',
  style: SpringSliderStyle.rangeDual,
  onChanged: (v) => setState(() => _start = v),
  onRangeChanged: (start, end) =>
      setState(() { _start = start; _end = end; }),
)''',
  'Vertical Glass Slider': r'''SpringSlider(
  value: _value,
  label: 'Vertical Glass',
  style: SpringSliderStyle.verticalGlass,
  onChanged: (v) => setState(() => _value = v),
)''',
  'Elastic Rope Slider': r'''SpringSlider(
  value: _value,
  label: 'Elastic Rope',
  style: SpringSliderStyle.elasticRope,
  onChanged: (v) => setState(() => _value = v),
)''',
  'Particle Trail Slider': r'''SpringSlider(
  value: _value,
  label: 'Particle Trail',
  style: SpringSliderStyle.particleTrail,
  onChanged: (v) => setState(() => _value = v),
)''',
  'Arc Slider': r'''SpringSlider(
  value: _value,
  label: 'Arc',
  style: SpringSliderStyle.arcSlider,
  onChanged: (v) => setState(() => _value = v),
)''',
  'Heart Rating': r'''_StateDemo<int>(initial:3,builder:(v,set)=>SpringRating(value:v,style:SpringRatingStyle.hearts,onChanged:set)''',
  'Mood Rating': r'''_StateDemo<int>(initial:3,builder:(v,set)=>SpringRating(value:v,style:SpringRatingStyle.moodFaces,onChanged:set)''',
  'Signal Rating': r'''_StateDemo<int>(initial:3,builder:(v,set)=>SpringRating(value:v,style:SpringRatingStyle.signalBars,onChanged:set)''',
  'Gem Rating': r'''_StateDemo<int>(initial:3,builder:(v,set)=>SpringRating(value:v,style:SpringRatingStyle.gems,onChanged:set)''',
  'Rating Stars': r'''_StateDemo<int>(initial:3,builder:(v,set)=>SpringRatingStars(value:v,onChanged:set)''',
  'Glass Lens Rating': r'''SpringRating(value:_rating,style:SpringRatingStyle.glassLens,onChanged:(v)=>setState(()=>_rating=v))''',
  'Liquid Fill Stars': r'''SpringRating(value:_rating,style:SpringRatingStyle.liquidFillStars,onChanged:(v)=>setState(()=>_rating=v))''',
  'Orbit Stars': r'''SpringRating(value:_rating,style:SpringRatingStyle.orbitStars,onChanged:(v)=>setState(()=>_rating=v))''',
  'Gooey Stars': r'''SpringRating(value:_rating,style:SpringRatingStyle.gooeyStars,onChanged:(v)=>setState(()=>_rating=v))''',
  'Confetti Rating': r'''SpringRating(value:_rating,style:SpringRatingStyle.confettiRating,onChanged:(v)=>setState(()=>_rating=v))''',
  'Emoji Morph Rating': r'''SpringRating(value:_rating,style:SpringRatingStyle.emojiMorph,labels:const ['Awful','Bad','Okay','Good','Great'],onChanged:(v)=>setState(()=>_rating=v))''',
  'Thanks Morph Rating': r'''SpringRating(value:_rating,style:SpringRatingStyle.thanksMorph,onChanged:(v)=>setState(()=>_rating=v))''',
  'Review Bars Rating': r'''SpringRating(value:_rating,style:SpringRatingStyle.reviewBars,onChanged:(v)=>setState(()=>_rating=v))''',
  'Mood Slider Rating': r'''SpringRating(value:_rating,style:SpringRatingStyle.moodSlider,onChanged:(v)=>setState(()=>_rating=v))''',
  'Half Stars Rating': r'''SpringRating(value:_rating,style:SpringRatingStyle.halfStars,onChanged:(v)=>setState(()=>_rating=v))''',
  'Score Wheel Rating': r'''SpringRating(value:_rating,style:SpringRatingStyle.scoreWheel,onChanged:(v)=>setState(()=>_rating=v))''',
  'Rating Tags': r'''SpringRating(value:_rating,style:SpringRatingStyle.ratingTags,onChanged:(v)=>setState(()=>_rating=v))''',
  'Score Fly Rating': r'''SpringRating(value:_rating,style:SpringRatingStyle.scoreFly,onChanged:(v)=>setState(()=>_rating=v))''',
  'Mood Gauge Rating': r'''SpringRating(value:_rating,style:SpringRatingStyle.moodGauge,onChanged:(v)=>setState(()=>_rating=v))''',
  'Score Pill Rating': r'''SpringRating(value:_rating,style:SpringRatingStyle.scorePill,onChanged:(v)=>setState(()=>_rating=v))''',
  'Star Bounce Rating': r'''SpringRating(value:_rating,style:SpringRatingStyle.starBounce,onChanged:(v)=>setState(()=>_rating=v))''',
  'Orbit Button': r'''SpringOrbitButton(label:'Launch',icon:Icons.rocket_launch_rounded,onTap:(){}''',
  'Ripple Fill Button': r'''SpringRippleFillButton(label:'Continue',onTap:(){}''',
  'Split Action Button': r'''SpringSplitActionButton(label:'Save',onTap:(){},actions:const [SpringButtonAction(icon:Icons.copy_rounded,label:'Save a copy')],onSelected:(_){}''',
  'Count Stepper Button': r'''_StateDemo<int>(initial:2,builder:(v,set)=>SpringCountStepperButton(value:v,label:'Guests',onChanged:set)''',
  'Expand FAB Button': r'''SpringExpandFabButton(
  actions: const [
    SpringButtonAction(
      icon: Icons.camera_alt_rounded,
      label: 'Camera'
    ),
    SpringButtonAction(
      icon: Icons.photo_rounded,
      label: 'Photo'
    )
  ],
  onSelected: (_) {}''',
  'Progress Ring Button': r'''_StateDemo<double>(initial:0.65,builder:(v,set)=>SpringProgressRingButton(progress:v,label:'Downloading',onTap:()=>set(v>=1?0.2:(v+0.2).clamp(0,1)))''',
  'Menu Close Icon': r'''_StateDemo<bool>(initial:false,builder:(v,set)=>SpringMenuCloseIcon(isOpen:v,onChanged:set)''',
  'Play Pause Icon': r'''_StateDemo<bool>(initial:false,builder:(v,set)=>SpringPlayPauseIcon(isPlaying:v,onChanged:set)''',
  'Heart Burst Icon': r'''_StateDemo<bool>(initial:false,builder:(v,set)=>SpringHeartBurstIcon(isLiked:v,onChanged:set)''',
  'Volume Mute Icon': r'''_StateDemo<bool>(initial:false,builder:(v,set)=>SpringVolumeMuteIcon(isMuted:v,onChanged:set)''',
  'Sun Moon Icon': r'''_StateDemo<bool>(initial:false,builder:(v,set)=>SpringSunMoonIcon(isDark:v,onChanged:set)''',
  'Plus Minus Icon': r'''_StateDemo<bool>(initial:false,builder:(v,set)=>SpringPlusMinusIcon(isExpanded:v,onChanged:set)''',
  'Stepper Progress': r'''_StateDemo<int>(initial:1,builder:(v,set)=>SpringStepperProgress(currentStep:v,totalSteps:4,labels:const ['Cart','Address','Payment','Done'],onStepTap:set)''',
  'Skeleton Shimmer': r'''const SpringSkeletonShimmer(lines:3''',
  'Status Banner': r'''SpringStatusBanner(type:SpringStatusType.success,title:'Saved',message:'Your changes are live',onDismiss:(){}''',
  'Circular Progress': r'''_StateDemo<double>(initial:0.65,builder:(v,set)=>GestureDetector(onTap:()=>set(v>=1?0.2:(v+0.2).clamp(0,1)),child:SpringCircularProgress(value:v,label:'Uploading'))''',
  'Satisfaction Gauge': r'''_StateDemo<double>(initial:0.7,builder:(v,set)=>Column(children:[SpringSatisfactionGauge(value:v,label:'Satisfaction'),Slider(value:v,onChanged:set)])''',
  'Warning Banner': r'''SpringStatusBanner(type:SpringStatusType.warning,title:'Check connection',message:'You are offline',onDismiss:(){}''',
  'Area Chart Scrub': r'''const AreaChartScrub(''',
  'Radial Progress Rings': r'''const RadialProgressRings(''',
  'Stacked Bar Chart': r'''const StackedBarChart(''',
  'Radar Chart Pulse': r'''const RadarChartPulse(''',
  'Number Ticker Delta': r'''const NumberTickerDelta(''',
  'Candlestick Chart': r'''const CandlestickChart(''',
  'Swipe Action Card': r'''const SwipeActionCard(''',
  'Ticket Stub Card': r'''const TicketStubCard(''',
  'Credit Card Flip': r'''const CreditCardFlip(''',
  'Product Card Add': r'''const ProductCardAdd(''',
  'Notification Stack Card': r'''const NotificationStackCard(''',
  'Pricing Plan Card': r'''const PricingPlanCard(''',
  'Comet Trail Loader': r'''const CometTrailLoader(''',
  'Liquid Blob Loader': r'''const LiquidBlobLoader(''',
  'Domino Wave Loader': r'''const DominoWaveLoader(''',
  'Hourglass Flip Loader': r'''const HourglassFlipLoader(''',
  'Segment Progress Loader': r'''const SegmentProgressLoader(''',
  'Gyroscope Rings Loader': r'''const GyroscopeRingsLoader(''',
  'Glass Prism Card': r'''const GlassPrismCard(''',
  'Magnetic Letters': r'''const MagneticLetters(''',
  'Ink Bloom Surface': r'''const InkBloomSurface(''',
  'Neon Grid Horizon': r'''const NeonGridHorizon(''',
  'Firefly Field': r'''const FireflyField(''',
  'Kaleidoscope Wheel': r'''const KaleidoscopeWheel(''',
  'Half Turn Toggle': r'''SpringToggle(
  value: _on,
  onChanged: (v) => setState(() => _on = v),
  style: SpringToggleStyle.halfTurn,
)''',
  'Squeeze Toggle': r'''SpringToggle(
  value: _on,
  onChanged: (v) => setState(() => _on = v),
  style: SpringToggleStyle.squeeze,
)''',
  'Roll Out Toggle': r'''SpringToggle(
  value: _on,
  onChanged: (v) => setState(() => _on = v),
  style: SpringToggleStyle.rollOut,
)''',
  'Pass It On Toggle': r'''SpringToggle(
  value: _on,
  onChanged: (v) => setState(() => _on = v),
  style: SpringToggleStyle.passItOn,
)''',
  'Unfold Toggle': r'''SpringToggle(
  value: _on,
  onChanged: (v) => setState(() => _on = v),
  style: SpringToggleStyle.unfold,
)''',
  'Add to Cart Scene': r'''SpringMicroAnimation(
  scene: SpringMicroScene.addToCart,
  // color: Colors.teal,
)''',
  'Save Wishlist Scene': r'''SpringMicroAnimation(
  scene: SpringMicroScene.saveWishlist,
  // color: Colors.teal,
)''',
  'Secure Checkout Scene': r'''SpringMicroAnimation(
  scene: SpringMicroScene.secureCheckout,
  // color: Colors.teal,
)''',
  'Track Order Scene': r'''SpringMicroAnimation(
  scene: SpringMicroScene.trackOrder,
  // color: Colors.teal,
)''',
  'Out for Delivery Scene': r'''SpringMicroAnimation(
  scene: SpringMicroScene.outForDelivery,
  // color: Colors.teal,
)''',
  'Package Delivered Scene': r'''SpringMicroAnimation(
  scene: SpringMicroScene.packageDelivered,
  // color: Colors.teal,
)''',
  'Discount Tag Scene': r'''SpringMicroAnimation(
  scene: SpringMicroScene.discountTag,
  // color: Colors.teal,
)''',
  'Price Drop Scene': r'''SpringMicroAnimation(
  scene: SpringMicroScene.priceDrop,
  // color: Colors.teal,
)''',
  'Clip Coupon Scene': r'''SpringMicroAnimation(
  scene: SpringMicroScene.clipCoupon,
  // color: Colors.teal,
)''',
  'Payment Success Scene': r'''SpringMicroAnimation(
  scene: SpringMicroScene.paymentSuccess,
  // color: Colors.teal,
)''',
  'Easy Returns Scene': r'''SpringMicroAnimation(
  scene: SpringMicroScene.easyReturns,
  // color: Colors.teal,
)''',
  'Heart Beat Scene': r'''SpringMicroAnimation(
  scene: SpringMicroScene.heartBeat,
  // color: Colors.teal,
)''',
  'Pill Pop Scene': r'''SpringMicroAnimation(
  scene: SpringMicroScene.pillPop,
  // color: Colors.teal,
)''',
  'DNA Spin Scene': r'''SpringMicroAnimation(
  scene: SpringMicroScene.dnaSpin,
  // color: Colors.teal,
)''',
  'Syringe Fill Scene': r'''SpringMicroAnimation(
  scene: SpringMicroScene.syringeFill,
  // color: Colors.teal,
)''',
  'Temp Rise Scene': r'''SpringMicroAnimation(
  scene: SpringMicroScene.tempRise,
  // color: Colors.teal,
)''',
  'Doctor Call Scene': r'''SpringMicroAnimation(
  scene: SpringMicroScene.doctorCall,
  // color: Colors.teal,
)''',
  'Lab Spin Scene': r'''SpringMicroAnimation(
  scene: SpringMicroScene.labSpin,
  // color: Colors.teal,
)''',
  'Cross Build Scene': r'''SpringMicroAnimation(
  scene: SpringMicroScene.crossBuild,
  // color: Colors.teal,
)''',
  'Breath Bloom Scene': r'''SpringMicroAnimation(
  scene: SpringMicroScene.breathBloom,
  // color: Colors.teal,
)''',
  'Step Ring Scene': r'''SpringMicroAnimation(
  scene: SpringMicroScene.stepRing,
  // color: Colors.teal,
)''',
  'Receipt Print Scene': r'''SpringMicroAnimation(
  scene: SpringMicroScene.receiptPrint,
  // color: Colors.teal,
)''',
  'Brew Live Widget': r'''SpringLiveWidget(
  style: SpringLiveWidgetStyle.brew,
)''',
  'Line B Live Widget': r'''SpringLiveWidget(
  style: SpringLiveWidgetStyle.lineB,
)''',
  'Calm Live Widget': r'''SpringLiveWidget(
  style: SpringLiveWidgetStyle.calm,
)''',
  'Fern Live Widget': r'''SpringLiveWidget(
  style: SpringLiveWidgetStyle.fern,
)''',
  'Tempo Live Widget': r'''SpringLiveWidget(
  style: SpringLiveWidgetStyle.tempo,
)''',
  'Tide Live Widget': r'''SpringLiveWidget(
  style: SpringLiveWidgetStyle.tide,
)''',
  'Tilt Shine Card': r'''SpringTiltShineCard(
  style: SpringShineStyle.holographic,
  title: 'Spring Pass',
  // color: Colors.teal,
)''',
  'Clip Reveal Chart': r'''SpringClipChart(
  style: SpringClipChartStyle.area,
  points: [8, 11, 9, 13, 12, 16, 18, 15, 20, 24],
  // color: Colors.teal,
)''',
  'Expandable Morph Card': r'''SpringExpandableCard(
  mode: SpringExpandMode.fullscreen,
  title: 'Aurora Trip',
  // color: Colors.teal,
)''',
  'Pull Refresh Motion': r'''SpringPullRefresh(
  motion: SpringPullMotion.unFollow,
  // color: Colors.teal,
)''',
  'Feed OTP Styles': r'''SpringFeedOtp(
  style: SpringFeedOtpStyle.slingshot,
  onVerified: () {},
  // color: Colors.teal,
)''',
  'Snackbar Style Gallery': r'''SpringSnackBarView(
  style: SpringSnackStyle.aurora,
  type: SpringSnackType.primary,
  title: 'Saved',
  message: 'Your changes are live',
  actionLabel: 'UNDO',
  onAction: () {},
)''',
};


/// A demo together with its category and its number in that category.
typedef _DemoRef = ({_Category category, _Demo demo, int index});

String _demoKey(_DemoRef ref) => '${ref.category.name}|${ref.demo.title}';

String _demoNumber(_DemoRef ref) =>
    (ref.index + 1).toString().padLeft(2, '0');

_DemoRef _refFor(_Category category, _Demo demo) {
  return (
    category: category,
    demo: demo,
    index: category.demos.indexOf(demo),
  );
}

_DemoRef? _resolveDemoKey(String key) {
  for (final category in _categories) {
    for (var i = 0; i < category.demos.length; i++) {
      final ref = (category: category, demo: category.demos[i], index: i);
      if (_demoKey(ref) == key) return ref;
    }
  }
  return null;
}

/// Motion feel presets offered in the playground.
enum _MotionPreset {
  soft('Soft', 'Gentle springs with a slow, calm settle.'),
  standard('Standard', 'The balanced default feel.'),
  snappy('Snappy', 'Quick, tight springs with little overshoot.'),
  playful('Playful', 'Bouncier springs with more overshoot.');

  const _MotionPreset(this.label, this.description);

  final String label;
  final String description;

  SpringMotionTheme get theme {
    return switch (this) {
      _MotionPreset.soft => SpringMotionTheme.soft,
      _MotionPreset.standard => SpringMotionTheme.standard,
      _MotionPreset.snappy => SpringMotionTheme.snappy,
      _MotionPreset.playful => SpringMotionTheme.playful,
    };
  }
}

extension _QualityLabel on SpringMotionQuality {
  String get label {
    return switch (this) {
      SpringMotionQuality.premium => 'Premium',
      SpringMotionQuality.balanced => 'Balanced',
      SpringMotionQuality.lite => 'Lite',
    };
  }

  String get description {
    return switch (this) {
      SpringMotionQuality.premium =>
        'Full effects, for capable phones.',
      SpringMotionQuality.balanced =>
        'Fewer heavy effects, still smooth.',
      SpringMotionQuality.lite =>
        'Lightest rendering, for slower phones.',
    };
  }
}

extension _HapticLabel on SpringHapticIntensity {
  String get label {
    return switch (this) {
      SpringHapticIntensity.off => 'Off',
      SpringHapticIntensity.light => 'Light',
      SpringHapticIntensity.medium => 'Medium',
      SpringHapticIntensity.heavy => 'Heavy',
    };
  }
}

/// Live playground settings for the whole example app.
class _PlaygroundConfig {
  const _PlaygroundConfig({
    this.quality = SpringMotionQuality.premium,
    this.preset = _MotionPreset.standard,
    this.durationScale = 1.0,
    this.reducedMotion = false,
    this.hapticsEnabled = true,
    this.hapticIntensity = SpringHapticIntensity.medium,
    this.frameOverlay = false,
  });

  final SpringMotionQuality quality;
  final _MotionPreset preset;

  /// Multiplies animation durations: below 1 is faster, above slower.
  final double durationScale;
  final bool reducedMotion;
  final bool hapticsEnabled;
  final SpringHapticIntensity hapticIntensity;
  final bool frameOverlay;

  SpringMotionTheme get motionTheme {
    return preset.theme.copyWith(
      quality: quality,
      durationScale: durationScale,
      reducedMotion: reducedMotion
          ? SpringReducedMotionBehavior.alwaysReduce
          : SpringReducedMotionBehavior.respectSystem,
    );
  }

  SpringHapticsConfig get hapticsConfig {
    return SpringHapticsConfig(
      enabled: hapticsEnabled,
      intensity: hapticIntensity,
    );
  }

  String get summary {
    final haptics = hapticsEnabled
        ? 'haptics ${hapticIntensity.label.toLowerCase()}'
        : 'haptics off';
    return '${quality.label} · ${preset.label} · $haptics';
  }

  _PlaygroundConfig copyWith({
    SpringMotionQuality? quality,
    _MotionPreset? preset,
    double? durationScale,
    bool? reducedMotion,
    bool? hapticsEnabled,
    SpringHapticIntensity? hapticIntensity,
    bool? frameOverlay,
  }) {
    return _PlaygroundConfig(
      quality: quality ?? this.quality,
      preset: preset ?? this.preset,
      durationScale: durationScale ?? this.durationScale,
      reducedMotion: reducedMotion ?? this.reducedMotion,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      hapticIntensity: hapticIntensity ?? this.hapticIntensity,
      frameOverlay: frameOverlay ?? this.frameOverlay,
    );
  }
}

/// A selectable option chip with a 48dp minimum touch target,
/// keyboard focus and selected-state semantics.
class _OptionChip extends StatelessWidget {
  const _OptionChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      onTap: onTap,
      child: ExcludeSemantics(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(999),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              constraints: const BoxConstraints(
                minHeight: 48,
                minWidth: 48,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                gradient: selected ? context.springFlood : null,
                color: selected
                    ? null
                    : context.springPrimary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: context.springPrimary.withValues(
                    alpha: selected ? 0 : 0.28,
                  ),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (selected) ...[
                    const Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    label,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      color: selected ? Colors.white : context.springInk,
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

/// Star toggle for a demo, with tooltip and semantics.
class _FavouriteButton extends StatelessWidget {
  const _FavouriteButton({
    required this.demoTitle,
    required this.isFavourite,
    required this.onTap,
  });

  final String demoTitle;
  final bool isFavourite;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: isFavourite
          ? 'Remove $demoTitle from favourites'
          : 'Add $demoTitle to favourites',
      onPressed: onTap,
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      icon: Icon(
        isFavourite
            ? Icons.star_rounded
            : Icons.star_border_rounded,
        color: isFavourite
            ? context.springPrimary
            : context.springSubInk,
      ),
    );
  }
}

/// One tappable demo row, used by search results and category filter.
class _DemoResultRow extends StatelessWidget {
  const _DemoResultRow({
    required this.ref,
    required this.isFavourite,
    required this.onOpen,
    required this.onToggleFavourite,
  });

  final _DemoRef ref;
  final bool isFavourite;
  final VoidCallback onOpen;
  final VoidCallback onToggleFavourite;

  @override
  Widget build(BuildContext context) {
    final number = _demoNumber(ref);
    return Container(
      decoration: BoxDecoration(
        color: context.springCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: context.springPrimary.withValues(alpha: 0.16),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: 'Demo $number, ${ref.demo.title}, '
                  '${ref.category.name}. ${ref.demo.hint}. '
                  'Opens the category at this demo.',
              onTap: onOpen,
              child: ExcludeSemantics(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: onOpen,
                    borderRadius: BorderRadius.circular(20),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 56),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 4, 10),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                gradient: context.springFlood,
                                borderRadius: BorderRadius.circular(13),
                              ),
                              child: Text(
                                number,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                mainAxisAlignment:
                                    MainAxisAlignment.center,
                                children: [
                                  Text(
                                    ref.demo.title,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: context.springInk,
                                    ),
                                  ),
                                  Text(
                                    '${ref.category.name} · '
                                    '${ref.demo.hint}',
                                    style: TextStyle(
                                      color: context.springSubInk,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: context.springSubInk,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          _FavouriteButton(
            demoTitle: ref.demo.title,
            isFavourite: isFavourite,
            onTap: onToggleFavourite,
          ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}

/// Section title with an optional trailing action.
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: context.springInk,
              ),
            ),
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              foregroundColor: context.springPrimary,
            ),
            child: Text(
              actionLabel!,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
      ],
    );
  }
}

/// Horizontal strip of favourite or recently viewed demos.
class _QuickStrip extends StatelessWidget {
  const _QuickStrip({
    required this.refs,
    required this.kindLabel,
    required this.onOpen,
  });

  final List<_DemoRef> refs;

  /// "Favourite" or "Recently viewed", for semantics labels.
  final String kindLabel;
  final ValueChanged<_DemoRef> onOpen;

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final height = (112 + (textScale - 1) * 44).clamp(112.0, 164.0);
    final width = textScale > 1.3 ? 240.0 : 196.0;
    return SizedBox(
      height: height,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.zero,
        itemCount: refs.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          final ref = refs[i];
          final number = _demoNumber(ref);
          return SizedBox(
            width: width,
            child: Semantics(
              button: true,
              label: '$kindLabel demo $number, ${ref.demo.title}, '
                  '${ref.category.name}. Opens the category at '
                  'this demo.',
              onTap: () => onOpen(ref),
              child: ExcludeSemantics(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => onOpen(ref),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: context.springCard,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: context.springPrimary
                              .withValues(alpha: 0.16),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                ref.category.icon,
                                size: 16,
                                color: context.springPrimary,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  '$number · ${ref.category.name}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: context.springPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Expanded(
                            child: Text(
                              ref.demo.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                color: context.springInk,
                                height: 1.25,
                              ),
                            ),
                          ),
                          Text(
                            ref.demo.hint,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: context.springSubInk,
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
        },
      ),
    );
  }
}

/// Compact expandable playground: motion quality and preset, speed,
/// reduced motion, haptics and the frame-rate overlay. Collapsed it
/// is a single row, so the home screen stays clean.
class _PlaygroundPanel extends StatefulWidget {
  const _PlaygroundPanel({required this.configNotifier});

  final ValueNotifier<_PlaygroundConfig> configNotifier;

  @override
  State<_PlaygroundPanel> createState() => _PlaygroundPanelState();
}

class _PlaygroundPanelState extends State<_PlaygroundPanel> {
  bool _open = false;

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          fontWeight: FontWeight.w900,
          fontSize: 13,
          color: context.springInk,
        ),
      ),
    );
  }

  Widget _note(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          height: 1.4,
          color: context.springSubInk,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<_PlaygroundConfig>(
      valueListenable: widget.configNotifier,
      builder: (context, config, _) {
        void onChanged(_PlaygroundConfig next) {
          widget.configNotifier.value = next;
        }

        return _buildPanel(context, config, onChanged);
      },
    );
  }

  Widget _buildPanel(
    BuildContext context,
    _PlaygroundConfig config,
    ValueChanged<_PlaygroundConfig> onChanged,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: context.springCard,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: context.springPrimary.withValues(alpha: 0.16),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            button: true,
            expanded: _open,
            label: 'Playground settings. ${config.summary}. '
                '${_open ? 'Collapse' : 'Expand'} to change motion, '
                'haptics and the frame overlay.',
            onTap: () => setState(() => _open = !_open),
            child: ExcludeSemantics(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => setState(() => _open = !_open),
                  borderRadius: BorderRadius.circular(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 60),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
                      child: Row(
                        children: [
                          Icon(
                            Icons.tune_rounded,
                            color: context.springPrimary,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              mainAxisAlignment:
                                  MainAxisAlignment.center,
                              children: [
                                Text(
                                  'Playground',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                    color: context.springInk,
                                  ),
                                ),
                                Text(
                                  config.summary,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: context.springSubInk,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          AnimatedRotation(
                            turns: _open ? 0.5 : 0,
                            duration:
                                const Duration(milliseconds: 240),
                            child: Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: context.springSubInk,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: _open
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('Motion quality'),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final quality
                                in SpringMotionQuality.values)
                              _OptionChip(
                                label: quality.label,
                                selected: config.quality == quality,
                                onTap: () => onChanged(
                                  config.copyWith(quality: quality),
                                ),
                              ),
                          ],
                        ),
                        _note(config.quality.description),
                        const SizedBox(height: 18),
                        _label('Motion preset'),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final preset in _MotionPreset.values)
                              _OptionChip(
                                label: preset.label,
                                selected: config.preset == preset,
                                onTap: () => onChanged(
                                  config.copyWith(preset: preset),
                                ),
                              ),
                          ],
                        ),
                        _note(config.preset.description),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            Expanded(
                              child: _label('Animation duration'),
                            ),
                            Text(
                              '${config.durationScale.toStringAsFixed(2)}×',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                color: context.springPrimary,
                              ),
                            ),
                          ],
                        ),
                        Slider(
                          value: config.durationScale,
                          min: 0.5,
                          max: 1.5,
                          divisions: 10,
                          label:
                              '${config.durationScale.toStringAsFixed(2)}×',
                          semanticFormatterCallback: (value) =>
                              '${value.toStringAsFixed(2)} times '
                              'the normal duration',
                          onChanged: (value) => onChanged(
                            config.copyWith(durationScale: value),
                          ),
                        ),
                        _note(
                          'Below 1.00× animations run faster; '
                          'above it they run slower.',
                        ),
                        const SizedBox(height: 10),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            'Reduced motion',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: context.springInk,
                            ),
                          ),
                          subtitle: Text(
                            'Calms looping and large movements '
                            'where widgets support it.',
                            style: TextStyle(
                              color: context.springSubInk,
                            ),
                          ),
                          value: config.reducedMotion,
                          onChanged: (value) => onChanged(
                            config.copyWith(reducedMotion: value),
                          ),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            'Haptics',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: context.springInk,
                            ),
                          ),
                          subtitle: Text(
                            'Touch feedback when widgets respond.',
                            style: TextStyle(
                              color: context.springSubInk,
                            ),
                          ),
                          value: config.hapticsEnabled,
                          onChanged: (value) => onChanged(
                            config.copyWith(
                              hapticsEnabled: value,
                              hapticIntensity: value &&
                                      config.hapticIntensity ==
                                          SpringHapticIntensity.off
                                  ? SpringHapticIntensity.medium
                                  : config.hapticIntensity,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        _label('Haptic intensity'),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final intensity
                                in SpringHapticIntensity.values)
                              _OptionChip(
                                label: intensity.label,
                                selected:
                                    config.hapticIntensity == intensity,
                                onTap: () => onChanged(
                                  config.copyWith(
                                    hapticIntensity: intensity,
                                    hapticsEnabled:
                                        intensity !=
                                            SpringHapticIntensity.off,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            'Frame overlay',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: context.springInk,
                            ),
                          ),
                          subtitle: Text(
                            'Shows frame rate and frame time for '
                            'performance checks.',
                            style: TextStyle(
                              color: context.springSubInk,
                            ),
                          ),
                          value: config.frameOverlay,
                          onChanged: (value) => onChanged(
                            config.copyWith(frameOverlay: value),
                          ),
                        ),
                        _note(
                          'These controls apply to the whole '
                          'example. Each widget keeps its own '
                          'colours and sizes, as its code defines '
                          'them; use the colour palette on the '
                          'home screen to recolour the app.',
                        ),
                      ],
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

/// Expandable, copyable usage code shown under every demo.
class _CodeSnippet extends StatefulWidget {
  const _CodeSnippet({required this.code});

  final String code;

  @override
  State<_CodeSnippet> createState() => _CodeSnippetState();
}

class _CodeSnippetState extends State<_CodeSnippet> {
  bool _open = false;
  bool _copied = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.code));
    if (!mounted) return;
    setState(() => _copied = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.code.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Semantics(
              expanded: _open,
              child: TextButton.icon(
                onPressed: () => setState(() => _open = !_open),
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  foregroundColor: context.springPrimary,
                ),
                icon: const Icon(Icons.code_rounded, size: 16),
                label: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _open ? 'Hide code' : 'Show code',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    AnimatedRotation(
                      turns: _open ? 0.5 : 0,
                      duration: const Duration(milliseconds: 240),
                      child: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Spacer(),
            if (_open)
              TextButton.icon(
                onPressed: _copy,
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  foregroundColor: context.springSubInk,
                ),
                icon: Icon(
                  _copied
                      ? Icons.check_rounded
                      : Icons.copy_rounded,
                  size: 15,
                ),
                label: Text(
                  _copied ? 'Copied' : 'Copy',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
          ],
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: _open
              ? Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(top: 8),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: context.springIsDark
                        ? Colors.black.withValues(alpha: 0.35)
                        : Colors.white.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: context.springPrimary
                          .withValues(alpha: 0.18),
                    ),
                  ),
                  child: SelectableText(
                    widget.code,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                      height: 1.45,
                      color: context.springInk,
                    ),
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

class _HomeScreen extends StatefulWidget {
  const _HomeScreen({
    required this.isDark,
    required this.onToggleTheme,
    required this.palette,
    required this.onPaletteChanged,
    required this.configNotifier,
    required this.favourites,
    required this.recent,
    required this.onToggleFavourite,
    required this.onRecordViewed,
    required this.onClearRecent,
  });

  final bool isDark;
  final VoidCallback onToggleTheme;
  final SpringPalette palette;
  final ValueChanged<SpringPalette> onPaletteChanged;
  final ValueNotifier<_PlaygroundConfig> configNotifier;
  final Set<String> favourites;
  final List<String> recent;
  final ValueChanged<_DemoRef> onToggleFavourite;
  final ValueChanged<_DemoRef> onRecordViewed;
  final VoidCallback onClearRecent;

  @override
  State<_HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<_HomeScreen> {
  final TextEditingController _searchController =
      TextEditingController();
  String _query = '';

  /// Selected category filter name, or null for all categories.
  String? _categoryFilter;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _pushCategory(
    _Category category, [
    String? highlight,
  ]) async {
    await Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 420),
        reverseTransitionDuration: const Duration(milliseconds: 320),
        pageBuilder: (_, __, ___) => _CategoryScreen(
          category: category,
          highlight: highlight,
          isDark: widget.isDark,
          onToggleTheme: widget.onToggleTheme,
          configNotifier: widget.configNotifier,
          favourites: widget.favourites,
          onToggleFavourite: (demo) =>
              widget.onToggleFavourite(_refFor(category, demo)),
          onViewed: (demo) =>
              widget.onRecordViewed(_refFor(category, demo)),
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
    // Favourites and recently viewed may have changed inside the
    // category screen; refresh the strips on return.
    if (mounted) setState(() {});
  }

  /// Opens a demo directly: its category screen, scrolled to and
  /// highlighting that demo, and records it as recently viewed.
  void _openDemo(_DemoRef ref) {
    widget.onRecordViewed(ref);
    _pushCategory(ref.category, ref.demo.title);
  }

  bool _matches(_DemoRef ref, List<String> tokens) {
    final number = '${ref.index + 1}';
    final padded = _demoNumber(ref);
    final text = '${ref.demo.title} ${ref.demo.hint} '
            '${ref.category.name}'
        .toLowerCase();
    for (final token in tokens) {
      final isNumber = int.tryParse(token) != null;
      if (isNumber) {
        // A number token matches the demo number exactly, so
        // searching "7" or "07" finds demo 07 in every category,
        // and "navigation 7" narrows it to one.
        if (token != number && token != padded) return false;
      } else if (!text.contains(token)) {
        return false;
      }
    }
    return true;
  }

  List<_DemoRef> _results() {
    final tokens = _query
        .split(RegExp(r'\s+'))
        .where((token) => token.isNotEmpty)
        .toList();
    return [
      for (final category in _categories)
        if (_categoryFilter == null ||
            category.name == _categoryFilter)
          for (var i = 0; i < category.demos.length; i++)
            if (_matches(
              (category: category, demo: category.demos[i], index: i),
              tokens,
            ))
              (category: category, demo: category.demos[i], index: i),
    ];
  }

  List<_DemoRef> _resolveAll(Iterable<String> keys) {
    return [
      for (final key in keys)
        if (_resolveDemoKey(key) != null) _resolveDemoKey(key)!,
    ];
  }

  Widget _categoryCard(int i) {
    final category = _categories[i];
    return _StaggerIn(
      index: i,
      child: Semantics(
        button: true,
        label: '${category.name}, ${category.demos.length} widgets. '
            '${category.blurb}. Opens the category.',
        onTap: () => _pushCategory(category),
        child: ExcludeSemantics(
          child: GlassBox(
            radius: 26,
            padding: EdgeInsets.zero,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => _pushCategory(category),
                borderRadius: BorderRadius.circular(26),
                child: Padding(
                  padding: const EdgeInsets.all(18),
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
                        child: Icon(
                          category.icon,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        category.name,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: context.springInk,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        category.blurb,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: context.springSubInk,
                          fontSize: 12,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${category.demos.length} widgets',
                        style: TextStyle(
                          color: context.springPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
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

  @override
  Widget build(BuildContext context) {
    final total =
        _categories.fold<int>(0, (sum, c) => sum + c.demos.length);
    final browsing = _query.isNotEmpty || _categoryFilter != null;
    final results = browsing ? _results() : const <_DemoRef>[];
    final favouriteRefs = _resolveAll(widget.favourites);
    final recentRefs = _resolveAll(widget.recent);
    final width = MediaQuery.sizeOf(context).width;
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final columns = width >= 640 ? 3 : (width < 320 ? 1 : 2);
    // Taller cards when text is large, so nothing is clipped.
    final aspect = columns == 1
        ? 1.45 / textScale.clamp(1.0, 1.6)
        : 0.92 / textScale.clamp(1.0, 1.6);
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
                      child: const Text(
                        'Spring UI',
                        style: TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    Text(
                      '$total premium animated widgets',
                      style: TextStyle(
                        color: context.springSubInk,
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Strict per-type categories: navigation bars '
                      'only in Navigation Bars, checkboxes only in '
                      'Checkbox. Pull the bulb cord for day and '
                      'night.',
                      style: TextStyle(
                        color: context.springSubInk,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Semantics(
                label: 'Search widgets by name, '
                    'demo number or category',
                textField: true,
                child: TextField(
                controller: _searchController,
                onChanged: (value) => setState(
                  () => _query = value.trim().toLowerCase(),
                ),
                style: TextStyle(color: context.springInk),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText:
                      'Search name, number or category…',
                  hintStyle:
                      TextStyle(color: context.springSubInk),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: context.springSubInk,
                  ),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          icon: Icon(
                            Icons.close_rounded,
                            color: context.springSubInk,
                          ),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                        ),
                  filled: true,
                  fillColor: context.springCard,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: BorderSide(
                      color: context.springPrimary
                          .withValues(alpha: 0.25),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: BorderSide(
                      color: context.springPrimary
                          .withValues(alpha: 0.25),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: BorderSide(
                      color: context.springPrimary,
                      width: 1.6,
                    ),
                  ),
                ),
                ),
              ),
              const SizedBox(height: 14),
              // Category filter chips: picking one lists that
              // category's demos for direct opening.
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.zero,
                  children: [
                    _OptionChip(
                      label: 'All categories',
                      selected: _categoryFilter == null,
                      onTap: () =>
                          setState(() => _categoryFilter = null),
                    ),
                    for (final category in _categories) ...[
                      const SizedBox(width: 8),
                      _OptionChip(
                        label: category.name,
                        selected: _categoryFilter == category.name,
                        onTap: () => setState(
                          () => _categoryFilter =
                              _categoryFilter == category.name
                                  ? null
                                  : category.name,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Always reachable, even while searching, so motion
              // and haptics can be changed live.
              _PlaygroundPanel(
                configNotifier: widget.configNotifier,
              ),
              if (!browsing) ...[
                const SizedBox(height: 22),
                const _SectionHeader(title: 'Favourites'),
                const SizedBox(height: 10),
                if (favouriteRefs.isEmpty)
                  Text(
                    'Tap the star on any demo to pin it here.',
                    style: TextStyle(
                      color: context.springSubInk,
                      fontSize: 13,
                    ),
                  )
                else
                  _QuickStrip(
                    refs: favouriteRefs,
                    kindLabel: 'Favourite',
                    onOpen: _openDemo,
                  ),
                if (recentRefs.isNotEmpty) ...[
                  const SizedBox(height: 22),
                  _SectionHeader(
                    title: 'Recently viewed',
                    actionLabel: 'Clear',
                    onAction: widget.onClearRecent,
                  ),
                  const SizedBox(height: 10),
                  _QuickStrip(
                    refs: recentRefs,
                    kindLabel: 'Recently viewed',
                    onOpen: _openDemo,
                  ),
                ],
                const SizedBox(height: 22),
                _PalettePicker(
                  selected: widget.palette,
                  onChanged: widget.onPaletteChanged,
                ),
                const SizedBox(height: 24),
                const _SectionHeader(title: 'Categories'),
                const SizedBox(height: 12),
                // Category cards are non-overlapping glass, so
                // they share one backdrop capture per frame.
                SpringGlassGroup(
                  child: GridView.count(
                    // Zero padding: the default inherits the
                    // status-bar inset, leaving a gap above.
                    padding: EdgeInsets.zero,
                    crossAxisCount: columns,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 14,
                    childAspectRatio: aspect,
                    children: [
                      for (var i = 0; i < _categories.length; i++)
                        _categoryCard(i),
                    ],
                  ),
                ),
              ] else ...[
                const SizedBox(height: 20),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    results.isEmpty
                        ? 'No widgets match your search'
                        : '${results.length} '
                            'result${results.length == 1 ? '' : 's'}'
                            '${_categoryFilter == null ? '' : ' in $_categoryFilter'}',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: context.springSubInk,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (results.isEmpty)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Try a demo name, a number such as 07, '
                        'or a category name.',
                        style: TextStyle(
                          color: context.springSubInk,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _query = '';
                            _categoryFilter = null;
                          });
                        },
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          foregroundColor: context.springPrimary,
                        ),
                        child: const Text(
                          'Clear search and filter',
                          style:
                              TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                for (final ref in results)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _DemoResultRow(
                      ref: ref,
                      isFavourite:
                          widget.favourites.contains(_demoKey(ref)),
                      onOpen: () => _openDemo(ref),
                      onToggleFavourite: () =>
                          widget.onToggleFavourite(ref),
                    ),
                  ),
              ],
              const SizedBox(height: 28),
              Center(
                child: Text(
                  'Spring UI · Premium Animated Widgets\n'
                  'Smooth. Springy. Every Day.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: context.springSubInk,
                    height: 1.5,
                  ),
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
    required this.configNotifier,
    required this.favourites,
    required this.onToggleFavourite,
    required this.onViewed,
    this.highlight,
  });

  final _Category category;
  final bool isDark;
  final VoidCallback onToggleTheme;
  final ValueNotifier<_PlaygroundConfig> configNotifier;
  final Set<String> favourites;
  final ValueChanged<_Demo> onToggleFavourite;

  /// Called when a demo is opened directly or first interacted with.
  final ValueChanged<_Demo> onViewed;
  final String? highlight;

  @override
  State<_CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<_CategoryScreen> {
  final Map<String, GlobalKey> _keys = {};

  /// Demos already recorded as viewed during this visit, so an
  /// interaction records once instead of on every touch.
  final Set<String> _recorded = <String>{};

  /// Local mirror so the star updates immediately; the app-level
  /// set is updated through the callback at the same time.
  late final Set<String> _favourites = {...widget.favourites};

  @override
  void initState() {
    super.initState();
    if (widget.highlight != null) {
      _recorded.add(widget.highlight!);
      // The demo list is built eagerly, so the highlighted demo's
      // key exists on the first frame and we can scroll straight
      // to it.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final ctx = _keys[widget.highlight]?.currentContext;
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

  void _recordInteraction(_Demo demo) {
    if (_recorded.add(demo.title)) {
      widget.onViewed(demo);
    }
  }

  @override
  Widget build(BuildContext context) {
    final category = widget.category;
    final top = MediaQuery.paddingOf(context).top;
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    // Taller header when text is large, so the title never clips.
    final headerHeight =
        164 + (textScale.clamp(1.0, 1.8) - 1) * 70;
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: _MeshBackground()),
          ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 48),
            children: [
              // Header scrolls away with the demos (not sticky).
              SizedBox(
                height: headerHeight,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: 0,
                      right: 72,
                      top: top + 16,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            button: true,
                            label: 'Back to categories',
                            onTap: () =>
                                Navigator.of(context).pop(),
                            child: ExcludeSemantics(
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: () =>
                                      Navigator.of(context).pop(),
                                  customBorder: const CircleBorder(),
                                  child: Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: context.springCard,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: context.springPrimary
                                            .withValues(alpha: 0.18),
                                      ),
                                    ),
                                    child: Icon(
                                      Icons.arrow_back_rounded,
                                      color: context.springInk,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Semantics(
                                  header: true,
                                  child: Text(
                                    category.name,
                                    style: TextStyle(
                                      fontSize: 26,
                                      fontWeight: FontWeight.w900,
                                      color: context.springInk,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${category.demos.length} '
                                  'widgets · ${category.blurb}',
                                  style: TextStyle(
                                    color: context.springSubInk,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Same hanging bulb as home: cord starts at
                    // the very top of the screen, fully visible,
                    // and it scrolls away with the header.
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
              // Live controls where the demos are, collapsed to
              // one row until opened.
              _PlaygroundPanel(
                configNotifier: widget.configNotifier,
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
    final ref = (
      category: widget.category,
      demo: demo,
      index: index,
    );
    final isFavourite = _favourites.contains(_demoKey(ref));
    return _StaggerIn(
      index: index,
      child: Container(
        key: key,
        margin: const EdgeInsets.only(top: 30),
        padding:
            highlighted ? const EdgeInsets.all(14) : EdgeInsets.zero,
        decoration: highlighted
            ? BoxDecoration(
                color:
                    context.springPrimary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color:
                      context.springPrimary.withValues(alpha: 0.35),
                ),
              )
            : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Text(
                    _demoNumber(ref),
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      color: context.springPrimary
                          .withValues(alpha: 0.7),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          label: 'Demo ${_demoNumber(ref)}, '
                              '${demo.title}',
                          child: ExcludeSemantics(
                            child: Text(
                              demo.title,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: context.springInk,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          demo.hint,
                          style: TextStyle(
                            color: context.springSubInk,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                _FavouriteButton(
                  demoTitle: demo.title,
                  isFavourite: isFavourite,
                  onTap: () {
                    setState(() {
                      final key = _demoKey(ref);
                      if (!_favourites.remove(key)) {
                        _favourites.add(key);
                      }
                    });
                    widget.onToggleFavourite(demo);
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Off-screen looping demos pause behind the visibility
            // gate, and each demo repaints in its own layer.
            RepaintBoundary(
              child: SpringVisibilityGate(
                margin: 240,
                child: Listener(
                  behavior: HitTestBehavior.translucent,
                  onPointerDown: (_) => _recordInteraction(demo),
                  child: demo.builder(),
                ),
              ),
            ),
            const SizedBox(height: 4),
            _CodeSnippet(code: _demoSnippets[demo.title] ?? ''),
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
        if (widget.kind.startsWith('nextgen:')) {
          final name = widget.kind.substring(8);
          final style = NextGenNavStyle.values.firstWhere((e) => e.name == name);
          return NextGenNavBar(items: _navItems, index: _index, onChanged: _set, style: style);
        }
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
      case 'glassy5':
        return GlassyTabsV5(labels: _labels, index: _index, onChanged: _set);
      case 'glassy7':
        return GlassyTabsV7(labels: _labels, index: _index, onChanged: _set);
      default:
        return LiquidLensTabs(
            labels: _labels, index: _index, onChanged: _set);
    }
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
        max: 99,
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
  const _StaggerIn({super.key, required this.index, required this.child});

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
            Icon(
              Icons.palette_rounded,
              size: 18,
              color: context.springPrimary,
            ),
            const SizedBox(width: 8),
            Text(
              'Colour palette',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 15,
                color: context.springInk,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                selected.name,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: context.springSubInk,
                ),
              ),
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
              return Semantics(
                button: true,
                selected: active,
                label: '${palette.name} colour palette',
                onTap: () => onChanged(palette),
                child: ExcludeSemantics(
                  child: Tooltip(
                    message: palette.name,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => onChanged(palette),
                        customBorder: const CircleBorder(),
                        child: AnimatedContainer(
                          duration:
                              const Duration(milliseconds: 320),
                          curve: Curves.easeOutCubic,
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            gradient: palette.flood,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: active
                                  ? context.springInk
                                  : Colors.white
                                      .withValues(alpha: 0.35),
                              width: active ? 2.6 : 1.2,
                            ),
                          ),
                          child: active
                              ? const Icon(
                                  Icons.check_rounded,
                                  color: Colors.white,
                                  size: 24,
                                )
                              : null,
                        ),
                      ),
                    ),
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
                context.springPrimary
                    .withValues(alpha: dark ? 0.16 : 0.18)),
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

// Generic controlled-state wrapper for new category demos.
class _RangeSliderDemo extends StatefulWidget {
  const _RangeSliderDemo();

  @override
  State<_RangeSliderDemo> createState() => _RangeSliderDemoState();
}

class _RangeSliderDemoState extends State<_RangeSliderDemo> {
  double _start = 0.25;
  double _end = 0.75;

  @override
  Widget build(BuildContext context) {
    return SpringSlider(
      value: _start,
      endValue: _end,
      label: 'Range',
      style: SpringSliderStyle.rangeDual,
      onChanged: (v) => setState(() => _start = v),
      onRangeChanged: (start, end) => setState(() {
        _start = start;
        _end = end;
      }),
    );
  }
}

class _StateDemo<T> extends StatefulWidget {
  const _StateDemo({required this.initial, required this.builder});
  final T initial;
  final Widget Function(T value, ValueChanged<T> set) builder;
  @override State<_StateDemo<T>> createState()=>_StateDemoState<T>();
}
class _StateDemoState<T> extends State<_StateDemo<T>> {
  late T _v=widget.initial;
  @override Widget build(BuildContext context)=>Align(alignment:Alignment.centerLeft,child:widget.builder(_v,(v)=>setState(()=>_v=v)));
}

/// Feed Motion demo with a selector for every option in the style set.
class _FeedDemo extends StatefulWidget {
  const _FeedDemo({required this.kind});
  final String kind;
  @override
  State<_FeedDemo> createState() => _FeedDemoState();
}

class _FeedDemoState extends State<_FeedDemo> {
  int _index = 0;

  List<String> get _labels => switch (widget.kind) {
        'tilt' => [
            for (final s in SpringShineStyle.values) s.name,
          ],
        'chart' => [
            for (final s in SpringClipChartStyle.values) s.name,
          ],
        'expand' => [
            for (final s in SpringExpandMode.values) s.name,
          ],
        'pull' => [
            for (final ind in SpringPullIndicator.values)
              for (final mo in SpringPullMotion.values)
                '${mo.name}·${ind.name}',
          ],
        'otp' => [
            for (final s in SpringFeedOtpStyle.values) s.name,
          ],
        _ => [
            for (final s in SpringSnackStyle.values) s.name,
          ],
      };

  Widget get _widget => switch (widget.kind) {
        'tilt' => SpringTiltShineCard(
            style: SpringShineStyle.values[_index],
          ),
        'chart' => SpringClipChart(
            style: SpringClipChartStyle.values[_index],
          ),
        'expand' => SpringExpandableCard(
            mode: SpringExpandMode.values[_index],
          ),
        'pull' => SpringPullRefresh(
            motion: SpringPullMotion
                .values[_index % SpringPullMotion.values.length],
            indicator: SpringPullIndicator
                .values[_index ~/ SpringPullMotion.values.length],
          ),
        'otp' => SpringFeedOtp(
            style: SpringFeedOtpStyle.values[_index],
          ),
        _ => SpringSnackBarView(
            style: SpringSnackStyle.values[_index],
          ),
      };

  @override
  Widget build(BuildContext context) {
    final labels = _labels;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _widget,
        const SizedBox(height: 14),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          alignment: WrapAlignment.center,
          children: [
            for (var i = 0; i < labels.length; i++)
              ChoiceChip(
                label: Text(labels[i], style: const TextStyle(fontSize: 11)),
                selected: i == _index,
                visualDensity: VisualDensity.compact,
                onSelected: (_) => setState(() => _index = i),
              ),
          ],
        ),
      ],
    );
  }
}
