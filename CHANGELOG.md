## 0.2.0
- **Glass visual regressions:** the `GlassBox` edge glint is now
  stroked along the rounded-rect rim instead of as an ellipse
  inscribed in the rect, which cut a large white arc across tall
  cards (home category cards); bevel/contour softened to match.
  `SpringLiquidGlass` re-measures its global rect on scroll (a
  cached rect left the shader body behind at its old screen
  position, flattening the Liquid Glass Nav Bar under its icons)
  and paints a faint layout-sized glass base under the shader so
  the body keeps its full shape while re-measuring. The nav
  resting pill is a translucent clear-glass oval instead of a
  near-black fill, and the badge sits fully inside the bar.
  Geometry is identical at premium/balanced/lite quality; only
  effect cost changes. No API or demo-count change (389 demos).
- **Compile fixes:** navigation `part` directives moved before all
  declarations; example search field semantics moved from the invalid
  `InputDecoration.semanticsLabel` to a `Semantics` wrapper; a
  non-const `Semantics` removed from a const expression; a nullable
  builder child asserted in Date & Time; `durationFor` called on
  `context.springMotion` (not on `BuildContext`); num clamp results
  converted with `toDouble()`; ten duplicated `child:` labels removed
  in Effects; missing glass-extension import added in Micro
  Animations; `math.abs` replaced with `dirX.abs()`. No visual, API
  or demo-count change (389 demos).
- **Core systems, modular imports, playground and pub.dev polish
  (389 demos, counts unchanged):** nine improvements, no demo added,
  removed or renumbered, and no existing widget API changed.
  (1) **Motion quality** — `SpringMotionQuality.premium/balanced/lite`
  tiers trade glass blur/shader work for speed on lower-end devices,
  inherited by `GlassBox`/`SpringLiquidGlass`.
  (2) **Motion theme & scope** — immutable `SpringMotionTheme`
  (quality, `durationScale`, stiffness, damping, curve) with
  `soft`/`standard`/`snappy`/`playful` presets and
  `SpringSpringPreset`, applied per subtree with `SpringMotionScope`
  and read via `context.springMotion` / `context.springQuality`;
  no scope means the original designed motion, fully opt-in.
  (3) **Reduced motion** — `SpringReducedMotionBehavior`
  (`respectSystem` default, `alwaysReduce`, `fullMotion`) honoured by
  looping/ambient scenes, which settle to a still frame.
  (4) **Performance tools** — `SpringVisibilityGate` pauses tickers
  for animated widgets far outside the viewport in long lists, and
  `SpringFrameOverlay` shows FPS / frame time / jank count during
  development (disabled by default, never intercepts touches).
  (5) **Central haptics** — `SpringHaptics` with
  `SpringHapticsConfig`, `SpringHapticIntensity` (off/light/medium/
  heavy) and `SpringHapticEvent` (selection/success/warning/impact),
  set globally with `SpringHaptics.configure` or per subtree with
  `SpringHapticsScope`; rapid repeats are throttled so drags tick at
  a readable rate.
  (6) **Accessibility** — `SpringFocusable` (keyboard focus ring,
  button semantics, Enter/Space activation, arrow-key
  increase/decrease with repeat), `SpringTouchTarget` (48 px minimum
  target), `SpringDecorative` (hide artwork from assistive
  technology) and `SpringAccessibleButton` combining all three.
  (7) **Modular entrypoints** — `navigation.dart`, `tabs.dart`,
  `toggles.dart`, `inputs.dart`, `buttons.dart`, `pickers.dart`,
  `feedback.dart`, `charts.dart`, `effects.dart`, `micro.dart`,
  `feed_motion.dart`, `glass.dart`, `motion.dart` and `theme.dart`
  beside the all-in-one `spring_ui.dart`; each also exports the
  theme/glass/motion core, and importing several together is safe.
  (8) **Example playground** — favourites, recently viewed (session
  only), search with category filter, and live controls for motion
  quality, spring preset, duration scale, reduced motion, haptics
  and the frame overlay, wired through the same public scopes.
  (9) **Pub.dev polish** — README counts synced to the real 389 demos
  across 20 categories (demos distinguished from public widget/style
  counts), new sections for motion quality/theme, haptics,
  accessibility, modular imports, performance/reduced motion and the
  playground; pubspec description, topics, documentation and
  issue-tracker URLs completed. Screenshots/GIF for the pub.dev page
  are still pending — no screenshot files exist in the repo yet, so
  none are declared in pubspec. Zero dependencies, as before.
- **Detailed motion pass (Micro 23-28, liquid glass, Date & Time):**
  anticipation, follow-through, secondary motion, contact shadows,
  light falloff and spring settle deepened across the coding-only live
  widgets, hero glass surfaces (shader dent/glow, anisotropic squash,
  clamped nav lens, dock/toolbar/buttons) and Date & Time Pickers
  (especially Tear-Off, Spiral Flip, Orbit Date, Origami Month,
  Sundial, Water Clock and Hour Minute Morph). Counts, public API
  (plus `color:` on glass surfaces/buttons), emitted values and
  category order are unchanged; previews refreshed.
- **Micro Animations live widgets coding-only realistic feel
  (23-28):** the photographic sprite mode is removed entirely —
  no generated images, no embedded WebP data, no
  `usePhotoSprites` parameter and no `ASSET_LICENSE.md`. All six
  `SpringLiveWidget` scenes are the detailed custom-painted real
  places again (tapri chai stall, station arrival, breathing
  orb, potted fern, wooden metronome, moonlit tide), now with a
  realistic filmed feel added in code: a slow eased cinematic
  camera per scene (push-in toward the pour, pan following the
  train, frame breathing with the orb, leaf sway, a tiny pulse
  on every 120 BPM beat, roll and heave with the swell), a
  moving light bloom, drifting scene particles (steam motes,
  platform sparkle, breath dust, dew, beat dust, sea spray),
  top/bottom light falloff and fine film grain over the layered
  materials and contact shadows. Zero dependencies and zero
  image assets, as before. `live_widgets_preview.html` mirrors
  the coding-only scenes with all six cards autoplaying on one
  phone screen.
- **Micro Animations live widgets real-scene redo (23-28):** all six
  `SpringLiveWidget` scenes rebuilt as detailed real places, still
  fully custom-painted with zero dependencies and no image assets,
  and the public API is unchanged. Brew is now a roadside tea
  stall: plank wall with a painted sign and shelf of steel
  glasses, a hanging bulb, an aluminium pot (brushed, dented,
  soot-darkened) boiling and frothing over a blue gas flame, then
  lifting with a striped cloth grip to pour from a height into a
  fluted cutting-chai glass that fills with layered amber chai,
  milky swirls and a froth cap, with ginger, cardamom and a tea
  strainer on the wooden counter. Line B is a real station
  arrival in side view: canopy, hanging station sign, clock,
  poster, ballast, sleepers, twin rails and a lineside signal,
  while the stainless train brakes in, opens its three sliding
  door sets with light spilling onto the tactile platform,
  boards passengers, then accelerates away through Lakeside, Old
  Town, Museum and Harbour. Calm is a volumetric orb with inner
  nebula, suspended stars, terminator shading, fresnel rim and
  particles drawn in and released with the breath. Fern is a real
  potted plant by a window: terracotta pot and saucer, granular
  soil that darkens as it wets, watering droplets with splash
  crowns, nine arching fronds unfurling leaflet by leaflet (each
  veined, staggered, with fiddlehead curls and dew), buds and a
  detailed butterfly at full growth. Tempo is a polished wooden
  metronome with grain, engraved brass scale, sliding bob,
  winding key and sheet music, at a true 120 BPM with beat dots
  and a rolling beat counter. Tide adds a cratered moon, sweeping
  lighthouse beam, tide gauge, four foam-crested wave depths and
  a planked sailboat with seamed billowing sails, rigging, wake,
  spray and reflection pitching on the swell between 0.6 m and
  2.4 m. Every live number now rolls per digit (only the changed
  digit moves, old gone before new is readable), timelines keep
  their rise-hold-settle-fall-rest shape, and softness comes from
  gradients instead of blur filters — the painter now uses no
  `MaskFilter.blur` at all, so frames stay cheap on low-end
  phones. The HTML preview `live_widgets_preview.html` is rebuilt
  to mirror the redo with all six cards visible on one phone
  screen (2 x 3 landscape grid, no scrolling to reach the last
  two), sprite-based softness instead of per-frame shadow blur,
  and a visible fallback label if a card ever fails to draw.
