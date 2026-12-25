# Spring UI

**100 premium, spring-animated Flutter widgets** — liquid glass navigation,
buttons, inputs, charts, loaders and effects. Zero dependencies, light theme,
smooth on every phone.

## Install

```yaml
dependencies:
  spring_ui: ^0.1.0
```

```dart
import 'package:spring_ui/spring_ui.dart';
```

## Quick start

```dart
// Primary button with loading + success states
AppButton(label: 'Login', onTap: () {})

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
OtpFusion(onCompleted: (code) {})

// Date range calendar — tap-tap or slide
LiquidGlassCalendar(onRangeChanged: (start, end) {})
```

## Widgets

Navigation: `LiquidGlassNavBar`, `LiquidTabs`, `MagneticDock`,
`ExpandingActionBar`, `ElasticDrawer`, `RadialMenu`, `GooeyFabMenu`,
`QuickSearchExpand`, `PaginationPill`, `DirectionalTabs`, `TapPillGlide`

Inputs: `AppTextField`, `OtpFusion`, `PinPad`, `LiquidGlassCalendar`,
`SchedulePicker`, `PasswordStrengthField`, `RadioBloom`, `SeatMap`,
`ChildSelector`, `ChatComposer`, `DetentScrubber`, `VelocityTiltSlider`

Buttons & actions: `AppButton`, `SlideToConfirm`, `HoldToConfirm`,
`MagneticButton`, `ShineSweepButton`, `MorphBlobButton`, `SplitConfirm`,
`ButtonToProgress`, `CopyToCheck`, `AddToCartFly`, `SnowCapButton`

Feedback: `ToastStack`, `UndoCountdown`, `SuccessBadge`, `ConfettiCannon`,
`ReactionDock`, `BellRing`, `OfflineBanner`, `EmptyErrorState`,
`PullRefreshOrb`, `FaceIdUnlock`, `MagneticSave`

Charts & data: `DonutChart`, `BarChartGrow`, `HeatmapCalendar`,
`SparklineTile`, `SpringGauge`, `FareBreakdown`, `PassBalanceSplit`,
`SlotOdometer`, `FlipClock`, `CountdownRing`

Effects: `AuroraMeshCard`, `HoloTiltCard`, `ParticleField`, `StarfieldWarp`,
`FractalSpiral`, `BreathingOrb`, `AiThinking`, `NeonRoute`,
`GradientBeamCard`, `SpotlightCard`, `RippleTapSurface`, `MagneticDotGrid`,
`LiquidHeart`, `DoubleTapHeart`, `TextScramble`, `CircularTextBadge`

Loaders: `LoaderPack`, `SkeletonTripCard`, `TypingDots`, `PulseRings`,
`BatteryCharge`, `LiveDownloadButton`, `MicroBoard56`

And more: `LiveIsland`, `ElasticToggle`, `ToggleSquash`, `SeatStepper`,
`SwipeDeleteRow`, `ReorderStops`, `SwapRouteCard`, `LiveRouteTimeline`,
`StackedCardDeck`, `SharedMorphCard`, `ParallaxHeader`, `OverscrollCascade`,
`AccordionReveal`, `OriginMenu`, `BentoTripSummary`, `GuardianProfileCard`,
`StudentAvatarStack`, `BookingStepper`, `ParticleGiftCard`, `DynamicCall`,
`SpringLaunchPin`, `HeavyLimitCard`, `EqualizerVolume`, `StarCascade`,
`LiquidRating`, `MarqueeTicker`, `OrbitAvatars`, `VoiceWaveform`,
`GradientAvatarRing`, `LiquidWaveRing`, `GlassBox`, `PressScale`,
`RollingNumber`

## Example

Run the example app to try every widget:

```bash
cd example
flutter run
```

## License

MIT
