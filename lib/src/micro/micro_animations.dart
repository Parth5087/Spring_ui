import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/glass.dart';
import '../core/spring_accessibility.dart';
import '../core/spring_haptics.dart';
import '../core/spring_motion.dart';
import '../theme/spring_palettes.dart';
import 'micro_ecommerce.dart';
import 'micro_healthcare.dart';
import 'micro_receipt.dart';

/// A ready-made micro-animation scene for [SpringMicroAnimation].
///
/// Eleven e-commerce scenes, ten healthcare scenes and a receipt
/// printing scene — each one plays a complete little story (add to
/// cart, track order, heart beat, print receipt…) instead of being a
/// plain control.
enum SpringMicroScene {
  /// Product flies into the cart, badge pops to 1, check confirms.
  addToCart,

  /// Heart fills with a pop and the wishlist count ticks up.
  saveWishlist,

  /// Encrypting progress bar fills to 100% verified.
  secureCheckout,

  /// Route draws from warehouse to door, ETA updates.
  trackOrder,

  /// Delivery van drives across with status dots lighting up.
  outForDelivery,

  /// Package parachutes down and delivery confirms.
  packageDelivered,

  /// Discount tag swings in and lights up % OFF.
  discountTag,

  /// Price drops from \$249 to \$199 with a -20% badge.
  priceDrop,

  /// Scissors clip a coupon and the discount applies.
  clipCoupon,

  /// Card payment completes with a success check.
  paymentSuccess,

  /// Package returns and the refund is issued.
  easyReturns,

  /// ECG line draws across at 72 BPM with a pulsing heart.
  heartBeat,

  /// Capsules pop from the blister pack into the bottle.
  pillPop,

  /// DNA double helix spins while results analyse.
  dnaSpin,

  /// Syringe barrel fills with liquid, dose ready.
  syringeFill,

  /// Thermometer rises to 98.6 degrees.
  tempRise,

  /// Video call connects to the doctor avatar.
  doctorCall,

  /// Centrifuge spins the sample tubes.
  labSpin,

  /// Medical cross assembles piece by piece.
  crossBuild,

  /// Flower blooms open and closed for breathing.
  breathBloom,

  /// Step ring fills to the daily goal.
  stepRing,

  /// Receipt prints out of the slot, then tears off.
  receiptPrint,
}


/// A looping premium micro-animation scene card.
///
/// Layered mesh-gradient stage, ambient accent glow, floating
/// particles, a moving glass sheen and a detailed illustrated story
/// with depth shadows and spring physics. Tap to replay.
///
/// The stage, frame, status pill and progress hairline follow the
/// active palette in both themes: in dark mode the illustrated stage
/// becomes a dimmed pearl panel inside a deep palette frame (the
/// artwork's ink stays readable instead of glaring pure white, and
/// nothing washes out). Scene identity colours (commerce orange,
/// healthcare teal) are kept; passing [color] recolours the scene
/// accent itself. The loop seam dips and settles — the card never
/// fades fully out — and reduced-motion settings hold the finished
/// scene instead of looping.
class SpringMicroAnimation extends StatefulWidget {
  const SpringMicroAnimation({
    super.key,
    required this.scene,
    this.color,
    this.height = 216,
  });

  /// Which scene to play.
  final SpringMicroScene scene;

  /// Optional accent override: recolours the scene accent, ambient
  /// glow, frame and status pill.
  final Color? color;

  /// Card height.
  final double height;

  @override
  State<SpringMicroAnimation> createState() => _SpringMicroAnimationState();
}

