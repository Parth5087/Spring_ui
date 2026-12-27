## 0.2.0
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