- **Micro Animations live widgets realistic redo (23-28):** all six
  `SpringLiveWidget` scenes repainted in far greater detail with
  physics-like timelines (rise, hold/settle, fall, rest — no
  ping-pong snap), still fully custom-painted with zero
  dependencies and no image assets. Brew gains a glazed ceramic
  cup on a saucer and scale over a wooden table, gooseneck kettle,
  tapered pour stream with splash droplets and ripples, crema
  swirl and bubble ring, layered steam and coffee beans. Line B
  runs through a lit night skyline on ballast, sleepers and twin
  rails with signals, accelerating and braking with a dwell at
  each station, detailed train front with pantograph, destination
  blind, lit doors while dwelling and headlight beams. Calm is a
  volumetric orb with inner nebula, terminator shading, rim light,
  breath rings and drifting particles. Fern unfurls nine veined
  fronds from fiddlehead curls over granular soil in a speckled
  terracotta pot, with gravity droplets, splash crowns, a layered
  flower and a detailed butterfly. Tempo is a wooden metronome
  with engraved brass scale, motion-blur needle ghosts, shaded
  sliding bob and beat pulse at a true 120 BPM. Tide layers four
  foam-crested wave depths under a cratered moon and lighthouse,
  with a planked sailboat (billowing seamed sails, rigging, wake,
  reflection) pitching on the swell. HTML preview
  `live_widgets_preview.html` rebuilt to mirror the redo,
  auto-playing all six in the 3x2 grid.
- Fix `LiquidGlassNavBar` lens overflowing the bar ends: the
  travelling lens is wider than a slot, so at the first/last item
  (and under spring overshoot) it stuck out past the bar. The lens
  centre now clamps inside the bar with a 6px margin (width capped
  on narrow bars so the clamp cannot invert), and the nearest icon
  shifts to the actual clamped lens centre so it stays centred in
  the lens while travelling, not only in the resting pill. The
  liquid-glass shader HTML preview applies the same clamp (its lens
  was unclamped and overflowed both ends). Regression test covers
  mid-flight travel to both end items.
- **Liquid glass shader engine (hero surfaces):** new `SpringLiquidGlass`
  widget backed by an original fragment shader
  (`shaders/spring_liquid_glass.frag`, registered in pubspec, zero
  dependencies, no package code copied). The backdrop refracts only
  across the hemisphere bevel rim (Snell-style offset, chromatic
  dispersion at the edge, saturation lift) and stays clear in the
  centre, with directional glint, counter-glint, dark contour and
  inner bevel shadow. A second body melts into the first through
  `mergeRect`/`mergeStrength` (smooth-min signed distance fields,
  metaball neck): the `LiquidGlassNavBar` lens now necks into its
  bar while travelling, and the bar itself, `MagneticDock`,
  `MorphingEditToolbar` and the glass / liquid glass `SpringButton`
  styles render through the shader. Pressing interactive glass dents
  the surface under the finger with a real spring settle.
  `SpringLiquidGlass.preload()` loads the shader ahead of first use.
  Where the shader cannot run (Skia, web, still loading) every hero
  surface falls back to the Phase 1 `GlassBox` recipe unchanged.
