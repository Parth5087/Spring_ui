# Spring UI

**389 spring-animated Flutter demos** — liquid glass navigation, tabs,
toggles, inputs, date & time pickers, buttons, charts, loaders, effects
and micro-animation scenes. Zero dependencies, dark and light themes,
36 colour palettes, and motion quality, haptics and accessibility
controls built in.

> **Demos vs. public widgets:** 389 is the number of numbered demos in
> the example app, not the number of public widget classes. Many demos
> are styles of one public widget — for example the 27 toggle demos are
> driven by `SpringToggle` (28 `SpringToggleStyle` values) plus
> `ElasticToggle` / `ToggleSquash`, the 19 button demos include the
> 8 `SpringButtonStyle` finishes of `SpringButton`, and the 29 date &
> time demos are `LiquidGlassCalendar`, `SchedulePicker` and the
> 27 `SpringDateTimeStyle` values of `SpringDateTimePicker`. Other
> demos are standalone widgets. Either way, every demo is reachable
> from the public API; the example app shows a copyable snippet under
> each one.

## Features

- **389 demos in 20 strict per-type categories** (table below), in one
  import or through smaller modular entrypoints
- **Spring physics everywhere** — elastic pills, squash toggles, gooey
  menus, rubber-band overscroll, per-digit rolling numbers
- **Liquid glass surfaces** — clear frosted navigation with a sliding
  lens. The Phase 1 glass engine (`GlassBox`) adapts its blur to the
  surface size (chips stay clear, sheets frost deeply), lights a
  directional glint on the bevel with a soft dark contour and inner
  bevel shadow, and squashes with a touch glow when
  `interactive: true`. Quality tiers
  (`SpringGlassQuality.premium/standard/minimal/solid`) trade effect
  for speed, and `SpringGlassGroup` lets nearby non-overlapping glass
  share one backdrop capture per frame. Hero surfaces (navigation bar
  and lens, dock, morphing toolbar, glass buttons) go further with
  `SpringLiquidGlass`: an original fragment shader refracts the
  backdrop across the bevel rim with chromatic dispersion and a
  directional glint, a travelling lens melts into its bar through a
  smooth-min merge field, and pressing dents the surface under your
  finger with a spring settle. Call `SpringLiquidGlass.preload()`
  before `runApp` for refraction from the first frame; where shaders
  are unsupported it falls back to the `GlassBox` recipe automatically
