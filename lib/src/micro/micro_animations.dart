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


/// A looping micro-animation scene card, drawn like the reference
/// reels: minimalist light stage, bold black header with a counter,
/// one detailed flat-vector story in the middle and a status pill.
///
/// Tap to replay from the start. The stage keeps the reel look in
/// both themes; [color] is accepted for API consistency.
class SpringMicroAnimation extends StatefulWidget {
  const SpringMicroAnimation({
    super.key,
    required this.scene,
    this.color,
    this.height = 216,
  });

  /// Which scene to play.
  final SpringMicroScene scene;

  /// Accepted for consistency with other widgets; the reel stage
  /// keeps its own black / orange / light palette.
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
            color: const Color(0xFFF4F4F2),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFE3E3DE)),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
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
                          painter: i < 11
                              ? MicroEcommercePainter(i, t)
                              : (i < 21
                                  ? MicroHealthcarePainter(i - 11, t)
                                  : MicroReceiptPainter(t)),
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
                              color: t > 0.72
                                  ? const Color(0xFF111111)
                                  : Colors.white,
                              border: Border.all(
                                  color: const Color(0xFFE0E0DA)),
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