- **Phase 1 glass engine:** `GlassBox` blur now adapts to surface size (about 10 for chips, 16 for bars, 20 for cards, 24 for sheets) instead of a fixed 24 everywhere; the uniform shine border is replaced by a directional glint on the top-left/bottom-right bevel arcs, a soft dark contour on the unlit edge and a blurred inner bevel shadow for thickness; tint and glow are lighter so the glass stays clear. New `SpringGlassQuality` tiers (premium/standard/minimal/solid — solid skips the backdrop filter for dense lists), `SpringGlassGroup`/`SpringGlassScope` so nearby non-overlapping glass shares one backdrop capture per frame (example category grid uses it), and `GlassBox(interactive: true)` liquid press feel — anisotropic squash, glow blooming under the finger, spring settle — wired into the glass and liquid glass `SpringButton` styles. `PressScale` gains the same squash and touch glow everywhere it is used. Minimum Flutter is now 3.29 for grouped backdrop filters. All glass code is original Spring UI code; no package dependency added.
- **Micro Animations 6 live widgets (28 demos, 389 total):** `SpringLiveWidget` recreates six always-alive home-screen cards from a reference recording, fully custom-painted with custom logic — Brew (pour stream fills the cup 0 g to 240 g, wavy coffee surface, steam), Line B (train travels Lakeside, Old Town, Museum, Harbour with a glowing travelled track and active-station pill), Calm (breathing orb, Inhale/Hold/Exhale, expanding rings and orbit arc), Fern (plant grows, leaves unfurl and the butterfly flutters in as moisture rises 28% to 82%, droplet falls), Tempo (metronome needle with glowing bob swinging at 120 BPM, beat dots light in sequence) and Tide (layered waves rise and fall 0.6 m to 2.4 m with a sailboat riding the swell, moon and Rising/Falling readout). Dark glowing cards with name top-left and 7:42 top-right like the recording, tap to replay, reduced-motion holds a settled frame. HTML preview `live_widgets_preview.html` auto-plays all six in the recording's 3x2 grid.
- Fix Origami Month repeated panels: the four fold panels are now true slices of one month grid (full grid laid out at its real 268px height, shifted up per panel and clipped), so unfolding shows a single calendar — one weekday header, weeks 1-31 in order — instead of the weekday header and first week repeated in all four panels. The old `Align` height-factor slice was constrained to the panel height, so every panel rendered the top of the grid. Weekday row height is fixed so the grid height is exact; widget test asserts day 31 sits far below day 1 after unfolding.
- Fix compile error: `_BestDateTimePicker` now accepts `super.key`, matching its `ValueKey(widget.style)` call site so switching styles resets best-of state; example `_StaggerIn` also accepts `super.key`.
- **Date & Time detailed self-test audit (all 29 demos):** wheel day drum now stops at the real month length (no 31 Feb display/weekday/emit mismatch); Week Strip opens scrolled to the selected day; Date Range slide anchors on the finger-down cell like Liquid Glass Calendar and drag-cancel settles/emits; Month Year selected month no longer flips on first build and year chevrons disable at 2024/2030 bounds; Quick Chips labels ellipsize instead of clipping; Slot Grid initial state matches its 10:30 header; Alarm weekday circles flex at narrow widths and the repeat label reads Weekdays/Weekends only for those exact sets; Clock Dial tap advances hour to minute like Hour Minute Morph; Time Wheel footer says Midday/Midnight correctly; Duration caps at 12h; style switching resets best-of state and starts/stops the clock second hand. Page Curl/Tear-Off/Spiral now track the year across Dec-Jan (labels, weekday, emitted date), cancel restores the exact pre-flip day, Lens centre aligns to the grid, Spiral next page geometry matches the live page (no completion pop), Orbit day updates live while dragging with fling momentum, Origami toggle follows its target state (mid-animation tap reverses, semantics label matches, reduced-motion drag snaps). Arch/Cylinder drag-cancel settles and emits, Cylinder rubber ends cap below one step with no drag lag. Drag Timeline duration chips emit the synced booking, invalid/duplicate/empty `durations:` values are filtered safely, drag-cancel settles out of the busy hour, and emitted minutes can no longer be 60. Ruler/Sky drag-cancel settles; Sky tap/drag invert the painted arc geometry so the sun/moon stays under the finger; Water Clock tap mapping matches the painted level and tap settles on release; Sundial dial tap inverts the elliptical labels. Flip Clock scales down at narrow widths; Odometer buttons flex and no-op at 0/12h bounds. Liquid Glass Calendar drag-cancel clears anchor and emits, Done looks disabled until the range is complete; Schedule Picker gains `onChanged` emitting the chosen day/slot. Painter repaint checks include palette colours. New tests cover timeline chip emit with invalid durations, SchedulePicker emit, and Page Curl year wrap.
- **Hour Minute Morph hands fixed:** the short thick hour hand and long thin minute hand are now separate cumulative angles — 10:30 sits halfway between 10 and 11, turning minutes moves the hour hand slowly and continuously at 1/12 speed (one full minute turn = one hour notch, crossing 12 flips AM/PM), and switching Hour/Minute only morphs which hand is emphasised instead of one hand jumping to the other's angle (the old shared face angle made the hour hand spin with the minutes). Face numerals render above the hand tips, the Pick hour/minutes title and footer switch sequentially, and rolling-text tokens fade out before the replacement is readable so digits never double-expose.
- **Date & Time Spiral + Orbit + Origami + Water Clock (29 demos, 383 total):** the remaining unique-motion suggestions, custom-coded. Spiral Flip Calendar is a wall calendar — metal rings along the top binding, drag the leaf up (or tap Flip page) and the whole month flips over the rings, front face to edge-on to faint show-through back, next month underneath; a short drag settles back. Orbit Date rides December's days on a dashed elliptical orbit around the month planet — drag to spin the ring, days grow and brighten as they swing to the front, tap a day to fly it in. Origami Month is folded paper — four creased panels unfold one after another with travelling shade until the month lies flat and days are tappable, then fold back into a compact strip; drag the strip to scrub the fold. Water Clock reads time as liquid level in a glass vessel — drag the waving surface up as the day fills it, bubbles rise, a capsule rides the surface, hour ticks light, quick chips glide to 6 AM / 9 AM / 12 PM / 3 PM / 6 PM, settling on five minutes. Palette and dark/light theme throughout, reduced-motion respected. HTML preview `datetime_new_preview.html` auto-plays all four.
- **Tear-Off Calendar + Sundial Time premium redesign:** Tear-Off is now a physical desk pad — warm paper sheet in both themes with paper-fibre texture, circular day cells, a gradient binding stub that stays attached while the rip runs left to right along the perforation with haptic ticks, the sheet bending toward you as you pull, then falling away with gravity, drift and twist while next month rises and brightens from the pad stack; a short pull springs back with a paper settle bounce, and the footer names the full selected date. Sundial is a living scene — dawn-to-dusk sky, twinkling stars, drifting clouds, turning sun rays, horizon hills and a stone dial with brass rim and engraved hours — and the gnomon shadow now points AT the hour it reads (west at dawn, north at noon, east at dusk, nearest hour lit, tip ringed), fixing the old opposite-direction shadow; drag the sun, tap the dial, or use the 6 AM / 9 AM / 12 PM / 3 PM / 6 PM quick chips, with a Sunrise-to-Sunset phase readout. Ambient motion respects reduced-motion. HTML preview `datetime_new_preview.html` rebuilt to match, auto-playing both.
- **Date & Time Tear-Off Calendar + Sundial Time (25 demos, 379 total):** two unique custom-motion styles. Tear-Off Calendar is a desk-calendar sheet with punched perforation holes — tap a day to pick it, pull the page down (or tap Tear off page) and it rips along the perforation with a jagged edge, drifts and twists away while next month settles in underneath; a short pull springs back. Sundial Time drags the sun along its arc over a stone dial and the triangular gnomon's shadow sweeps the hour ticks — long and soft at dawn/dusk, short at noon — reading 6 AM to 6 PM in 5-minute steps. Palette and dark/light theme throughout, reduced-motion respected. HTML preview `datetime_new_preview.html` auto-plays both.
- **Date & Time timeline overlap + whole-page calendar flip:** Drag Timeline plot geometry now reserves room below the 7 PM axis end, so the fixed-size booked block at its latest start (6:30 PM with 0.5h) ends inside the plot and never overlaps the duration chips, which now sit in one row. Page Curl turns ONE whole calendar page around the left spine like a real calendar leaf — a single rigid sheet with travelling light/shade and the faint mirrored show-through back past edge-on — instead of 16 sliced copies of the page rebuilt every frame (the seams and jank); drag mapping is finger-true across the page width and the turn eases with a slow-in, slow-out curve. Flip Clock flap falls with gravity easing (accelerates down, decelerates into the landing, velocity matched edge-on).
- **Date & Time per-digit roll + Moon removed (23 demos, 377 total):** rolling labels now roll per digit — 2024 to 2025 rolls only the 4 into the 5, 10:30 to 10:45 only the changed digits, direction taken from the whole number so 2029 to 2030 still rolls up; year rolls vertically. Quick Date Chips are text-only same-size chips (no date, icon or check). Page Curl rebuilt as a cylindrical curl from page-curl research: 16 slices chained edge-to-edge by integrating cos(angle), size-aware perspective (camera at twice the page width), per-slice shading, slower ease — the sheet bends like paper instead of turning like a board. Moon Phase Date removed completely (style, demo, snippet, painter, tests). Schedule Picker time slots are small label-sized chips, never full width. Drag Timeline block is one fixed size whatever the duration, and durations are now a `durations:` parameter (default `[0.5, 1, 1.5, 2]`, pass your own). Clock Dial minute hand moves minute-by-minute with near-zero lag and carries the hour. Sky Arc drag is width-true (sun under the finger), tap glides the short way, cumulative hour never rewinds past midnight. Flip Clock is one continuous smoothstep flap fall staggered left to right, no overshoot bounce.
- **Date & Time deep custom motion round:** labels now roll per token — only the changed word/number slides up or down, unchanged text stays still. Page Curl sheet bends in slices like real paper with smoother drag/easing; Quick Date Chips fit two exact columns without clipping; Lens Glide lens clamps inside the card at edge dates; Arch Week follows the finger continuously and snaps; Moon Phase explains itself with phase name, percent lit and a New-Full-New progress bar; Schedule Picker day cards and slots are all exactly the same size; Time Slot Grid tick removed; Drag Timeline block drags freely through the busy hour into the afternoon (only settling 12-1 PM is rejected), with 1h/1.5h/2h duration chips; Clock Dial and Hour Minute Morph minute hands carry the hour hand and flip AM/PM crossing 12 like a real clock, both hands always visible with Hour/Minute selectors; Sky Arc is a realistic painted sky (dawn/day/dusk/night gradient, glowing sun with rays, crescent moon, twinkling stars, drifting clouds, dotted arc, layered hills, tap-to-set); Flip Clock cards flip with gravity easing, edge-on shading and a soft landing.
- **Date & Time screenshot fixes + real Clock Dial selector:** Clock Dial now selects like a real clock — drag the hour hand on the dial, release and selection moves to the minute hand (5-minute steps on the rim), with an Hour/Minute selector to switch hands and the hour hand sitting between numerals by the minutes; quarter chips removed. Week Strip selected tile no longer clips at the top; Arch Week far days stay readable and inside the card when an edge day is selected; Moon Phase starts near-full for Dec 16 with a bright readable moon instead of a dark blob; Cylinder Drum values are clipped inside the card, the centre value is sharp (no blur lens) and the footer no longer overlaps the drum; Drag Timeline hour labels no longer clip or wrap and the booked block text fits on one line inside the block; Time Slot Grid check sits beside the time instead of overlapping it. Includes the sequential label-transition fix above. New widget test covers hour-then-minute dial selection.
- **Date & Time label transitions no longer overlap:** changing header pills, footer lines, year/month titles, Schedule Picker summary, Liquid Glass Calendar count/collapsed pill and Hour Minute Morph face numbers now use a sequential switcher — the old label fades fully out before the new one fades/slides in, clipped to its slot, so old and new text are never readable on top of each other mid-transition (demo 02's top-right pill and bottom line in Parth's recording). Header/count pills are a single pill whose width morphs with `AnimatedSize` instead of two stacked pills; layout follows only the current label. Shared `RollingNumber` uses the same sequential roll. Covered by a new widget test asserting no label is readable mid-transition.
- Example home **Glass Showcase A/B removed**: option B (the package `GlassBox` real glass — primary-only tint, blur 24, shine border, inner glow, top highlight, soft shadow) stays as the package glass everywhere; the home now goes straight from the palette picker to the category grid. Library glass unchanged.
- **Example app icon is "Liquid S Ribbon":** the chosen unique design replaces "Midnight Frost S" — one thick flowing S ribbon in a cyan-to-blue-to-violet liquid gradient with a soft white glass highlight running inside it, over a deep indigo radial glow, no tile and no dot — in the generator (`example/tool/generate_app_icon.dart`) and vector source (`example/assets/icon/spring_ui_icon.svg`); the Android adaptive foreground is the ribbon, background `#120A33`. Re-run `dart tool/generate_app_icon.dart` in `example/` after pulling to update the home-screen icon; the name stays "Spring UI".
- Fix compile error: the Flip Clock builder is renamed `_flipClock` so it no longer clashes with the Page Curl `_flip` animation controller in the same state class.
- **Example app icon is "Midnight Frost S":** the chosen design from the glass-S options — a bold icy-blue S with a bright blue dot on a frosted-glass tile (shine rim, diagonal sheen, top glow) over a deep midnight-navy gradient — replaces the minimal coil icon in the generator (`example/tool/generate_app_icon.dart`) and vector source (`example/assets/icon/spring_ui_icon.svg`); the Android adaptive foreground is the S and dot, background `#06203D`. Re-run `dart tool/generate_app_icon.dart` in `example/` after pulling to update the home-screen icon; the name stays "Spring UI".
- **Example app icon redesigned, clean and simple:** the first icon (thick zigzag coil between plates, yellow ball, glass square inside the icon) is replaced by one minimal spring coil — a true helix seen from the side, three turns, white fading to light blue — centred on the Spring Blue navy gradient with a soft glow, nothing else, readable at home-screen size (vector source `example/assets/icon/spring_ui_icon.svg`, generator `example/tool/generate_app_icon.dart`).
- **Example app icon and name:** the example app is now **Spring UI** on the home screen (vector source `example/assets/icon/spring_ui_icon.svg`). Because the `ios/`/`android/` folders are local and icon PNGs are binary, `example/tool/generate_app_icon.dart` renders every iOS AppIcon size and Android launcher/adaptive icon from code into the local platform folders and sets `CFBundleDisplayName` / `android:label` to "Spring UI"; run `dart tool/generate_app_icon.dart` in `example/` once after pulling.
- **Date & Time demos 11-24 smooth-motion audit:** fixed a compile-breaking misplaced Page Curl flip block (duplicate `initState`/`dispose` in the main picker state, flip controller never initialised in the best-of state). Moon Phase now follows the finger while dragging and rotates cumulatively through Dec 31 to Jan 1 instead of rewinding; Cylinder Drum values scale/colour continuously (no centre size pop), carry fling momentum and spring-snap; Drag Timeline block follows the finger directly, snaps to the quarter hour on release and never settles over the busy hour; Liquid Ruler slosh animates to its target and decays elastically on release instead of restarting every drag tick, ruler settles smoothly to 5 minutes; Sky Arc sun/moon tracks the finger with no container lag and settles on 5 minutes; Hour Minute Morph tap now morphs to minutes with the hand gliding to the current minute and its length/thickness animating, haptics only on change; Flip Clock digits flip in two real phases (old top folds to edge-on, new bottom lands); Odometer columns roll cumulatively in the step direction (9 to 0 is one notch forward); Clock Dial hands sweep without overshoot lag, second hand ticks softly, wheel drums no longer jump font size, alarm bell swings gentler, Schedule Picker lift/slot motion is calmer. New drag/morph/step widget tests cover demos 11-24.
- **Date & Time demos 7/8 removed, Page Curl is a real page flip (24 demos, 378 total):** Liquid Pour Range and Brushstroke Range are removed completely (styles, demos, snippets). Page Curl Calendar no longer paints a corner-curl overlay on a static grid — the whole month page now turns in 3D around its left spine like real paper: drag the page and it follows your finger (front face, edge-on halfway, then the faint show-through back of the sheet), the next month is revealed underneath with a moving cast shadow and light falling across the turning sheet, and releasing a short drag lets the page fall back. Arrows turn the page the same way (previous month flips in back-first), every month page is a fixed six-row sheet so nothing jumps mid-turn, day taps work on the settled page, and reduced-motion switches instantly. Covered by new widget tests (arrow flip Dec to Jan emits January, drag flip, short drag falls back).
- **Liquid Glass Calendar slide anchor fix:** slide selection now anchors on the exact date cell under the finger at pointer-down instead of where the drag recogniser fires after touch slop, so starting a slide near a cell edge no longer shifts the range start into the neighbouring date. Tap selection uses the finger-down cell too. Covered by a new widget test (press near the edge of Dec 10, slide to Dec 12, range starts on the 10).
- **Liquid Glass Calendar restored:** reverted to the original December 2026 calendar (tap-tap or slide range, Done collapses to the pill) — the page-flip month navigation, staggered day rise and pulse-ring version is removed.
- **Date & Time Pickers audit + widget tests:** added `test/date_time_pickers_test.dart` covering all 26 demos (every `SpringDateTimeStyle` plus Liquid Glass Calendar and Schedule Picker) at phone and narrow widths in light and dark theme, plus interaction tests (range tap-tap, slot/full-slot, capsule Dec 31, flip/odometer steps, alarm toggle, calendar Done). Fixes from the audit: Week Strip, Arch Week and Schedule Picker weekday labels were one day off for December 2026; wheel/month-year pickers could land on invalid dates (Feb 31) — day now clamps to the real month length and year stays in 2024–2030; best-of styles emitted the 28th for the 29th–31st; Time Slot Grid, Alarm Repeat, Duration, Drag Timeline and Odometer now emit the value they show through `onChanged`; Liquid Pour / Brushstroke ribbons paint behind the day cells so numbers stay sharp; capsule morph no longer overshoots its height; Page Curl wraps Dec→Jan and Moon Phase wraps 31→1 instead of dead-ending; timeline busy-hour shake/haptic fires once per entry, not every drag update; ruler slosh no longer restarts mid-drag; sky sun/moon tracks the finger without lag; hour/minute morph hand sweeps the shortest path; flip-clock digits flip the old top half down instead of an upside-down new digit.
- **Glass tint is primary-only, no yellow accent:** `GlassBox` no longer tints its bottom-right corner with the palette accent (which read as a yellow wash on every glass card); the diagonal tint is now primary stronger at the top-left fading to a softer primary at the bottom-right, keeping the blur 24, shine border, inner glow, top highlight and soft shadow. The example mesh background's bottom glow is primary too, so no yellow shows through the glass. Palette and dark/light theme throughout.
- **Real glass everywhere (B style):** `GlassBox` now reads as real glass on a clean background with only minor transparency — diagonal palette tint (primary top-left, accent bottom-right) behind the blur 24, brighter top shine border fading soft at the bottom, radial inner glow, bright top highlight line and a soft outer shadow for depth. No coloured blobs needed behind it, no moving shine band, content stays sharp, palette and dark/light theme throughout; every glass surface in the package and example picks it up automatically.
- Fix example compile error: the manual Glass Showcase nav now passes its theme brightness to `_ShowcaseShinePainter` (required `dark` parameter) and uses the same light/dark fill as the showcase card.
- **Clean transparent glass, no coloured background:** the blue/yellow palette blobs behind the home category cards and the Glass Showcase A/B stages are removed — category cards and both showcase panels now sit directly on the clean app background as transparent shine glass (blur 24, white gradient shine border, radial inner glow), with the manual A recipe following light/dark theme like `GlassBox` so it reads in both. No library widget changed.
- **Example category cards are shine glass:** the home category grid cards no longer use the opaque `springCard` surface (which hid the glass entirely in light theme); each card now renders through the common `GlassBox` shine recipe — blur 24, white gradient shine border, radial inner glow, palette tint — over palette primary/accent blobs like the B showcase stage, so the glass reads clearly in both light and dark theme.
- **Glass Showcase restored + glass audit:** the A Shine Recipe / B Package Glass comparison is back on the example home (search hides it, palette and bulb recolour both, no sweep band). Audited every glass surface: custom backdrop-blur glass that was not exact (LiquidGlassNavBar bar, Glass Capsule bar, Hop bar, Hop/Notch orb, GlassyTabs V5/V7, modern input glass shell, Glass/Liquid Glass buttons, morph-icon discs, glass snackbars, Glass Prism Card, Date Range Glass) now renders through the common `GlassBox` shine recipe — blur 24, white gradient shine border, radial inner glow, palette tint, both themes. The Liquid Notch bar mirrors the same values in its notch painter (blur 24, exact fill/rim, radial glow). Clear magnifying lenses (slider thumb, picker/date lenses, capsule lens) keep their low blur so the value/date underneath stays readable.
- **Glass shine sweep removed:** `GlassBox` no longer runs a light band across the glass every four seconds, and its `sweep` parameter is gone; it is now a stateless still glass keeping the blur 24, white gradient shine border, radial inner glow and palette tint in both themes.
- Example home **Glass Showcase removed** now that option A is the package glass everywhere; the home goes straight from the palette picker to the category grid. Library glass unchanged.
- **Package glass is now the shine recipe (option A) everywhere:** `GlassBox` — used by navigation, tabs, inputs, buttons, feedback, charts, effects and the example — now renders ClipRRect with BackdropFilter blur 24, a white gradient shine border (0.45 to 0.10 in dark theme, brighter in light), a soft radial inner glow from the top-left, a faint tint from the selected palette so `color:` overrides recolour it, and a light band sweeping across every four seconds behind the content (reduced-motion respected, `sweep: false` opts out). `Glass.surface` follows the same tint. The home Glass Showcase now shows A beside the package `GlassBox` running the same recipe, and its B card spans the full width.
- Dock & Toolbar demo 13 **Morphing Edit Toolbar** (`MorphingEditToolbar`, 380 total): a compact glass pill with quick actions and a gradient plus button in the centre; tapping the plus rotates it into a close cross while the pill morphs open into a full editing grid — Trim, Crop, Enhance, Text, Audio, Speed, Duplicate, Undo, Share, Save, Delete (danger-tinted) and Close — whose cells rise in staggered, select with a palette gradient and name themselves in the caption. Close or the cross morphs it back into the pill; the closed pill reserves no empty space. Follows the selected palette with `color:` override in both themes.
- Example home **Glass Showcase** for comparing glass recipes side by side: A Shine Recipe (blur 24, white gradient shine border 0.45 to 0.10, sweeping light band, radial inner glow, drifting palette blobs, floating card, sliding-pill glass nav with icon pop) adapted to the selected palette instead of fixed navy/cyan/violet, versus B Spring Glass, the package's current `GlassBox` (blur 18 frosted gradient, bright rim). Same stage, card and nav in both; both nav bars are tappable, palette picker and day/night bulb recolour both, search hides the showcase. Library glass unchanged until the winner is picked.
- Feed Motion deep pub.dev review: every option in each set now present — Tilt Shine 9 finishes (glare, metallic, silver, gold, holographic, cosmos, galaxy, etched, none) with parallax, moving shadow, hover scale and spin; Clip Chart 17 types (line, area, bars, grouped bars, stacked area, step line, dashed target with legend, donut, semicircle, sparkline, radar, gauge, rings, heatmap, funnel, candlestick, scatter) with clip-rect reveal and scrub; Expandable Morph fullscreen/dialog/sheet/custom bounds with snappy/bouncy/gentle physics; Pull Refresh 3 motions (fixed/follow/unFollow) × 10 indicators (classic, material, cupertino, bezier, bezier circle, water drop, water drop material, phoenix, taurus, delivery) with above/behind/custom positions; Feed OTP 10 styles (slingshot key, slingshot avatar portal, blob, sigil, nexus, lightning, liquid, motion, standard, custom obscured); Snackbar 36 styles × 10 types (success, error, warning, info, primary, secondary, dark, light, gradient, custom). Behaviour referenced from pub.dev, code written from scratch.
- New **Feed Motion** category (6 demos, 379 total), each demo carrying every option in its set behind a selector, behaviour referenced from the pub.dev packages and coded from scratch: Tilt Shine Card (3D tilt toward the finger, solid edge between faces, spin, glare/metallic/holographic/cosmos/galaxy/etched shine), Clip Reveal Chart (line/area/bars revealed by clip rect with no per-frame path measuring, drag scrub crosshair with edge-clamped tooltip), Expandable Morph Card (fullscreen/dialog/sheet container morph with spring overshoot, shared title/icon, drag-down dismiss handing speed to the collapse), Pull Refresh Motion (fixed/follow/unFollow indicator motion, release threshold, spinner to check), Feed OTP Styles (slingshot elastic band, blob mascot chomping digits, sigil cosmic arcs, nexus lattice, lightning bolts, liquid wave fill, motion orbit scatter, standard; enter 1234 to verify), Snackbar Style Gallery (all 36 styles inline with no Overlay: native single-line, core, modern, effects and layout finishes, countdown progress, close, action, swipe away). Palette and dark/light theme throughout, `color:` override on every widget.
- Date & Time Pickers: added the 14 best research styles (26 demos, 373 total), grouped date first, then schedule, then time. Date: Liquid Pour Range (liquid ribbon pours across rows with a merging droplet), Brushstroke Range (glowing light stroke follows the finger), Glass Capsule Calendar (capsule morphs open into a calendar and drains back on Done), Lens Glide Calendar (one clear glass lens glides and magnifies the date), Page Curl Calendar (month page curls like paper, name rolls), Arch Week Picker (days ride an arch, slide to shift), Moon Phase Date (moon reshapes through its phase), Cylinder Drum Date (3D drum under a magnifying glass band, rubber ends). Schedule: Drag Timeline (glass booking block drags, snaps to 15 minutes, shakes back out of the busy hour). Time: Liquid Ruler Dial (ruler rolls under a fixed needle, liquid sloshes), Sun Moon Sky Arc (sun/moon ride an arc, sky gradient and stars follow the hour), Hour Minute Morph Clock (face morphs hour to minutes), Flip Clock Time (mechanical flip digits), Odometer Duration (digit columns roll like a counter). Palette and dark/light theme throughout, `color:` override, tap plus slide/drag; original 12 demos untouched.
- Date & Time Pickers premium realistic motion, reordered date first, then schedule, then time (01 Liquid Glass Calendar, 02 Date Range Glass, 03 Wheel Date, 04 Week Strip, 05 Month Year, 06 Quick Date Chips, 07 Schedule Picker, 08 Time Slot Grid, 09 Alarm Repeat, 10 Clock Dial, 11 Time Wheel, 12 Duration; still 12 demos, 359 total). Calendar: prev/next month page-flip in 3D with staggered day rise, endpoint pulse rings, today dot, rolling day count, Done collapses into the pill with a spring morph. Range/week/month/chips/slots/alarm cells rise in staggered, selected month flips like a page, year rolls in the tapped direction, quick chips and slots pop a check in, full slots are struck through and disabled, alarm bell swings with a decaying pendulum. Schedule day cards lift and tilt, dot stretches to a bar, live summary rolls. Wheel drums are real 3D wheels with depth fade at both ends and a blurred glass lens. Clock Dial is a realistic analog clock: metallic bezel, minute ticks, tapered hour and minute hands with counterweight tails sweeping the shortest path, quartz second hand ticking with overshoot, glass reflection, sun/moon AM-PM pill. Duration knob rides the progress bar and the end time updates live. Palette and dark/light theme respected throughout; nothing fades out or reserves empty space.
- Date & Time Pickers theme/range/wheel fixes: Schedule Picker weekday cards and time slots now use theme surfaces (gradient-to-gradient) instead of hardcoded white, so unselected days are dark with visible text in dark theme and light in light theme, with palette accent dot; Date Range Glass tap-tap is a proper two-tap state machine (first tap opens the range and shows "Pick end date", second tap closes it, a tap on a closed range starts a new one, earlier end dates swap), slide selection anchors on the finger-down date and extends in either direction across rows, December 2026 now starts on Tuesday under the Monday-first header, and the header counts real nights (5 nights for Dec 12-17, "1 day" for a single date); Liquid Glass Calendar range band/count/in-range text follow the selected palette and theme with a "Now tap the end date" hint while picking; wheel drums (date/time/duration) have gaps between drums and inset selection lenses so neighbouring lenses never touch or overlap.
- Navigation 29 Hop ball and 30 Liquid Notch disc are now premium clear glass instead of a solid palette fill: real backdrop blur so the bar shows through, only a faint palette tint in the centre, a thin palette rim with a bright inner hairline, soft pooled highlight and palette light refracted along the lower inside edge. The selected icon sits sharp and fully visible on the glass in a palette colour (lightened primary in dark theme, deep in light), and its badge still overflows the rim unclipped. Follows the selected palette and `color:` override in both themes; neighbours 19-28 untouched.
- Navigation 29 Hop and 30 Liquid Notch start/end corners fixed: the notch outline is now one continuous liquid profile (the deeper of the corner rounding and the cosine scoop at every point), so at the first/last tab it melts into the corner radius instead of crossing it and poking a sharp spike out of the corner, and the disc stays centred on its slot inside the bar. The Hop ball, its shadow and trailing droplets are clamped inside the bar while squashing at the end tabs. Both bars are proper liquid glass now: stronger backdrop blur, bright top edge fading clearer below, thin bright rim with inner specular, and the ball/disc are radial liquid-glass orbs with a soft pooled highlight instead of a hard shine chip.
- Added two liquid-glass navigation styles from the reel: `NextGenNavStyle.hop` (palette ball crouches, hops in an arc with trailing droplets, squash-lands; Navigation demo 29) and `NextGenNavStyle.liquidNotch` (notch melts flat and the raised disc sinks while travelling, then both rise at the destination; demo 30). Both follow the selected palette with `color:` override and respect dark/light theme (smoked glass in dark, bright glass in light). Navigation Bars 30 demos, total 359.
- Navigation 19 Liquid Floating, 20 Magnetic Dock, 21 Glass Capsule and 27 Layered Card now follow the theme brightness: in dark mode their bars, dock tray/tiles, glass capsule and unselected cards use dark palette-tinted / smoked-glass surfaces with light unselected icons instead of staying white (19–21 had brightness hardcoded to light); light mode is unchanged.
- Fix compile errors: snow-cap melt uses `TweenAnimationBuilder` + `Transform.scale` (`AnimatedScale` has no `scaleX`/`scaleY`), Sun/Moon star path renamed so it no longer shadows the star colour, and accent gradients in Micro Animations are no longer `const`.
- Remaining categories premium motion polish (Date & Time Pickers, Buttons, Icons, Dock & Toolbar, Lists & Rows, Feedback, Charts & Numbers, Cards, Loaders, Effects, Micro Animations): palette-aware everywhere (no fixed yellow/brand colours), gradient-to-gradient state changes (nothing fades/disappears mid-animation), clean glass rims, no reserved empty space, distinct mechanics per widget, dark-theme contrast fixes. Total 357 demos unchanged.
- Input 11 Email Verify premium envelope: smaller detailed envelope with fold lines, 3D flap opening (front/back layers), letter with lines and check seal rising out, wax seal fading, sparkle burst when valid, flap peeks when typing @; duplicate mail icon replaced by gradient check badge.
- Inputs fixes: iOS numeric/phone keyboards get a floating **Done** bar above the keyboard (OTP, phone, card, date mask); Amount Roll demo removed; Phone Country redesigned — code chip morphs inside the field and a glass country selector unfolds with staggered rows; Chat composer is a clean premium pill (stray tail removed, send tap clears); Email Verify uses a small envelope whose flap flips open and letter rises (no full-width flap); Address Suggest map removed, suggestion rows stagger in with distance; Stepper Glass moved from Inputs to Quantity Selectors; demo titles no longer wrap letter-by-letter (hint sits under the title); Floating Glass label no longer overlaps the hint. Inputs 24 demos, Quantity Selectors 21, total 357.
- Added four Quantity Selector styles from the quantity reel: `scrollPicker` (swipe a number drum), `quickPresets` (1/3/6/12 pack chips plus fine stepping), `stockSelector` (tap stock dots, remainder shown), `caseUnit` (pieces/cases switch, steps of 1 or 12). Quantity Selectors 20 demos, total 358.
- Inputs glass smooth-motion reel styles added: floating label (hint stays visible), underline grow from tap point, glow border, live validation (red hint to green check), password reveal, char counter ring turning pink past 30, date mask with automatic slashes, glass stepper with rolling number. Inputs 26 demos, total 354.
- Inputs 18 rebuilt with truly distinct layouts/mechanics (floating chip pill, neon terminal, editorial underline, expanding search orb, vault dial, OTP circles merging to verified pill, PIN glass keys, giant amount with step pills, country chips, tag bubbles, chat bubble tail, envelope flap email, arc counter, fanned dropdown cards, tilting live card, mini-map address, voice orb rings, spectrum colour bar). Old Liquid Glass Calendar kept as Date & Time Pickers demo 01 (original, tap or slide a range).
- Inputs category rebuilt all-new: 18 modern premium distinct inputs (`SpringModernInput`/`SpringInputStyle`: floating glass, neon border, underline morph, search expand, password vault, OTP morph, PIN pad, amount roll, phone country, tag cloud, chat glass, email verify, counter ring, dropdown glass, card field, address suggest, voice wave, colour swatch). Date/schedule moved to new **Date & Time Pickers** category (12 demos: liquid glass calendar, schedule, range glass, wheel date, clock dial, time wheel, week strip, month/year, duration, quick chips, slot grid, alarm repeat). Inputs 18, Date & Time Pickers 12, total 346 demos.
- Navigation 19-28 now follow the selected colour palette (primary/deep/accent and the flood gradient) instead of the fixed recording-board colours; passing `color:` to `NextGenNavBar` overrides the palette for that bar only, so developers can use any colour.
- Fix Rating compile errors: exact reel styles 14-19 moved into `_ReelRatingState` where `v`/`pick`/`darkCard`/`goldStar`/`_tags`/`_gold` are in scope (they were pasted into the per-step switch of `SpringRating`).
- Navigation 19-28 exact recording board light designs: liquid blue blob, magnetic dock, teal glass capsule, segmented dynamic, orange orbit ring, teal cyber neon, purple morphing blob, new Wave Indicator (dark teal glowing wave), layered card, orange minimal luxury. Navigation Bars 28 demos, 330 total.
- Rating 14-19 exact reel recording: dark card, gold stars with Amazing!, 0-10 score pill with mood bubble, mood gauge needle + face, Ceramic Mug score fly 4.2 to 4.3, rating tags, score wheel 3 Poor / 9 Great.
- Fix Star Bounce `GestureDetector` closing paren (delimiter balance verified across the package).
- Rating 14-19 premium polish: glass discs, glowing score pill/badge, tag checks, glass score wheel.
- Toggle 26 Pass It On: all three knobs now stay fully inside the track (22px knobs, capped pop, light rail, check on the lit knob) — no clipped blue knob at the right edge. Toggle 27 Unfold: clean paper folds — four hinged panels with alternating shade and crease lines, tiled and clipped inside the pill, knob fully inside.
- Fix Mood Slider `AnimatedPositioned` closing paren (whole-file delimiter balance verified).
- Fix compile errors in emoji rating: `_EmojiGlyph` accepts `super.key`, and the Mood Gauge / Mood Slider `AnimatedSwitcher` transition builders no longer close early (duplicated `child` removed).
- Rating Half Stars now fill from the left half exactly (fixed-size star clipped to its left fraction, no right-half fill); every emoji rating (Mood, Emoji Morph, Mood Gauge, Mood Slider) now uses real emoji glyphs (😖 😕 😐 🙂 😍) with a unique flip/bounce/wiggle morph, greyed when inactive and a mini-emoji burst on the picked step.
- Navigation 19 Liquid Floating and 21 Glass Capsule: narrower pill/lens that no longer touches the neighbouring icon, with the selected icon and label shifted to the pill centre (like demo 1) at the first/last slots.
- Rating: spacing between discs (no overlap), Glass Lens sharp magnified star (no blur), demos 14-23 distinct reel mechanics (bounce, score pill, mood gauge, score fly, tags, wheel, half stars, mood slider, review bars, thanks morph).