- **Motion quality & theme** — one `SpringMotionScope` sets quality
  (`premium` / `balanced` / `lite`), duration scale, spring stiffness
  and damping, easing curve and reduced-motion behaviour for a whole
  subtree (see [Motion quality, theme and reduced motion](#motion-quality-theme-and-reduced-motion))
- **Central haptics** — `SpringHaptics` with a global config or a
  scoped `SpringHapticsScope`, intensity levels and throttling so
  drags tick at a readable rate
- **Accessibility helpers** — `SpringFocusable` (keyboard focus ring,
  button semantics, arrow-key increase/decrease), `SpringTouchTarget`
  (48 px minimum target), `SpringDecorative` (hide artwork from
  assistive technology) and `SpringAccessibleButton`
- **Dark + light themes** — widgets adapt to `Theme` brightness
  automatically; smoked glass at night, bright frosted glass by day.
  Includes `PullCordThemeSwitch`, a hanging bulb you pull to flip themes
- **36 colour palette presets** — `SpringPalettes` (Spring Blue,
  Midnight Blue, Rosewood, Sage & Sand, Mocha Earth, Midnight Emerald,
  Sunset Coral, Arctic Ice, Royal Sapphire, Champagne Gold, Dusty Rose,
  Cyber Lime, Teal Ocean, Amethyst, Burnt Copper, Mono Noir,
  Emerald Night, Slate Steel, Teal Abyss, Violet Void, Crimson Velvet,
  Plum Orchid, Forest Olive, Golden Amber, Lavender Night,
  Teal Mint Luxury, Modern Neutral, Coral Blush, Azure Blue,
  Emerald Green Luxury, Golden Yellow, Royal Violet, Nordic Blue,
  Amber Sunset, Crimson Rose, Blush Pink). Wrap your app in
  `SpringPaletteScope` and widget gradients recolor to match
- **Controlled widgets** — you own the value, the widget reports
  changes through `onChanged` / `onTap`, and optional `color`,
  `height` and `iconSize` parameters (where the widget offers them)
  restyle a single widget without touching the app palette
- **Zero dependencies** — only Flutter itself (minimum Flutter 3.29)
- **Production widgets included** — text field, button states, bottom
  sheet, PIN pad, seat map, schedule picker and more

## Demo catalogue by category

| Category | Demos | Category | Demos |
| --- | ---: | --- | ---: |
| Navigation Bars | 30 | Date & Time Pickers | 29 |
| Tabs | 19 | Buttons | 19 |
| Toggles | 27 | Icons | 13 |
| Checkbox & Radio | 22 | Dock & Toolbar | 13 |
| Quantity Selectors | 21 | Lists & Rows | 9 |
| Sliders | 18 | Feedback | 17 |
| Rating | 23 | Charts & Numbers | 20 |
| Inputs | 24 | Cards | 18 |
| Micro Animations | 28 | Loaders | 13 |
| Feed Motion | 6 | Effects | 20 |
| **Total** | | | **389** |

Style counts inside those demos: `SpringToggle` 28 styles,
`SpringCheckbox` 14 styles, `SpringRadio` 7 styles,
`QuantityStepper` 21 styles, `SpringSlider` 15 styles,
`SpringButton` 8 styles, `SpringModernInput` 26 styles in the library
(24 input demos in the example), `SpringDateTimePicker` 27 styles,
`NextGenNavBar` 12 liquid-glass styles (including `hop` and
`liquidNotch`), `SpringMicroAnimation` 22 scenes plus
`SpringLiveWidget` 6 live cards.

## Install

```yaml
dependencies:
  spring_ui: ^0.2.0
```

```dart
import 'package:spring_ui/spring_ui.dart';
```

## Quick start

The snippets below assume they sit inside a `State` build method with
fields such as `int _index = 0;` and `bool _on = false;`.

```dart
// Primary button with loading and success states
SpringActionButton(label: 'Log in', onTap: () {})

// Liquid glass bottom navigation — slide your finger across it
LiquidGlassNavBar(
  items: const [
    NavItem(Icons.home_rounded, 'Home'),
    NavItem(Icons.route_rounded, 'Route'),
    NavItem(Icons.location_on_rounded, 'Track'),
    NavItem(Icons.notifications_rounded, 'Alerts', badge: 3),
    NavItem(Icons.person_rounded, 'Profile'),
  ],
  index: _index,
  onChanged: (i) => setState(() => _index = i),
)

// OTP boxes that fuse into a verified state
OtpFusion(
  length: 4,
  onCompleted: (code) {},
)

// Date-range calendar — tap-tap or slide to select
LiquidGlassCalendar(
  onRangeChanged: (start, end) {},
)

// Production text field with floating label and error shake
SpringTextField(
  label: 'EMAIL',
  hint: 'you@example.com',
  icon: Icons.person_rounded,
)

// Modal bottom sheet with drag handle
showSpringSheet(
  context,
  title: 'Choose a trip',
  builder: (context) => const SchedulePicker(),
);
```

Colours live in one place:

```dart
SpringColors.primary // #4584F7
SpringColors.deep    // #2862BD
SpringColors.accent  // #F5B921
```

`AppColor`, `AppButton`, `AppTextField` and `showAppSheet` remain
available as backwards-compatible aliases for `SpringColors`,
`SpringActionButton`, `SpringTextField` and `showSpringSheet`.

## Modular imports

Import everything, or only the slice you need. Every modular
entrypoint also exports the theme, glass and motion/haptics/
accessibility core, so it is usable on its own; importing several
together is safe because the shared core declarations come from the
same libraries and do not conflict.

| Import | Contents |
| --- | --- |
| `package:spring_ui/spring_ui.dart` | Everything |
| `package:spring_ui/navigation.dart` | Navigation bars, docks, toolbars, lists (and the tab widgets) |
| `package:spring_ui/tabs.dart` | The 19 tab / segmented-control widgets only |
| `package:spring_ui/toggles.dart` | `SpringToggle` + all styles, `ElasticToggle`, `ToggleSquash` |
| `package:spring_ui/inputs.dart` | Text/OTP/PIN/search fields, checkbox, radio, toggle, quantity, slider, rating, calendar and schedule pickers, `SpringModernInput` |
| `package:spring_ui/buttons.dart` | Every button widget and style |
| `package:spring_ui/pickers.dart` | `SpringDateTimePicker` + all styles, `LiquidGlassCalendar`, `SchedulePicker` |
| `package:spring_ui/feedback.dart` | Toasts, banners, badges, status widgets, pull-cord theme switch, animated icons |
| `package:spring_ui/charts.dart` | Charts, gauges, tickers, clocks and card widgets |
| `package:spring_ui/effects.dart` | Particle/morph/tilt/wave/scramble effects and loaders |
| `package:spring_ui/micro.dart` | `SpringMicroAnimation` scenes and `SpringLiveWidget` cards |
| `package:spring_ui/feed_motion.dart` | Tilt/shine cards, clip charts, expandable cards, pull-to-refresh, feed OTP, snack-bar motion |
| `package:spring_ui/glass.dart` | `Glass`, `GlassBox`, `SpringGlassScope`/`Group`/`Quality`, `SpringLiquidGlass` |
| `package:spring_ui/motion.dart` | Motion theme/scope, haptics and accessibility primitives only (no widgets) |
| `package:spring_ui/theme.dart` | `SpringColors`, `SpringPalette`, `SpringPalettes`, `SpringPaletteScope` only |

```dart
import 'package:spring_ui/navigation.dart';
import 'package:spring_ui/buttons.dart';
```

## Motion quality, theme and reduced motion

`SpringMotionTheme` is the immutable motion setting shared by the
widgets; `SpringMotionScope` applies one to a subtree. Without a scope
every widget uses the default theme — the package's original designed
motion — so adding a scope is fully opt-in. Read the ambient theme
with `context.springMotion` (quality alone: `context.springQuality`).

```dart
SpringMotionScope(
  theme: SpringMotionTheme.snappy.copyWith(
    quality: SpringMotionQuality.balanced,
    durationScale: 0.9,
  ),
  child: MaterialApp(home: const HomeScreen()),
)
```

- **Quality** (`SpringMotionQuality`): `premium` is the full designed
  motion and glass recipe; `balanced` keeps the same look with cheaper
  blur and shader work; `lite` favours smooth scrolling on low-end
  devices, dropping to the cheapest glass tier and the non-shader
  fallback surface for shader glass. Glass inherits it:
  premium → `SpringGlassQuality.premium`,
  balanced → `standard`, lite → `minimal` (a widget-level `quality:`
  or a `SpringGlassScope` still wins).
- **Spring feel**: presets `SpringMotionTheme.soft` / `.standard`
  (default) / `.snappy` / `.playful`, or
  `SpringMotionTheme.preset(SpringSpringPreset.playful)`. Fine-tune
  with `stiffness`, `damping`, `curve` and `durationScale`
  (1 is the designed timing, 0.5 twice as fast, 2 twice as slow).
- **Reduced motion** (`SpringReducedMotionBehavior`):
  `respectSystem` (default) follows the platform setting
  (`MediaQueryData.disableAnimations`); `alwaysReduce` always reduces;
  `fullMotion` always plays full motion — use sparingly, the platform
  setting usually reflects a real user need. Looping/ambient scenes
  settle to a still frame instead of animating.

## Performance

- Pick `SpringMotionQuality.balanced` or `.lite` (above) on lower-end
  devices, or set `SpringGlassQuality.minimal` / `.solid` on dense
  glass lists — `solid` skips the backdrop filter entirely.
- Wrap expensive animated widgets inside long scrollable lists in
  `SpringVisibilityGate`: tickers pause while the child is far outside
  the viewport and resume as it approaches (`margin`, default 240 px,
  keeps animations already running by the time the item scrolls in).
  It never changes layout, and is safe outside a `Scrollable`.

  ```dart
  SpringVisibilityGate(
    margin: 240,
    child: SpringLiveWidget(style: SpringLiveWidgetStyle.fern),
  )
  ```

- Group nearby non-overlapping glass with `SpringGlassGroup` so the
  surfaces share one backdrop capture per frame.
- Check smoothness during development with `SpringFrameOverlay` — a
  compact FPS / average frame time / jank-count pill that never
  intercepts touches and adds no layout size. Leave it disabled
  (`enabled: false`, the default) in production.

  ```dart
  SpringFrameOverlay(
    enabled: true, // development only
    child: const HomeScreen(),
  )
  ```

## Haptics

Widgets report selection, success, warning and impact through
`SpringHaptics` instead of calling `HapticFeedback` directly, so one
configuration controls the whole package. Rapid repeats are throttled,
so a drag crossing many steps ticks at a readable rate instead of
vibrating every frame.

```dart
// Once, app-wide:
SpringHaptics.configure(
  const SpringHapticsConfig(
    enabled: true,
    intensity: SpringHapticIntensity.light,
  ),
);

// Or scoped to a subtree (innermost scope wins; the previous global
// configuration is restored when the scope leaves the tree):
SpringHapticsScope(
  config: const SpringHapticsConfig(
    intensity: SpringHapticIntensity.heavy,
  ),
  child: const HomeScreen(),
)

// And from your own code:
SpringHaptics.selection();
SpringHaptics.success();
```

`SpringHapticIntensity` is `off` / `light` / `medium` (default) /
`heavy`; `enabled: false` or `off` silences everything. Events are
`SpringHapticEvent.selection` / `.success` / `.warning` / `.impact`
(also `SpringHaptics.trigger(event)` and the intensity-capped
`light()` / `medium()` / `heavy()`). Read the
ambient config with `context.springHapticsConfig`, and restore
defaults with `SpringHaptics.reset()`.

## Accessibility

- `SpringFocusable` makes a custom control reachable and operable
  without touch: keyboard focus with a visible focus ring, button
  semantics for screen readers, Enter/Space to activate, and arrow keys
  for increase/decrease (holding an arrow repeats, for sliders and
  steppers). Give it a `label` so assistive technology can name the
  control; pointer gestures stay with the child, so wrapping an
  existing tappable widget does not double its gesture semantics.
- `SpringTouchTarget` guarantees a minimum touch target (48 px by
  default, the platform guideline) around a visually small control
  without changing how the child itself is laid out.
- `SpringDecorative` marks artwork, background shapes and icon glyphs
  a neighbouring label already describes as purely decorative, so
  screen readers do not announce them as meaningless elements.
- `SpringAccessibleButton` combines all three around any visual child:
  minimum touch target, tap handling, keyboard activation, focus ring
  and button semantics; it is enabled exactly when `onPressed` is
  non-null.

```dart
SpringAccessibleButton(
  label: 'Add to favourites',
  onPressed: () {},
  child: const Icon(Icons.favorite_border_rounded),
)

SpringFocusable(
  label: 'Quantity',
  onIncrease: () => setState(() => _qty++),
  onDecrease: () => setState(() => _qty--),
  child: QuantityStepper(
    value: _qty,
    onChanged: (v) => setState(() => _qty = v),
  ),
)
```

## Usage by category

Every widget is controlled: you own the value (`_index`, `_on`,
`_checked`, `_qty` below are fields of your `State`), the widget
reports changes through `onChanged` / `onTap`, and optional `color`,
`height` and `iconSize` parameters restyle a single widget without
touching the app palette. The example app shows a copyable snippet
under every demo.

### Navigation bars (30 demos)

```dart
LiquidGlassNavBar(
  items: const [
    NavItem(Icons.home_rounded, 'Home'),
    NavItem(Icons.route_rounded, 'Route'),
    NavItem(Icons.notifications_rounded, 'Alerts', badge: 3),
    NavItem(Icons.person_rounded, 'Profile'),
  ],
  index: _index,
  onChanged: (i) => setState(() => _index = i),
  color: Colors.teal, // optional: recolors this bar only
  height: 72,         // optional
  iconSize: 26,       // optional
)
```

All thirty bars (`FloatingPillNavBar`, `WavyNavBar`, `NextGenNavBar`
with twelve liquid-glass styles including `hop` and `liquidNotch`,
`DynamicIslandNavBar`, …) share this shape: `items`, `index`,
`onChanged`, plus `color` / `iconSize` (and `height` where the bar
does not expand).

### Tabs (19 demos)

```dart
LiquidLensTabs(
  labels: const ['Overview', 'Activity', 'Profile'],
  index: _index,
  onChanged: (i) => setState(() => _index = i),
  color: Colors.deepPurple,
)
```

All nineteen tab styles take `labels` (or `items` for
`IconExpandTabs`), `index`, `onChanged`, `color` and `height`.
`DirectionalTabs` can also run uncontrolled: omit `index` and it
manages its own selection.

### Toggles (27 demos)

```dart
SpringToggle(
  value: _on,
  style: SpringToggleStyle.magnetSnap, // 28 styles
  onChanged: (v) => setState(() => _on = v),
  color: Colors.green,
)

ElasticToggle(
  value: _on,
  icon: Icons.wifi_rounded,
  onChanged: (v) => setState(() => _on = v),
)
```

### Buttons, inputs and the rest

```dart
SpringActionButton(label: 'Log in', onTap: () {})
SpringButton(label: 'Get started', style: SpringButtonStyle.liquidGlass, onTap: () {})
SpringTextField(label: 'EMAIL', hint: 'you@example.com')
showSpringSheet(context, title: 'Choose', builder: (_) => const SchedulePicker());
SpringCheckbox(value: _checked, label: 'Accept terms', onChanged: (v) {})
QuantityStepper(value: _qty, onChanged: (v) {})
```

## Colour palettes

Pick a preset and the whole widget set recolors — gradients, selected
states and accents follow the active palette in both themes:

```dart
SpringPaletteScope(
  palette: SpringPalettes.midnightEmerald,
  child: MaterialApp(
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: SpringPalettes.midnightEmerald.primary,
      ),
    ),
    home: const HomeScreen(),
  ),
)
```

Each `SpringPalette` carries six shades (dark to light), `primary`,
`deep`, `accent`, and `backgroundDark` / `backgroundLight` tints.
Read the active palette anywhere with `context.springPalette`,
`context.springPrimary`, `context.springDeep`, `context.springAccent`
or `context.springFlood` (the signature gradient). Without a scope,
widgets use the default `SpringPalettes.springBlue` brand blue.
Browse all thirty-six in `SpringPalettes.all` — the example app has a
swatch picker on its home screen.

## Widget catalogue

**Navigation (30) & Tabs (19) & Dock & Toolbar (13) & Lists & Rows (9)**
— `LiquidGlassNavBar`, `FloatingPillNavBar`, `DotIndicatorNavBar`, `CenterFabNavBar`, `LabelNavBar`, `TopSegmentNav`, `SideRailNav`, `ScrollShrinkNavBar`,
`GooeyCenterNavBar`, `SaggingBallNavBar`, `WavyNavBar`, `PogoNavBar`,
`MagneticNavBar`, `InkWipeNavBar`, `DynamicIslandNavBar`, `OrbitNavBar`,
`ElasticRopeNavBar`, `LiquidSplitNavBar`, `ParticleTrailNavBar`, `LiquidTabs`, `LiquidLensTabs`, `GooeyTabs`, `UnderlineMorphTabs`,
`IconExpandTabs`, `PillSlideTabs`, `SegmentedGlassTabs`, `MagneticSnapTabs`, `WaveFillTabs`, `OrbitDotTabs`, `Flip3DTabs`, `ElasticRopeTabs`, `ParticleBurstTabs`, `TextScrambleTabs`, `MagneticDock`,
`ExpandingActionBar`, `ElasticDrawer`, `RadialMenu`, `GooeyFabMenu`,
`MorphingToolbar`, `MorphingEditToolbar` (plus button morphs open into an
editing grid: Trim, Crop, Enhance, Text, Audio, Speed, Duplicate, Undo,
Share, Save, Delete, Close),
`QuickSearchExpand`, `PaginationPill`, `DirectionalTabs`, `TapPillGlide`,
`OriginMenu`, `AccordionReveal`

**Inputs (24)** — `SpringModernInput` with 24 input demos (26 styles in the library) (floating glass, neon border, search expand, password vault, OTP morph, PIN pad, card field, voice wave and more), plus `SpringTextField`.
- **Date & Time Pickers (29)** — grouped date first, then schedule, then time: `LiquidGlassCalendar` (month page-flip, tap/slide range, Done pill morph), `SchedulePicker`, and `SpringDateTimePicker` with 27 styles (range glass, wheel date, week strip, month/year, quick chips, glass capsule morph calendar, lens glide calendar, page-flip calendar (drag the month page, it turns in 3D around the spine like real paper), tear-off desk calendar (pull the sheet down, it rips along the perforation and next month is revealed), spiral flip wall calendar (leaf flips up over metal rings), orbit date (days ride an ellipse around the month planet), origami month (creased panels unfold flat), arch week, cylinder drum, slot grid, alarm repeat, drag-to-book timeline, realistic analog clock dial with hour/minute/ticking second hands, time wheel, duration, liquid ruler dial, sun/moon sky arc, sundial (drag the sun, the gnomon shadow reads the time), water clock (drag the liquid surface, the level reads the time), hour-to-minute morph clock, flip clock, odometer duration).
**Sliders (18)** — `SpringSlider` (15 styles: aurora, ruler, orb, wave, liquidGlass, gooey, waveTide, magneticSnap, neonGlow, bubblePop, rangeDual, verticalGlass, elasticRope, particleTrail, arcSlider) plus standalone slider demos.
**Toggles (27)** — `SpringToggle` (28 styles), `ElasticToggle`, `ToggleSquash`.
**Checkbox & Radio (22)** — `SpringCheckbox` (14 styles), `SpringRadio` (7 styles).
**Quantity Selectors (21)** — `QuantityStepper` (21 styles: pill, rolling, expand, dial, swipe, split, ticker, elastic mercury, coin stack, stretch drag, blur roll, liquid fill, orbit, hold repeat, morph add, wave number, glass lens, scroll picker, quick presets, stock selector, case unit).
**Rating (23)** — star/heart/face/bar/gem ratings with real emoji glyphs and per-style morphs, including `LiquidRating` and `StarCascade`.

**Buttons (19)** — `SpringActionButton`, `SlideToConfirm`, `HoldToConfirm`,
`SpringButton` (8 styles: glass, liquid glass, neumorphic, brutalist, aurora glow, clay, tactile 3D, morphing), `MagneticButton`, `ShineSweepButton`, `MorphBlobButton`, `SplitConfirm`,
`ButtonToProgress`, `CopyToCheck`, `AddToCartFly`, `SnowCapButton`,
`PressScale`

**Feedback (17) & Icons (13)** — `ToastStack`, `UndoCountdown`, `SuccessBadge`,
`ConfettiCannon`, `ReactionDock`, `BellRing`, `OfflineBanner`,
`EmptyErrorState`, `PullRefreshOrb`, `FaceIdUnlock`, `MagneticSave`,
`SwipeDeleteRow`, `LiveDownloadButton`, animated icon morphs

**Charts & Numbers (20) & Cards (18)** — `DonutChart`, `BarChartGrow`, `HeatmapCalendar`,
`SparklineTile`, `SpringGauge`, `FareBreakdown`, `PassBalanceSplit`,
`SlotOdometer`, `FlipClock`, `CountdownRing`, `RollingNumber`,
`LiveRouteTimeline`, `ReorderStops`, `SwapRouteCard`

**Effects (20)** — `AuroraMeshCard`, `HoloTiltCard`, `ParticleField`,
`StarfieldWarp`, `FractalSpiral`, `BreathingOrb`, `AiThinking`,
`NeonRoute`, `GradientBeamCard`, `SpotlightCard`, `RippleTapSurface`,
`MagneticDotGrid`, `LiquidHeart`, `DoubleTapHeart`, `TextScramble`,
`CircularTextBadge`, `LiquidWaveRing`, `GlassBox`

**Micro Animations (28)** — `SpringMicroAnimation` (22 scenes: 11
e-commerce — addToCart, saveWishlist, secureCheckout, trackOrder,
outForDelivery, packageDelivered, discountTag, priceDrop, clipCoupon,
paymentSuccess, easyReturns; 10 healthcare — heartBeat, pillPop,
dnaSpin, syringeFill, tempRise, doctorCall, labSpin, crossBuild,
breathBloom, stepRing; and receiptPrint)
and `SpringLiveWidget` (6 realistic live widgets: brew, lineB,
calm, fern, tempo, tide — every scene drawn entirely in code
with `CustomPaint`, no image or asset files, with layered
materials, contact shadows, film grain, a slow cinematic
camera drift, moving light and drifting particles). Tap any scene to
replay it.

**Feed Motion (6)** — 6 demos covering every option in each set:
`SpringTiltShineCard` (9 shine finishes over a solid card edge, with
parallax, moving shadow and spin), `SpringClipChart` (17 chart types
revealed by clip rect, drag scrubbing with crosshair tooltip),
`SpringExpandableCard` (fullscreen, dialog, sheet and custom morphs with
snappy/bouncy/gentle spring physics and drag-to-dismiss),
`SpringPullRefresh` (fixed, follow and unFollow motion across 10
indicator appearances), `SpringFeedOtp` (10 OTP choreographies:
slingshot key and avatar, blob, sigil, nexus, lightning, liquid, motion,
standard and custom) and `SpringSnackBarView` (all 36 snackbar styles
and 10 types rendered inline, no Overlay, with countdown progress,
close and action)

**Loaders (13)** — `LoaderPack`, `SkeletonTripCard`, `TypingDots`,
`PulseRings`, `BatteryCharge`, `MicroBoard56`

**And more** — `LiveIsland`, `GuardianProfileCard`, `StudentAvatarStack`,
`BookingStepper`, `BentoTripSummary`, `ParticleGiftCard`, `DynamicCall`,
`SpringLaunchPin`, `HeavyLimitCard`, `EqualizerVolume`, `StarCascade`,
`LiquidRating`, `MarqueeTicker`, `OrbitAvatars`, `VoiceWaveform`,
`GradientAvatarRing`, `StackedCardDeck`, `SharedMorphCard`,
`ParallaxHeader`, `OverscrollCascade`

## Example playground

Run the example app to try all 389 demos. It opens in dark (night)
theme; pull the bulb cord in the top-right corner for light theme, and
tap a palette swatch to recolor the whole app. Widgets are grouped in
strict per-type categories, and the home screen is a playground:

- **Search** across every demo, with a **category filter** to narrow
  the list to one category
- **Favourites** — star any demo to pin it in a Favourites strip
- **Recently viewed** — the last demos you opened, most recent first
  (session only, clearable)
- **Playground controls** — live motion quality
  (premium/balanced/lite), spring preset (soft/standard/snappy/
  playful), duration scale, reduced-motion toggle, haptics on/off and
  intensity, and the frame-rate overlay, applied to the whole app
  through the same `SpringMotionScope` / `SpringHapticsScope` APIs
  described above
- A copyable **Show code** snippet under every demo

```bash
cd example
flutter pub get
flutter run
```

## Project structure

Widgets live in category folders under `lib/src/` — `theme`, `core`,
`navigation`, `inputs`, `pickers`, `buttons`, `feedback`, `charts`,
`effects`, `micro` and `feed` — with the modular entrypoints listed
above at `lib/*.dart`. One import still gives you everything:

```dart
import 'package:spring_ui/spring_ui.dart';
```

## License

MIT — see [LICENSE](LICENSE).