class _SpringMicroAnimationState extends State<SpringMicroAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3600),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _replay() {
    SpringHaptics.selection();
    if (context.springMotion.shouldReduceMotion(context)) {
      _c.value = 0.82;
    } else {
      // Restart the loop itself: a plain forward(from: 0) would
      // play once and freeze on the seam frame instead of
      // resuming the loop.
      _c.value = 0;
      _c.repeat();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Reduced motion (system setting or an always-reduce motion
    // theme): hold the completed scene (status pill in its done
    // state) rather than looping forever.
    if (context.springMotion.shouldReduceMotion(context)) {
      _c.stop();
      _c.value = 0.82;
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  Widget build(BuildContext context) {
    final i = widget.scene.index;
    final group = i < 11 ? 'E-COMMERCE' : (i < 21 ? 'HEALTHCARE' : 'RECEIPT');
    final counter = i < 11
        ? '${(i + 1).toString().padLeft(2, '0')} / 11'
        : (i < 21
            ? '${(i - 10).toString().padLeft(2, '0')} / 10'
            : '01 / 01');
    return springCustomize(
      color: widget.color,
      // Builder so the palette read below includes the color: override
      // scope, not only the ambient palette.
      child: Builder(
        builder: (context) {
          final palette = context.springPalette;
          final dark = context.springIsDark;
          final lite =
              context.springQuality == SpringMotionQuality.lite;
          final accent = _microAccent(i, widget.color);
          // Illustrated stage: bright pearl in light mode, dimmed
          // palette-tinted pearl in dark mode. The artwork is drawn in
          // dark ink, so the stage stays light in both themes — but in
          // dark mode it is framed deep and no longer glares white.
          final stage = dark
              ? <Color>[
                  Color.lerp(Colors.white, palette.shades.last, 0.45)!,
                  Color.lerp(palette.shades.last,
                      palette.shades.length > 4
                          ? palette.shades[4]
                          : palette.shades.last,
                      0.30)!,
                  Color.lerp(palette.accent, Colors.white, 0.68)!,
                ]
              : <Color>[
                  Colors.white,
                  palette.shades.last,
                  Color.lerp(palette.accent, Colors.white, 0.82)!,
                ];
          return Semantics(
            value: _status(i, 0.82),
            hint: 'Double tap to replay',
            child: SpringFocusable(
              label: '${_titles[i]} animation',
              onActivate: _replay,
              child: GestureDetector(
                onTap: _replay,
                excludeFromSemantics: true,
              child: Container(
                height: widget.height,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: stage,
                    stops: const [0, 0.55, 1],
                  ),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: dark
                        ? palette.primary.withValues(alpha: 0.55)
                        : Colors.white,
                    width: 1.4,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: palette.deep.withValues(alpha: dark ? 0.55 : 0.20),
                      blurRadius: 34,
                      offset: const Offset(0, 18),
                    ),
                    BoxShadow(
                      color: accent.withValues(alpha: dark ? 0.30 : 0.14),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  // Own layer: the looping scene must not repaint
                  // neighbouring cards every frame.
                  child: RepaintBoundary(
                    child: AnimatedBuilder(
                    animation: _c,
                    builder: (context, _) {
                      final t = _c.value;
                      // Loop seam: a smooth dip-and-settle across the
                      // wrap (continuous on both sides) masks the scene
                      // reset. Opacity floors at 0.45 — the card never
                      // disappears.
                      final seamDist = math.min(t, 1 - t);
                      final seamRaw = (seamDist / 0.055).clamp(0.0, 1.0);
                      final seam = 1 - seamRaw * seamRaw * (3 - 2 * seamRaw);
                      final done = t > 0.72;
                      return Opacity(
                        opacity: 1 - 0.55 * seam,
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: CustomPaint(
                                painter: _PremiumBackdropPainter(
                                    i, t, accent, palette.primary, dark,
                                    lite: lite),
                              ),
                            ),
                            Positioned.fill(
                              child: Transform.translate(
                                offset:
                                    Offset(0, math.sin(t * math.pi * 2) * 1.6),
                                child: Transform.scale(
                                  scale: (1.012 +
                                          0.008 *
                                              math.sin(t * math.pi * 2 + 0.7)) *
                                      (1 - 0.018 * seam),
                                  child: CustomPaint(
                                    painter: i < 11
                                        ? MicroEcommercePainter(i, t,
                                            accent: widget.color,
                                            dark: dark,
                                            lite: lite)
                                        : (i < 21
                                            ? MicroHealthcarePainter(i - 11, t,
                                                accent: widget.color,
                                                dark: dark,
                                                lite: lite)
                                            : MicroReceiptPainter(t,
                                                accent: widget.color,
                                                dark: dark,
                                                lite: lite)),
                                  ),
                                ),
                              ),
                            ),
                            Positioned.fill(
                              child: IgnorePointer(
                                child: CustomPaint(
                                  painter: _PremiumGlassPainter(
                                      i, t, accent, dark,
                                      lite: lite),
                                ),
                              ),
                            ),
                            Positioned(
                              left: 18,
                              right: 18,
                              top: 14,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 7,
                                        height: 7,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: accent,
                                          boxShadow: [
                                            BoxShadow(
                                              color: accent.withValues(
                                                  alpha: 0.55),
                                              blurRadius: 6,
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 7),
                                      Flexible(
                                        child: Text(
                                        '$group · $counter',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 10,
                                          letterSpacing: 1.6,
                                          fontWeight: FontWeight.w800,
                                          color: palette.deep
                                              .withValues(alpha: 0.62),
                                        ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  // Title ink is constant: the stage is
                                  // light in both themes by design.
                                  Text(
                                    _titles[i],
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.4,
                                      color: Color(0xFF111111),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Positioned(
                              left: 12,
                              right: 12,
                              bottom: 12,
                              child: Center(
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 320),
                                  curve: Curves.easeOutCubic,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 13, vertical: 6),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(999),
                                    gradient: LinearGradient(
                                      colors: done
                                          ? <Color>[
                                              palette.shades.length > 1
                                                  ? palette.shades[1]
                                                  : palette.deep,
                                              palette.shades.first,
                                            ]
                                          : <Color>[
                                              Colors.white
                                                  .withValues(alpha: 0.95),
                                              palette.shades.last
                                                  .withValues(alpha: 0.88),
                                            ],
                                    ),
                                    border: Border.all(
                                      color: done
                                          ? Colors.white
                                              .withValues(alpha: 0.35)
                                          : palette.primary
                                              .withValues(alpha: 0.30),
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: palette.deep
                                            .withValues(alpha: 0.22),
                                        blurRadius: 18,
                                        offset: const Offset(0, 8),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (done) ...[
                                        Icon(Icons.check_circle_rounded,
                                            size: 14, color: palette.accent),
                                        const SizedBox(width: 6),
                                      ],
                                      Flexible(
                                        child: Text(
                                        _status(i, t),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: done
                                              ? Colors.white
                                              : const Color(0xFF3F3F3A),
                                        ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            // Progress hairline along the bottom edge.
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              height: 3,
                              child: FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: t.clamp(0.0, 1.0),
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [palette.primary, accent],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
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

const _titles = <String>[
  'ADD TO CART',
  'SAVE TO WISHLIST',
  'SECURE CHECKOUT',
  'TRACK ORDER',
  'OUT FOR DELIVERY',
  'PACKAGE DELIVERED',
  'DISCOUNT TAG',
  'PRICE DROP',
  'CLIP COUPON',
  'PAYMENT SUCCESS',
  'EASY RETURNS',
  'HEART BEAT',
  'PILL POP',
  'DNA SPIN',
  'SYRINGE FILL',
  'TEMP RISE',
  'DOCTOR CALL',
  'LAB SPIN',
  'CROSS BUILD',
  'BREATH BLOOM',
  'STEP RING',
  'RECEIPT PRINT',
];

String _status(int i, double t) {
  final done = t > 0.72;
  switch (i) {
    case 0:
      return done ? 'Added to cart' : 'Studio Buds';
    case 1:
      return done ? 'Saved · wishlist 1' : 'Linen overshirt';
    case 2:
      return done
          ? '100% verified'
          : 'Encrypting ${(t / 0.72 * 100).clamp(0, 100).round()}%';
    case 3:
      return done ? 'Arriving in 5 min' : 'Warehouse → your door';
    case 4:
      return done ? 'Almost there' : 'Out for delivery';
    case 5:
      return done ? 'Delivered' : 'Package incoming';
    case 6:
      return done ? 'Discount unlocked' : 'Tap the tag';
    case 7:
      return done ? 'Price dropped' : 'Smart Watch S2';
    case 8:
      return done ? 'Coupon applied · 20% off' : 'Clipping coupon';
    case 9:
      return done ? 'Payment successful' : 'Paying \$129…';
    case 10:
      return done ? 'Refund issued' : 'Return pickup booked';
    case 11:
      return '72 BPM · checking vitals';
    case 12:
      return done ? 'Prescription refilled' : 'Refilling prescription';
    case 13:
      return 'Analysing results…';
    case 14:
      return done ? 'Dose ready' : 'Preparing dose';
    case 15:
      return done ? '98.6° · normal' : 'Measuring…';
    case 16:
      return done ? 'Connected · Dr. Lee' : 'Connecting…';
    case 17:
      return 'Spinning samples…';
    case 18:
      return done ? 'Health records loaded' : 'Loading records…';
    case 19:
      return (t * 2) % 1 < 0.5 ? 'Breathe in…' : 'Breathe out…';
    case 20:
      return done ? 'Goal reached · 8,000 steps' : 'Counting steps';
    default:
      return t > 0.82
          ? 'Receipt torn · print again'
          : (done ? 'Total \$18.50 · thank you' : 'Printing…');
  }
}


Color _microAccent(int scene, Color? override) {
  if (override != null) return override;
  if (scene < 11) return const Color(0xFFF97316);
  if (scene < 21) return const Color(0xFF0EA5A4);
  return const Color(0xFF7C3AED);
}

/// Ambient mesh glow, dot grid and floor light behind every scene.
class _PremiumBackdropPainter extends CustomPainter {
  const _PremiumBackdropPainter(
      this.scene, this.t, this.accent, this.primary, this.dark,
      {this.lite = false});
  final int scene;
  final double t;
  final Color accent;
  final Color primary;
  final bool dark;

  /// Lite quality: sparser dot grid, no floor-light layer.
  final bool lite;

  @override
  void paint(Canvas canvas, Size size) {
    final drift = math.sin(t * math.pi * 2) * 10;
    void orb(Offset c, double r, Color col, double a) {
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [col.withValues(alpha: a), col.withValues(alpha: 0)],
          ).createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }

    final glow = dark ? 1.35 : 1.0;
    orb(Offset(size.width * 0.88 + drift, size.height * 0.08), 118, accent,
        0.30 * glow);
    orb(Offset(size.width * 0.06 - drift, size.height * 0.92), 132, primary,
        0.24 * glow);
    orb(Offset(size.width * 0.52, size.height * 1.05), 150,
        const Color(0xFFFACC15), 0.14 * glow);
    final dot = Paint()
      ..color = primary.withValues(alpha: dark ? 0.10 : 0.07);
    final dotStep = lite ? 44.0 : 22.0;
    for (var x = 14.0; x < size.width; x += dotStep) {
      for (var y = 12.0; y < size.height; y += dotStep) {
        canvas.drawCircle(Offset(x, y), 1.15, dot);
      }
    }
    if (lite) return;
    final floor = Rect.fromLTWH(0, size.height * 0.72, size.width, size.height * 0.28);
    canvas.drawRect(
      floor,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white.withValues(alpha: 0), accent.withValues(alpha: 0.10)],
        ).createShader(floor),
    );
  }

  @override
  bool shouldRepaint(covariant _PremiumBackdropPainter old) =>
      old.t != t ||
      old.scene != scene ||
      old.accent != accent ||
      old.primary != primary ||
      old.dark != dark ||
      old.lite != lite;
}

/// Glass sheen, vignette and deterministic floating particles above
/// the illustration — the light layer that gives the card depth.
class _PremiumGlassPainter extends CustomPainter {
  const _PremiumGlassPainter(this.scene, this.t, this.accent, this.dark,
      {this.lite = false});
  final int scene;
  final double t;
  final Color accent;
  final bool dark;

  /// Lite quality: fewer floating particles; sheen and rim stay,
  /// so the card keeps its glass identity.
  final bool lite;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    // Moving diagonal sheen.
    final sx = -size.width * 0.45 + (size.width * 1.9) * ((t * 0.55) % 1);
    final sheen = Path()
      ..moveTo(sx, size.height)
      ..lineTo(sx + size.width * 0.30, 0)
      ..lineTo(sx + size.width * 0.48, 0)
      ..lineTo(sx + size.width * 0.18, size.height)
      ..close();
    canvas.drawPath(
      sheen,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0),
            Colors.white.withValues(alpha: dark ? 0.13 : 0.20),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(rect),
    );
    // Top glass highlight + soft vignette.
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height * 0.42),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white.withValues(alpha: 0.34), Colors.white.withValues(alpha: 0)],
        ).createShader(rect),
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          radius: 1.05,
          colors: [Colors.transparent, const Color(0xFF0F172A).withValues(alpha: 0.10)],
          stops: const [0.68, 1],
        ).createShader(rect),
    );
    // Floating particles with parallax depth.
    for (var i = 0; i < (lite ? 8 : 22); i++) {
      final seed = (i * 37.7) % 1;
      final depth = 0.35 + ((i * 13) % 10) / 14;
      final x = ((seed * 1.37 + t * 0.018 * depth) % 1) * size.width;
      final y = ((seed * 2.11 - t * 0.035 * depth) % 1) * size.height;
      final twinkle = 0.35 + 0.65 * (0.5 + 0.5 * math.sin(t * math.pi * 4 + i));
      canvas.drawCircle(
        Offset(x, y < 0 ? y + size.height : y),
        0.9 + depth * 1.7,
        Paint()
          ..color = (i.isEven ? accent : Colors.white)
              .withValues(alpha: 0.16 + 0.30 * twinkle * depth),
      );
    }
    // Inner rim light.
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(0.8), const Radius.circular(27)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = Colors.white.withValues(alpha: dark ? 0.45 : 0.75),
    );
  }

  @override
  bool shouldRepaint(covariant _PremiumGlassPainter old) =>
      old.t != t ||
      old.scene != scene ||
      old.accent != accent ||
      old.dark != dark ||
      old.lite != lite;
}