- Navigation demos 19-27 rebuilt as nine mechanically distinct next-gen designs (Liquid Floating droplet, Magnetic Dock magnification, Glass Capsule oval lens, Segmented Dynamic widening segment, Orbit Navigation arc + satellite, Cyber Neon cut-corner console, Morphing Blob metaball, Layered Card deck, Minimal Luxury hairline/gold rule) with tap + slide selection and spring travel; old style names kept as deprecated aliases.
- Compile fixes: spaced the ternary in the next-gen nav bar (`springIsDark ? .16 : .75`, was parsed as null-aware `?.16`), removed `const` from a variable `Offset` in the coupon scissors, and prefixed `ui.PathMetric`/`ui.Tangent` with a `dart:ui` import in the healthcare ECG painter.
- Added ten Rating reel styles (`starBounce`, `scorePill`, `moodGauge`, `scoreFly`, `ratingTags`, `scoreWheel`, `halfStars`, `moodSlider`, `reviewBars`, `thanksMorph`) — Rating 23 demos; nine next-gen navigation bars (`NextGenNavBar`/`NextGenNavStyle`) — Navigation Bars 27; `GlassyTabsV5`/`GlassyTabsV7` — Tabs 19; `OtpVerification` — Inputs 14. Total 329 demos.
- Added six Rating styles: `glassLens` (clear glass lens slides over the stars), `liquidFillStars` (liquid rises inside each star), `orbitStars` (arc of stars with orbiting satellites), `gooeyStars` (stars stretch and bridge like goo), `confettiRating` (confetti bursts as the rating lands), `emojiMorph` (picked face grows, others shrink) — Rating 13 demos, 307 total.

