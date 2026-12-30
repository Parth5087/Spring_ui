# Spring UI

**100+ premium, spring-animated Flutter widgets** — liquid glass navigation,
buttons, inputs, charts, loaders and effects. Zero dependencies, dark and
light themes, and motion that stays smooth on every phone.

## Features

- **100+ widgets** in one import — navigation, inputs, feedback, charts,
  loaders and custom-painted effects
- **Spring physics everywhere** — elastic pills, squash toggles, gooey
  menus, rubber-band overscroll
- **Liquid glass surfaces** — clear frosted navigation with a sliding lens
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
- **Type sets** — fourteen checkbox styles (`SpringCheckbox`) and seven radio styles (`SpringRadio`), twenty-one quantity
  steppers (`QuantityStepper`: pill, rolling, expand, dial, swipe, split,
  ticker, elastic mercury, coin stack, stretch drag, blur roll, liquid
  fill, orbit, hold repeat, morph add, wave number, glass lens, scroll picker, quick presets, stock selector, case unit), twenty-eight toggle styles (`SpringToggle`),
  eight 2026/27 button styles (`SpringButton`: glass, liquid glass,
  neumorphic, brutalist, aurora glow, clay, tactile 3D, morphing),
  seven navigation bars, icon morphs and more
- **Micro Animations** — `SpringMicroAnimation` with 22 looping scene
  stories: 11 e-commerce (add to cart, wishlist, checkout, tracking,
  delivery, discount, price drop, coupon, payment, returns), 10
  healthcare (heart beat, pill pop, DNA, syringe, temperature, doctor
  call, lab spin, cross build, breath bloom, step ring) and a receipt
  that prints and tears off. Tap any scene to replay it
- **Live Widgets** — 3 full shader scenes with custom Dart physics and no
  extra package: Cutting Chai (hold to pour, dip the biscuit, double-tap
  to sip), Tide (touch the sea, drag the moon, boat wake and foam) and
  Lotus (drag to turn a 3D bloom, tap the water, double-tap to open or
  rest). Chai and Tide can lean with the phone when the host app supplies
  the optional native tilt channel described below
- **Zero dependencies** — only Flutter itself
- **Haptics and reduced-motion support** built in
- **Production widgets included** — text field, button states, bottom
  sheet, PIN pad, seat map, schedule picker and more

## Install

```yaml
dependencies:
  spring_ui: ^0.2.0
```

```dart
import 'package:spring_ui/spring_ui.dart';
```

## Quick start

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

## Usage by category

Every widget is controlled: you own the value, the widget reports
changes through `onChanged` / `onTap`, and optional `color`,
`height` and `iconSize` parameters restyle a single widget without
touching the app palette. The example app shows a copyable snippet
under every demo.

### Navigation bars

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

All thirty-four controlled bars (`FloatingPillNavBar`, `WavyNavBar`, `NextGenNavBar` with twelve liquid-glass styles including `hop` and `liquidNotch`,
`DynamicIslandNavBar`, …) share this shape: `items`, `index`,
`onChanged`, plus `color` / `iconSize` (and `height` where the bar
does not expand).

The category opens with four liquid-glass bars — `SpringGlassLensNavBar`
(drag the clear lens), `SpringHopGlassNavBar` (the ball hops between
tabs), `SpringLiquidNotchNavBar` (the bump melts along the top edge)
and `SpringNamePillNavBar` (the selected tab expands to show its
name). They are the supplied Glass Navigation bars kept whole —
original shader, geometry and spring physics — with only the scene
background (transparent outside the bar) and its light/dark mode
removed, so they sit on your own background and follow your app
theme. They render through the bundled `shaders/nav.frag`
with custom Dart spring physics and no extra package, and pause
off-screen at an adaptive resolution like the Live Widgets scenes.
`color`, `height`, `iconSize` and `enableHaptics` customise each bar.

### Tabs

The category opens with `SpringLiquidTabBar` — the updated supplied
Liquid Tab Bar kept whole. It is a single self-contained widget: no
extra package and no shader, the bar, glass lens and vector icons are
painted in Dart over a real backdrop blur. It sits on your own
background and follows your app theme (pass `dark:` to force one).
Tap or drag the clear glass lens; it lifts, stretches with velocity
and settles into a resting pill, and its ticker stops once settled
so an idle bar costs no frames.

```dart
SpringLiquidTabBar(
  items: const [
    NavItem(Icons.chat_bubble_outline_rounded, 'Chat'),
    NavItem(Icons.newspaper_rounded, 'News'),
    NavItem(Icons.lightbulb_outline_rounded, 'Ideas'),
    NavItem(Icons.check_box_outlined, 'Tasks'),
    NavItem(Icons.group_outlined, 'People'),
  ],
  index: _index,
  onChanged: (i) => setState(() => _index = i),
)
```

