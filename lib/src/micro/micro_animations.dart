import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/glass.dart';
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
class SpringMicroAnimation extends StatefulWidget {
  const SpringMicroAnimation({
    super.key,
    required this.scene,
    this.color,
    this.height = 216,
  });

  /// Which scene to play.
  final SpringMicroScene scene;

  /// Optional accent override for the ambient glow and status pill.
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
    HapticFeedback.selectionClick();
    _c.forward(from: 0);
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
      child: GestureDetector(
        onTap: _replay,
        child: Container(
          height: widget.height,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFFFFFFF),
                Color(0xFFEEF3FF),
                Color(0xFFFFF3E6),
              ],
              stops: [0, 0.55, 1],
            ),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Colors.white, width: 1.4),
            boxShadow: const [
              BoxShadow(
                color: Color(0x2B1E3A8A),
                blurRadius: 34,
                offset: Offset(0, 18),
              ),
              BoxShadow(
                color: Color(0x1AF97316),
                blurRadius: 24,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) {
                final t = _c.value;
                final fade = t > 0.95 ? 1 - (t - 0.95) / 0.05 : 1.0;
                return Opacity(
                  opacity: fade.clamp(0.0, 1.0),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _PremiumBackdropPainter(i, t, widget.color),
                        ),
                      ),
                      Positioned.fill(
                        child: Transform.translate(
                          offset: Offset(0, math.sin(t * math.pi * 2) * 1.6),
                          child: Transform.scale(
                            scale: 1.012 +
                                0.008 * math.sin(t * math.pi * 2 + 0.7),
                            child: CustomPaint(
                              painter: i < 11
                                  ? MicroEcommercePainter(i, t)
                                  : (i < 21
                                      ? MicroHealthcarePainter(i - 11, t)
                                      : MicroReceiptPainter(t)),
                            ),
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter:
                                _PremiumGlassPainter(i, t, widget.color),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 18,
                        top: 14,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$group · $counter',
                              style: const TextStyle(
                                fontSize: 10,
                                letterSpacing: 1.6,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF9A9A94),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _titles[i],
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
                        left: 0,
                        right: 0,
                        bottom: 12,
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 13, vertical: 6),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              gradient: LinearGradient(
                                colors: t > 0.72
                                    ? const [
                                        Color(0xFF1F2937),
                                        Color(0xFF030712),
                                      ]
                                    : const [
                                        Color(0xF2FFFFFF),
                                        Color(0xD9EEF3FF),
                                      ],
                              ),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.85),
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x2E111827),
                                  blurRadius: 18,
                                  offset: Offset(0, 8),
                                ),
                              ],
                            ),
                            child: Text(
                              _status(i, t),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: t > 0.72
                                    ? Colors.white
                                    : const Color(0xFF555550),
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
      return done ? 'Added to cart ✓' : 'Studio Buds';
    case 1:
      return done ? 'Saved · wishlist 1' : 'Linen overshirt';
    case 2:
      return done
          ? '100% verified ✓'
          : 'Encrypting ${(t / 0.72 * 100).clamp(0, 100).round()}%';
    case 3:
      return done ? 'Arriving in 5 min' : 'Warehouse → your door';
    case 4:
      return done ? 'Almost there' : 'Out for delivery';
    case 5:
      return done ? 'Delivered ✓' : 'Package incoming';
    case 6:
      return done ? 'Discount unlocked' : 'Tap the tag';
    case 7:
      return done ? 'Price dropped ✓' : 'Smart Watch S2';
    case 8:
      return done ? 'Coupon applied · 20% off' : 'Clipping coupon';
    case 9:
      return done ? 'Payment successful ✓' : 'Paying \$129…';
    case 10:
      return done ? 'Refund issued ✓' : 'Return pickup booked';
    case 11:
      return '72 BPM · checking vitals';
    case 12:
      return done ? 'Prescription refilled ✓' : 'Refilling prescription';
    case 13:
      return 'Analysing results…';
    case 14:
      return done ? 'Dose ready ✓' : 'Preparing dose';
    case 15:
      return done ? '98.6° · normal' : 'Measuring…';
    case 16:
      return done ? 'Connected · Dr. Lee' : 'Connecting…';
    case 17:
      return 'Spinning samples…';
    case 18:
      return done ? 'Health records loaded ✓' : 'Loading records…';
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
  const _PremiumBackdropPainter(this.scene, this.t, this.color);
  final int scene;
  final double t;
  final Color? color;

  @override
  void paint(Canvas canvas, Size size) {
    final accent = _microAccent(scene, color);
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

    orb(Offset(size.width * 0.88 + drift, size.height * 0.08), 118, accent, 0.30);
    orb(Offset(size.width * 0.06 - drift, size.height * 0.92), 132,
        const Color(0xFF60A5FA), 0.24);
    orb(Offset(size.width * 0.52, size.height * 1.05), 150,
        const Color(0xFFFACC15), 0.14);
    final dot = Paint()..color = const Color(0xFF1E3A8A).withValues(alpha: 0.055);
    for (var x = 14.0; x < size.width; x += 22) {
      for (var y = 12.0; y < size.height; y += 22) {
        canvas.drawCircle(Offset(x, y), 1.15, dot);
      }
    }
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
      old.t != t || old.scene != scene || old.color != color;
}

/// Glass sheen, vignette and deterministic floating particles above
/// the illustration — the light layer that gives the card depth.
class _PremiumGlassPainter extends CustomPainter {
  const _PremiumGlassPainter(this.scene, this.t, this.color);
  final int scene;
  final double t;
  final Color? color;

  @override
  void paint(Canvas canvas, Size size) {
    final accent = _microAccent(scene, color);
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
            Colors.white.withValues(alpha: 0.20),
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
    for (var i = 0; i < 22; i++) {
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
        ..color = Colors.white.withValues(alpha: 0.75),
    );
  }

  @override
  bool shouldRepaint(covariant _PremiumGlassPainter old) =>
      old.t != t || old.scene != scene || old.color != color;
}