- Rating premium polish (all 7 demos): filled stars/hearts/faces/bars/gems now use the selected palette gradient (no fixed yellow), on glass discs inside a glass pill, with staggered pop/tilt/lift, sparkle bursts, animated progress fill and caption pills; `LiquidRating` and `StarCascade` are now controllable (`value`/`onChanged`/`color`, still work uncontrolled).

- Micro Animations premium redo (all 22 scenes): layered mesh-gradient stage with ambient glow, dot grid, floating particles, moving glass sheen and vignette; illustrations upgraded with gradients, gloss highlights, depth shadows, richer materials and spring/squash physics (e-commerce, healthcare, receipt print/tear).
- New **Micro Animations** category (22 demos, 301 total): `SpringMicroAnimation` scene stories — 11 e-commerce (add to cart, save wishlist, secure checkout, track order, out for delivery, package delivered, discount tag, price drop, clip coupon, payment success, easy returns), 10 healthcare (heart beat, pill pop, DNA spin, syringe fill, temp rise, doctor call, lab spin, cross build, breath bloom, step ring) and receipt print/tear. Tap a scene to replay; palette-aware, both themes, optional `color:`.
- Added five Toggle styles from the reference reel: `halfTurn` (NO spins to ON), `squeeze` (track hugs the knob), `rollOut` (knob unrolls its track), `passItOn` (knobs pass the light), `unfold` (paper folds open) — `SpringToggle` now has 28 styles, Toggles 27 demos.