```dart
LiquidLensTabs(
  labels: const ['Overview', 'Activity', 'Profile'],
  index: _index,
  onChanged: (i) => setState(() => _index = i),
  color: Colors.deepPurple,
)
```

The other tab styles take `labels` (or `items` for `IconExpandTabs`
and `SpringLiquidTabBar`), `index`, `onChanged`, `color` and
`height`; `SpringLiquidTabBar` also takes `enableHaptics` and an
optional `dark` override.
`DirectionalTabs` can also run uncontrolled: omit `index` and it
manages its own selection.

### Toggles

```dart
SpringToggle(
  value: _on,
  style: SpringToggleStyle.magnetSnap, // 22 styles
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

**Navigation** — `SpringGlassLensNavBar`, `SpringHopGlassNavBar`, `SpringLiquidNotchNavBar`, `SpringNamePillNavBar` (liquid-glass shader bars), `LiquidGlassNavBar`, `FloatingPillNavBar`, `DotIndicatorNavBar`, `CenterFabNavBar`, `LabelNavBar`, `TopSegmentNav`, `SideRailNav`, `ScrollShrinkNavBar`,
`GooeyCenterNavBar`, `SaggingBallNavBar`, `WavyNavBar`, `PogoNavBar`,
`MagneticNavBar`, `InkWipeNavBar`, `DynamicIslandNavBar`, `OrbitNavBar`,
`ElasticRopeNavBar`, `LiquidSplitNavBar`, `ParticleTrailNavBar`, `LiquidTabs`, `LiquidLensTabs`, `GooeyTabs`, `UnderlineMorphTabs`,
`IconExpandTabs`, `PillSlideTabs`, `SegmentedGlassTabs`, `MagneticSnapTabs`, `WaveFillTabs`, `OrbitDotTabs`, `Flip3DTabs`, `ElasticRopeTabs`, `ParticleBurstTabs`, `TextScrambleTabs`, `SpringLiquidTabBar`, `MagneticDock`,
`ExpandingActionBar`, `ElasticDrawer`, `RadialMenu`, `GooeyFabMenu`,
`MorphingToolbar`, `MorphingEditToolbar` (plus button morphs open into an
editing grid: Trim, Crop, Enhance, Text, Audio, Speed, Duplicate, Undo,
Share, Save, Delete, Close),
`QuickSearchExpand`, `PaginationPill`, `DirectionalTabs`, `TapPillGlide`,
`OriginMenu`, `AccordionReveal`

**Inputs** — `SpringModernInput` with 24 input demos (26 styles in the library) (floating glass, neon border, search expand, password vault, OTP morph, PIN pad, card field, voice wave and more), plus `SpringTextField`.
- **Date & Time Pickers** — 29 demos grouped date first, then schedule, then time: `LiquidGlassCalendar` (month page-flip, tap/slide range, Done pill morph), `SchedulePicker`, and `SpringDateTimePicker` with 27 styles (range glass, wheel date, week strip, month/year, quick chips, glass capsule morph calendar, lens glide calendar, page-flip calendar (drag the month page, it turns in 3D around the spine like real paper), tear-off desk calendar (pull the sheet down, it rips along the perforation and next month is revealed), spiral flip wall calendar (leaf flips up over metal rings), orbit date (days ride an ellipse around the month planet), origami month (creased panels unfold flat), arch week, cylinder drum, slot grid, alarm repeat, drag-to-book timeline, realistic analog clock dial with hour/minute/ticking second hands, time wheel, duration, liquid ruler dial, sun/moon sky arc, sundial (drag the sun, the gnomon shadow reads the time), water clock (drag the liquid surface, the level reads the time), hour-to-minute morph clock, flip clock, odometer duration).
**Sliders** — `SpringSlider` (15 styles: aurora, ruler, orb, wave, liquidGlass, gooey, waveTide, magneticSnap, neonGlow, bubblePop, rangeDual, verticalGlass, elasticRope, particleTrail, arcSlider)

**Buttons and actions** — `SpringActionButton`, `SlideToConfirm`, `HoldToConfirm`,
`SpringButton` (8 styles), `MagneticButton`, `ShineSweepButton`, `MorphBlobButton`, `SplitConfirm`,
`ButtonToProgress`, `CopyToCheck`, `AddToCartFly`, `SnowCapButton`,
`PressScale`

**Feedback** — `ToastStack`, `UndoCountdown`, `SuccessBadge`,
`ConfettiCannon`, `ReactionDock`, `BellRing`, `OfflineBanner`,
`EmptyErrorState`, `PullRefreshOrb`, `FaceIdUnlock`, `MagneticSave`,
`SwipeDeleteRow`, `LiveDownloadButton`

**Charts and data** — `DonutChart`, `BarChartGrow`, `HeatmapCalendar`,
`SparklineTile`, `SpringGauge`, `FareBreakdown`, `PassBalanceSplit`,
`SlotOdometer`, `FlipClock`, `CountdownRing`, `RollingNumber`,
`LiveRouteTimeline`, `ReorderStops`, `SwapRouteCard`

**Effects** — `AuroraMeshCard`, `HoloTiltCard`, `ParticleField`,
`StarfieldWarp`, `FractalSpiral`, `BreathingOrb`, `AiThinking`,
`NeonRoute`, `GradientBeamCard`, `SpotlightCard`, `RippleTapSurface`,
`MagneticDotGrid`, `LiquidHeart`, `DoubleTapHeart`, `TextScramble`,
`CircularTextBadge`, `LiquidWaveRing`, `GlassBox`

**Micro Animations** — `SpringMicroAnimation` (22 scenes: addToCart,
saveWishlist, secureCheckout, trackOrder, outForDelivery,
packageDelivered, discountTag, priceDrop, clipCoupon, paymentSuccess,
easyReturns, heartBeat, pillPop, dnaSpin, syringeFill, tempRise,
doctorCall, labSpin, crossBuild, breathBloom, stepRing, receiptPrint)

**Live Widgets** — `SpringLiveWidget` with `SpringLiveWidgetStyle.chai`,
`.tide` and `.lotus`, or the individual `SpringChaiLiveWidget`,
`SpringTideLiveWidget` and `SpringLotusLiveWidget`. Each scene is rendered
by a bundled fragment shader (`shaders/chai.frag`, `shaders/tide.frag`,
`shaders/lotus.frag`, registered in the package pubspec) and driven by
custom Dart physics, touch and haptics. `height`, `borderRadius`,
`enableHaptics` and `showCaption` customise every scene; Chai and Tide
also accept `enableTilt`.

```dart
SpringLiveWidget(style: SpringLiveWidgetStyle.tide)

