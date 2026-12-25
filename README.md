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
- **Type sets** — five checkbox styles (`SpringCheckbox`), three quantity
  steppers (`QuantityStepper`), eight toggle styles (`SpringToggle`),
  eight 2026/27 button styles (`SpringButton`: glass, liquid glass,
  neumorphic, brutalist, aurora glow, clay, tactile 3D, morphing),
  seven navigation bars, icon morphs and more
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
AppButton(label: 'Log in', onTap: () {})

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
AppTextField(
  label: 'EMAIL',
  hint: 'you@example.com',
  icon: Icons.person_rounded,
)

// Modal bottom sheet with drag handle
showAppSheet(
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

`AppColor` remains available as a backwards-compatible alias.

## Widget catalogue

**Navigation** — `LiquidGlassNavBar`, `FloatingPillNavBar`, `DotIndicatorNavBar`, `CenterFabNavBar`, `LabelNavBar`, `TopSegmentNav`, `SideRailNav`, `LiquidTabs`, `MagneticDock`,
`ExpandingActionBar`, `ElasticDrawer`, `RadialMenu`, `GooeyFabMenu`,
`QuickSearchExpand`, `PaginationPill`, `DirectionalTabs`, `TapPillGlide`,
`OriginMenu`, `AccordionReveal`

**Inputs** — `AppTextField`, `OtpFusion`, `PinPad`, `LiquidGlassCalendar`,
`SchedulePicker`, `PasswordStrengthField`, `RadioBloom`, `SeatMap`,
`ChildSelector`, `ChatComposer`, `DetentScrubber`, `VelocityTiltSlider`,
`ElasticToggle`, `ToggleSquash`, `SeatStepper`

**Buttons and actions** — `AppButton`, `SlideToConfirm`, `HoldToConfirm`,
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
pull the bulb cord in the top-right corner for light theme. Widgets are
grouped in strict per-type categories with search across all of them:

```bash
cd example
flutter pub get
flutter run
```

## Project structure

Widgets live in category folders under `lib/src/` — `theme`, `core`,
`navigation`, `inputs`, `buttons`, `feedback`, `charts` and `effects`.
One import still gives you everything:

```dart
import 'package:spring_ui/spring_ui.dart';
```

## License

MIT — see [LICENSE](LICENSE).