- Added three Slider styles: `elasticRope` (thumb hangs on a sagging elastic rope), `particleTrail` (palette particles trail behind the thumb), `arcSlider` (thumb sweeps a semicircular ticked arc) — Sliders 18 demos, 274 total.
- Liquid Glass and Vertical Glass slider thumbs are now simple real glass: clear backdrop blur with a slight saturation lift, one thin bright rim, transparent centre with the track and fill showing through, value directly on the glass — gradient chip, grip dots, inner ring, shadow and streak removed; the lens grows from its centre while dragging.
- Slider polish: Detent Scrubber is smooth and premium (magnetic pull toward chapters, glide-to-chapter on release, animated chapter pill and ticks, growing thumb); Orb Slider shadow removed and thumb clamped so it is never cut at the start or end; Liquid Glass and Vertical Glass sliders get a unique premium lens thumb (palette gradient rim, frosted centre with inner hairline ring, floating value chip, grip dots, no shadow or streak).
- Added eight Slider styles: `liquidGlass` (clear oval lens thumb on a thick glass track), `gooey` (thumb stretches like goo), `waveTide` (filled tide wave, thumb rides the crest; existing `wave` kept), `magneticSnap` (snaps to ten detent dots), `neonGlow` (glowing neon tube, bolt ring thumb), `bubblePop` (bubble above thumb pops bigger while dragging), `rangeDual` (two thumbs, `endValue`/`onRangeChanged`), `verticalGlass` (vertical glass column filled from the bottom) — Sliders 15 demos, 271 total.
- Glass Lens Stepper: removed the inner specular streak bar from the lens.
- Added four Quantity Selector styles: `holdRepeat` (press and hold to step faster and faster, speed bar fills), `morphAdd` (the Add button morphs open into the stepper pill and back at zero), `waveNumber` (digits hop in a staggered wave over a rippling line), `glassLens` (value magnified inside a glass lens that leans and pops per step) — Quantity Selectors 16 demos, 264 total.