// Or one scene directly:
SpringChaiLiveWidget(height: 560)
SpringLotusLiveWidget(height: 560)
```

### Optional phone tilt for Live Widgets

Chai and Tide read an optional native accelerometer `EventChannel` named
`app/tilt`. No extra package is used. Without the channel both scenes run
normally; with it, the chai surface and the sea lean with the phone.

Reference native sources are in the example app:

- Android: [`example/native/android/MainActivity.kt`](example/native/android/MainActivity.kt)
  — keep your own first `package ...` line, then use the supplied
  `MainActivity` code below it.
- iOS: [`example/native/ios/TiltStream.swift`](example/native/ios/TiltStream.swift)
  — add `import CoreMotion` to `AppDelegate.swift`, paste the
  `TiltStream` class at the end of that file, and register it exactly as
  the comments at the top of `TiltStream.swift` show for your template
  (`TiltStream.register(with: self)` in `didFinishLaunching`, or
  `TiltStream.register(with: engineBridge.pluginRegistry)` in
  `didInitializeImplicitFlutterEngine`).

Native code does not arrive by hot reload: fully stop and restart the app
after adding it.

**Feed Motion** — 6 demos covering every option in each set:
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

**Loaders** — `LoaderPack`, `SkeletonTripCard`, `TypingDots`,
`PulseRings`, `BatteryCharge`, `MicroBoard56`

**And more** — `LiveIsland`, `GuardianProfileCard`, `StudentAvatarStack`,
`BookingStepper`, `BentoTripSummary`, `ParticleGiftCard`, `DynamicCall`,
`SpringLaunchPin`, `HeavyLimitCard`, `EqualizerVolume`, `StarCascade`,
`LiquidRating`, `MarqueeTicker`, `OrbitAvatars`, `VoiceWaveform`,
`GradientAvatarRing`, `StackedCardDeck`, `SharedMorphCard`,
`ParallaxHeader`, `OverscrollCascade`

## Example

Run the example app to try every widget. It opens in dark (night) theme;
pull the bulb cord in the top-right corner for light theme, and tap a
palette swatch to recolor the whole app. Widgets are
grouped in strict per-type categories with search across all of them:

```bash
cd example
flutter pub get
flutter run
```

## Project structure

Widgets live in category folders under `lib/src/` — `theme`, `core`,
`navigation`, `inputs`, `buttons`, `feedback`, `charts`, `effects`,
`micro`, `feed` and `live`. Live Widget and glass-navigation shaders live in `shaders/`.
One import still gives you everything:

```dart
import 'package:spring_ui/spring_ui.dart';
```

## License

MIT — see [LICENSE](LICENSE).