- Split Stepper: one continuous track behind the centre badge — the 12px gap between the two halves is gone, so the circle sits flush and integrated with no separate background showing around it.
- Split Stepper centre badge: removed the background ring/border and shadow — clean solid gradient circle.
- Quantity fixes: Expand Stepper collapses back to the Add button at the minimum, Split badge is smaller, Blur Roll value is no longer clipped top/bottom, Liquid Fill +/- buttons are vertically centred, Orbit Stepper redesigned — fixed buttons at the ring ends, gradient value disc, satellite dot travels the orbit.
- Added six Quantity Selector styles: `elasticMercury` (pill stretches toward the tapped end, +1/-1 droplet pops off), `coinStack` (gold coins stack above the pill), `stretchDrag` (drag the grip to scrub, fill springs behind it), `blurRoll` (value rolls in blurred, then sharpens), `liquidFillStepper` (liquid wave rises inside the pill), `orbitStepper` (minus/plus orbit the value disc) — Quantity Selectors 12 demos, 260 total.
- Quantity Selectors: removed the Swipe Stepper demo (Quantity 6 demos, 254 total; library `QuantityStepperStyle.swipe` remains available).
- Quantity Selectors: removed the Seat Stepper demo (Quantity 7 demos, 255 total; library `SeatStepper` remains available), quantity demos no longer stop at a fixed 10 (max 99), and the Dial Stepper ring is premium — glass disc, tick ring, glowing gradient arc with a bright cap dot, square-root scale so the ring sweeps visibly even with max 99.
- Checkbox & Radio premium polish (all 22 demos): unified 48px checkbox / 50x46 radio stages so labels never shift, contained bursts (confetti, star, stamp, ripple, sonar), t-driven solid fills (no gradient-to-colour fade/disappear), liquid wave fill, border-chase arc, elastic squash, opaque surfaces readable in both themes, palette-aware Radio Bloom with animated check, animated label weight.
- Example home categories reordered for step-by-step testing: Navigation Bars, Tabs, Toggles, Checkbox & Radio, Quantity Selectors, Sliders, Rating, Inputs, Buttons, Icons, Dock & Toolbar, Lists & Rows, Feedback, Charts & Numbers, Cards, Loaders, Effects.
- Magnet Snap and Liquid Blob toggles: switching them off no longer sends the knob/blob back to the on side — the off direction now uses travel progress correctly instead of inverting the animation value a second time.
- Confetti Pop toggle: switching it off no longer sends the knob back to the on side — the knob position now follows the animation value directly (0 = off, 1 = on) instead of being inverted a second time for the off direction.
- Confetti Pop toggle: track is now always a solid gradient (gradient-to-gradient, never gradient-to-colour) so it no longer disappears mid-animation, and confetti pieces are clipped inside the pill track.
- Bouncy Hop toggle: track is now always a solid gradient (gradient-to-gradient, never gradient-to-colour), so it no longer fades through translucent orange mid-animation; the knob stays solid white throughout.
- Bouncy Hop toggle: hop now stays inside the track so the knob never clips or disappears mid-animation.
- Power Dial / Day Night toggles: gradient now fills the full track (no white padding ring in light theme), matching the other toggle styles.
- Removed glow shadow from Power Dial / Day Night toggles.
- Toggles example alignment: every demo now uses the same label-left, toggle-right row (Power Dial and Day / Night included).
- Removed the first three Toggles demos (Elastic Toggles, Toggle Squash, Liquid Morph Toggle) from the example app — Toggles category 22 demos, 256 total. Library widgets remain available.
- Added six Checkbox & Radio styles: `confettiCheck`, `drawPathCheck`, `starBurstCheck`, `liquidDropRadio`, `elasticBandRadio`, `waveRingRadio` — Checkbox & Radio category 22 demos, 259 total.

- Checkbox & Radio dark-mode fixes: Neon Trace keeps a visible border and faint check while unchecked, Magnetic corner dots stay inside the box clear of the label, Radio Bloom unselected rows use the dark opaque surface with readable text.
- Added `eclipse` toggle style (23 styles, Toggles 25 demos, 253 total): glossy glass pill over a flowing metallic field, sun in silver day at the left sliding through a centre eclipse to the moon in bronze night at the right, with reflections and light flare.
- Customisation pass for Navigation Bars, Tabs and Toggles: optional `color` (recolors one widget via a derived palette), `height` and `iconSize` parameters; `DirectionalTabs` and `ToggleSquash` are now controllable (`index`/`value` + `onChanged`, still work uncontrolled).
- Renamed `AppButton` → `SpringActionButton`, `AppButtonState` → `SpringActionButtonState`, `AppTextField` → `SpringTextField`, `showAppSheet` → `showSpringSheet`; old names kept as backwards-compatible aliases.
- Example app: every demo now has an expandable, copyable code snippet.
- README: usage examples per category.

- Added six more toggle styles: `magnetSnap`, `liquidBlobSplit`, `dayArc`, `lockUnlock`, `volumeBars`, `confettiPop` — `SpringToggle` now has 22 styles, Toggles category 24 demos, 175 total.

- Added eight toggle styles: `orbitKnob`, `neonGlow`, `skeuMetal`, `emojiFace`, `stretchPill`, `checkMorph`, `auroraRing`, `heartbeatPulse` — `SpringToggle` now has 16 styles, Toggles category 18 demos, 169 total.

- Added four more tab variants: `Flip3DTabs` (selected label flips in 3D), `ElasticRopeTabs` (dot on a stretchy rope), `ParticleBurstTabs` (palette particle burst on select), `TextScrambleTabs` (label scrambles in) — Tabs category now has 17 demos, 161 total.

- Palettes now 36 presets: Blush Pink added.

- Palettes now 35 presets: eight more added — Coral Blush, Azure Blue, Emerald Green Luxury, Golden Yellow, Royal Violet, Nordic Blue, Amber Sunset and Crimson Rose.

- Palettes now 27 presets: six more added — Plum Orchid, Forest Olive, Golden Amber, Lavender Night, Teal Mint Luxury and Modern Neutral.

- Palettes now 21 presets: exact shades for Midnight Blue, Rosewood, Sage & Sand and Mocha Earth, plus six new dark palettes — Mono Noir, Emerald Night, Slate Steel, Teal Abyss, Violet Void and Crimson Velvet.

- Added three more tab variants: `MagneticSnapTabs` (labels pulled magnetically, elastic snap), `WaveFillTabs` (liquid wave fills the pill), `OrbitDotTabs` (dot arcs under labels) — Tabs category now has 13 demos, 157 total.

- Added six tab variants: `LiquidLensTabs` (clear glass lens), `GooeyTabs` (metaball blob), `UnderlineMorphTabs`, `IconExpandTabs` (selected expands its label), `PillSlideTabs`, `SegmentedGlassTabs` — Tabs category now has 10 demos, 154 total.

- Fully professional English UI text and documentation throughout.
- Added `SpringColors` palette (`AppColor` kept as a compatible alias).
- Dartdoc comments on every public widget.
- Example app rebuilt with strict per-type categories (Navigation Bars, Tabs, Dock & Toolbar, Lists & Rows, Toggles, Checkbox & Radio, Quantity Selectors, Sliders, Rating, Inputs, Buttons, Icons, Feedback, Charts & Numbers, Cards, Loaders, Effects) and search across all widgets.
- Dark/light theme support: widgets adapt to `Theme` brightness (smoked liquid glass at night), example defaults to dark, pull-cord bulb `PullCordThemeSwitch` in the top-right corner flips themes.
- Added type sets: `SpringCheckbox` (5 styles), `QuantityStepper` (3 styles), `SpringToggle` (8 styles: liquid morph, power dial, day/night, liquid fill, page flip, bouncy hop, dot matrix, coin roll), icon morphs `BookmarkMorph`, `ShareMorph`, `PlayPauseMorph`.
- Added 15 colour palette presets (`SpringPalette`, `SpringPalettes.all`: Spring Blue, Midnight Blue, Rosewood, Sage & Sand, Mocha Earth, Midnight Emerald, Sunset Coral, Arctic Ice, Royal Sapphire, Champagne Gold, Dusty Rose, Cyber Lime, Teal Ocean, Amethyst, Burnt Copper) with `SpringPaletteScope`; widget gradients recolor via `context.springFlood`, example app gains a palette swatch picker.
- Added `SpringButton` with eight 2026/27 styles: glass, liquid glass, neumorphic, brutalist, aurora glow, clay, tactile 3D and morphing.
- Added five premium navigation bars: `DynamicIslandNavBar` (island morphs into a full bar), `OrbitNavBar` (destinations orbit around the centre button), `ElasticRopeNavBar` (selected icon on a stretchy painted rope), `LiquidSplitNavBar` (two halves with a metaball bridge), `ParticleTrailNavBar` (sliding pill with a sparkle trail).
- Added seven trending navigation bars: `ScrollShrinkNavBar` (iOS 26 minimise with liquid-bridge search orb), `GooeyCenterNavBar` (metaball action bubbles), `SaggingBallNavBar`, `WavyNavBar`, `PogoNavBar`, `MagneticNavBar`, `InkWipeNavBar`.
- Added six navigation bar variants: `FloatingPillNavBar`, `DotIndicatorNavBar`, `CenterFabNavBar`, `LabelNavBar`, `TopSegmentNav`, `SideRailNav`.
- Generic sample content and pricing for any app.
- Split the single widget file into category folders (theme, core, navigation, inputs, buttons, feedback, charts, effects); public API unchanged.

## 0.1.0

- First release: 100 premium spring-animated widgets.
- Liquid glass navigation bar with sliding lens, tabs, calendar, OTP, PIN pad.
- Buttons, inputs, charts, loaders, particle effects and micro-interactions.
- Zero dependencies — only Flutter itself.
- Fixed Power Dial / Day Night toggle blur: track flood now fades over a solid base, icon no longer fades out.
