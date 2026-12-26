import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/glass.dart';
import '../theme/spring_palettes.dart';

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

/// A looping micro-animation scene card.
///
/// Tap to replay from the start. Colours follow the active palette
/// (or [color] for this one widget) and both themes.
class SpringMicroAnimation extends StatefulWidget {
  const SpringMicroAnimation({
    super.key,
    required this.scene,
    this.color,
    this.height = 168,
  });

  /// Which scene to play.
  final SpringMicroScene scene;

  /// Recolors this scene; null uses the active palette.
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
    duration: const Duration(milliseconds: 3000),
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
    return springCustomize(
      color: widget.color,
      child: GestureDetector(
        onTap: _replay,
        child: Container(
          height: widget.height,
          decoration: BoxDecoration(
            color: context.springOpaqueCard,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: context.springSubInk.withValues(alpha: 0.18),
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) => _SceneView(
                scene: widget.scene,
                t: _c.value,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Segment progress: 0 before [a], 1 after [b], eased between.
double _seg(double t, double a, double b) =>
    Curves.easeOutCubic.transform(((t - a) / (b - a)).clamp(0.0, 1.0));

double _lerp(double a, double b, double t) => a + (b - a) * t;

class _SceneView extends StatelessWidget {
  const _SceneView({required this.scene, required this.t});

  final SpringMicroScene scene;
  final double t;

  @override
  Widget build(BuildContext context) {
    final primary = context.springPrimary;
    final accent = context.springAccent;
    final ink = context.springInk;
    final sub = context.springSubInk;
    // Hold the finished frame, then fade for the loop restart.
    final fade = t > 0.94 ? 1 - (t - 0.94) / 0.06 : 1.0;

    Widget status(String text, {bool done = false}) => Positioned(
          left: 0,
          right: 0,
          bottom: 12,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: done ? context.springFlood : null,
                color: done ? null : context.springSurface,
              ),
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: done ? Colors.white : sub,
                ),
              ),
            ),
          ),
        );

    Widget disc(IconData icon, double size, Color bg, Color fg) => Container(
          width: size,
          height: size,
          decoration: BoxDecoration(shape: BoxShape.circle, color: bg),
          child: Icon(icon, size: size * 0.52, color: fg),
        );

    Widget checkPop(double p, {double size = 34}) => Transform.scale(
          scale: p <= 0 ? 0 : Curves.easeOutBack.transform(p.clamp(0.0, 1.0)),
          child: disc(Icons.check_rounded, size, const Color(0xFF22A35B),
              Colors.white),
        );

    final children = <Widget>[
      Positioned.fill(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                primary.withValues(alpha: 0.10),
                accent.withValues(alpha: 0.06),
              ],
            ),
          ),
        ),
      ),
    ];

    switch (scene) {
      case SpringMicroScene.addToCart:
        final fly = _seg(t, 0.15, 0.55);
        final done = _seg(t, 0.6, 0.75);
        children.addAll([
          Positioned(
            left: 34,
            top: 44,
            child: Opacity(
              opacity: 1 - fly,
              child: disc(Icons.headphones_rounded, 54,
                  context.springSurface, ink),
            ),
          ),
          Positioned(
            left: _lerp(52, 196, fly),
            top: 44 - math.sin(fly * math.pi) * 34 + fly * 14,
            child: Transform.scale(
              scale: 1 - fly * 0.55,
              child: disc(Icons.headphones_rounded, 40, primary, Colors.white),
            ),
          ),
          Positioned(
            right: 40,
            top: 52,
            child: Transform.scale(
              scale: 1 + math.sin(done * math.pi) * 0.12,
              child: Icon(Icons.shopping_cart_rounded, size: 52, color: ink),
            ),
          ),
          if (done > 0)
            Positioned(
              right: 34,
              top: 44,
              child: Transform.scale(
                scale: Curves.easeOutBack.transform(done),
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                      shape: BoxShape.circle, gradient: context.springFlood),
                  child: const Center(
                    child: Text('1',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w800)),
                  ),
                ),
              ),
            ),
          status(done > 0.5 ? 'Added to cart' : 'Studio Buds',
              done: done > 0.5),
        ]);
      case SpringMicroScene.saveWishlist:
        final pop = _seg(t, 0.25, 0.5);
        final count = _seg(t, 0.5, 0.65);
        children.addAll([
          Center(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 34),
              child: Transform.scale(
                scale: 1 + math.sin(pop * math.pi) * 0.35,
                child: Icon(
                  pop > 0.4
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  size: 64,
                  color: pop > 0.4
                      ? const Color(0xFFE5484D)
                      : sub,
                ),
              ),
            ),
          ),
          for (var i = 0; i < 6; i++)
            Positioned(
              left: 150 + math.cos(i * math.pi / 3) * 52 * pop,
              top: 52 + math.sin(i * math.pi / 3) * 40 * pop,
              child: Opacity(
                opacity: (1 - pop) * (pop > 0 ? 1 : 0),
                child: Icon(Icons.favorite_rounded,
                    size: 13, color: const Color(0xFFE5484D)),
              ),
            ),
          status(count > 0.5 ? 'Saved · wishlist 1' : 'Save to wishlist',
              done: count > 0.5),
        ]);
      case SpringMicroScene.secureCheckout:
        final p = _seg(t, 0.1, 0.8);
        final done = _seg(t, 0.8, 0.92);
        children.addAll([
          Positioned(
            left: 0,
            right: 0,
            top: 26,
            child: Center(
              child: Transform.scale(
                scale: 1 + math.sin(done * math.pi) * 0.15,
                child: disc(
                    done > 0.5
                        ? Icons.verified_user_rounded
                        : Icons.lock_rounded,
                    54,
                    done > 0.5
                        ? const Color(0xFF22A35B)
                        : context.springSurface,
                    done > 0.5 ? Colors.white : ink),
              ),
            ),
          ),
          Positioned(
            left: 44,
            right: 44,
            top: 98,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: p,
                minHeight: 10,
                backgroundColor: context.springSurface,
                valueColor: AlwaysStoppedAnimation<Color>(primary),
              ),
            ),
          ),
          status(
              done > 0.5
                  ? 'Verified · secure'
                  : 'Encrypting ${(p * 100).round()}%',
              done: done > 0.5),
        ]);
      case SpringMicroScene.trackOrder:
        final p = _seg(t, 0.1, 0.85);
        children.addAll([
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(30, 18, 30, 48),
              child: CustomPaint(
                painter: _RoutePainter(p, primary, sub),
              ),
            ),
          ),
          status(p > 0.9 ? 'Arriving in 5 min' : 'On the way · 12 min',
              done: p > 0.9),
        ]);
      case SpringMicroScene.outForDelivery:
        final p = _seg(t, 0.08, 0.85);
        children.addAll([
          Positioned(
            left: _lerp(18, 218, p),
            top: 42 + math.sin(t * math.pi * 10) * 1.6,
            child: Icon(Icons.local_shipping_rounded, size: 56, color: primary),
          ),
          Positioned(
            left: 24,
            right: 24,
            top: 104,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var i = 0; i < 4; i++)
                  Container(
                    width: p * 4 > i ? 26 : 14,
                    height: 6,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      color: p * 4 > i
                          ? primary
                          : sub.withValues(alpha: 0.3),
                    ),
                  ),
              ],
            ),
          ),
          status(p > 0.9 ? 'Almost there' : 'Out for delivery',
              done: p > 0.9),
        ]);
      case SpringMicroScene.packageDelivered:
        final drop = _seg(t, 0.1, 0.7);
        final done = _seg(t, 0.72, 0.86);
        children.addAll([
          Positioned(
            left: 0,
            right: 0,
            top: _lerp(6, 62, drop),
            child: Center(
              child: Transform.rotate(
                angle: math.sin(t * math.pi * 6) * 0.08 * (1 - drop),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (drop < 0.95)
                      Icon(Icons.umbrella_rounded, size: 44, color: accent),
                    disc(Icons.inventory_2_rounded, 48, primary, Colors.white),
                  ],
                ),
              ),
            ),
          ),
          if (done > 0)
            Positioned(right: 96, top: 58, child: checkPop(done)),
          status(done > 0.5 ? 'Delivered' : 'Package on its way down',
              done: done > 0.5),
        ]);
      case SpringMicroScene.discountTag:
        final swing = _seg(t, 0.1, 0.6);
        final lit = _seg(t, 0.55, 0.75);
        children.addAll([
          Center(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 30),
              child: Transform.rotate(
                angle: math.sin(swing * math.pi * 3) * 0.35 * (1 - swing) -
                    0.12,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: lit > 0.5 ? context.springFlood : null,
                    color: lit > 0.5 ? null : context.springSurface,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.local_offer_rounded,
                          color: lit > 0.5 ? Colors.white : sub),
                      const SizedBox(width: 8),
                      Text('30% OFF',
                          style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: lit > 0.5 ? Colors.white : ink)),
                    ],
                  ),
                ),
              ),
            ),
          ),
          status(lit > 0.5 ? 'Discount unlocked' : 'Tap the tag',
              done: lit > 0.5),
        ]);
      case SpringMicroScene.priceDrop:
        final drop = _seg(t, 0.3, 0.6);
        children.addAll([
          Positioned(
            left: 40,
            top: 36,
            child: disc(Icons.watch_rounded, 58, context.springSurface, ink),
          ),
          Positioned(
            left: 118,
            top: 40,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Smart Watch S2',
                    style: TextStyle(
                        fontWeight: FontWeight.w800, color: ink, fontSize: 15)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text('\$249',
                        style: TextStyle(
                          color: sub,
                          fontSize: 16,
                          decoration: drop > 0.3
                              ? TextDecoration.lineThrough
                              : null,
                        )),
                    const SizedBox(width: 10),
                    Transform.translate(
                      offset: Offset(0, (1 - drop) * -14),
                      child: Opacity(
                        opacity: drop,
                        child: Text('\$199',
                            style: TextStyle(
                                color: primary,
                                fontSize: 22,
                                fontWeight: FontWeight.w900)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (drop > 0)
            Positioned(
              right: 36,
              top: 30 + (1 - drop) * -18,
              child: Transform.scale(
                scale: Curves.easeOutBack.transform(drop.clamp(0.0, 1.0)),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5484D),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text('-20%',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w800)),
                ),
              ),
            ),
          status(drop > 0.6 ? 'Price dropped' : 'Watching price',
              done: drop > 0.6),
        ]);
      case SpringMicroScene.clipCoupon:
        final cut = _seg(t, 0.15, 0.7);
        final done = _seg(t, 0.72, 0.88);
        children.addAll([
          Center(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 32),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Transform.translate(
                    offset: Offset(-cut * 12, cut * 5),
                    child: _coupon(context, 'SAVE', primary, ink),
                  ),
                  SizedBox(width: 4 + cut * 14),
                  Transform.translate(
                    offset: Offset(cut * 12, -cut * 5),
                    child: _coupon(context, '20%', primary, ink),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: _lerp(70, 228, cut),
            top: 34,
            child: Transform.rotate(
              angle: -0.5 + math.sin(t * math.pi * 14) * 0.12,
              child: Icon(Icons.content_cut_rounded, size: 30, color: accent),
            ),
          ),
          status(done > 0.5 ? 'Coupon applied · 20% off' : 'Clipping coupon',
              done: done > 0.5),
        ]);
      case SpringMicroScene.paymentSuccess:
        final pay = _seg(t, 0.15, 0.6);
        final done = _seg(t, 0.62, 0.8);
        children.addAll([
          Center(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 30),
              child: Transform.rotate(
                angle: (1 - pay) * -0.08,
                child: Container(
                  width: 168,
                  height: 92,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    gradient: context.springFlood,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.credit_card_rounded,
                          color: Colors.white),
                      const Spacer(),
                      Text('\$129',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w900)),
                      Text('Visa ···· 4242',
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 12)),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (done > 0)
            Positioned(right: 62, top: 30, child: checkPop(done, size: 40)),
          status(done > 0.5 ? 'Payment successful' : 'Paying…',
              done: done > 0.5),
        ]);
      case SpringMicroScene.easyReturns:
        final back = _seg(t, 0.12, 0.65);
        final done = _seg(t, 0.68, 0.85);
        children.addAll([
          Positioned(
            left: _lerp(226, 44, back),
            top: 52 - math.sin(back * math.pi) * 30,
            child: Transform.rotate(
              angle: -back * 0.6,
              child:
                  disc(Icons.inventory_2_rounded, 50, primary, Colors.white),
            ),
          ),
          Positioned(
            left: 36,
            top: 58,
            child: Icon(Icons.storefront_rounded, size: 44, color: sub),
          ),
          if (done > 0)
            Positioned(
              right: 44,
              top: 46,
              child: Transform.scale(
                scale: Curves.easeOutBack.transform(done),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: const Color(0xFF22A35B),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text('Refund \$49',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w800)),
                ),
              ),
            ),
          status(done > 0.5 ? 'Refund issued' : 'Return pickup booked',
              done: done > 0.5),
        ]);
      case SpringMicroScene.heartBeat:
        final p = _seg(t, 0.05, 0.85);
        children.addAll([
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 26, 24, 56),
              child: CustomPaint(painter: _EcgPainter(p, primary)),
            ),
          ),
          Positioned(
            right: 30,
            top: 22,
            child: Transform.scale(
              scale: 1 + math.sin(t * math.pi * 8) * 0.14,
              child: const Icon(Icons.favorite_rounded,
                  size: 34, color: Color(0xFFE5484D)),
            ),
          ),
          status('72 BPM · checking vitals', done: p > 0.9),
        ]);
      case SpringMicroScene.pillPop:
        children.addAll([
          Positioned(
            left: 42,
            top: 44,
            child: Container(
              width: 72,
              height: 52,
              decoration: BoxDecoration(
                color: context.springSurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: sub.withValues(alpha: 0.3)),
              ),
              child: Wrap(
                alignment: WrapAlignment.center,
                runAlignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var i = 0; i < 6; i++)
                    Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _seg(t, 0.15 + i * 0.09, 0.3 + i * 0.09) > 0.5
                            ? sub.withValues(alpha: 0.25)
                            : accent,
                      ),
                    ),
                ],
              ),
            ),
          ),
          for (var i = 0; i < 3; i++)
            Builder(builder: (context) {
              final p = _seg(t, 0.2 + i * 0.18, 0.48 + i * 0.18);
              return Positioned(
                left: _lerp(96, 226, p),
                top: 58 - math.sin(p * math.pi) * 36,
                child: Opacity(
                  opacity: p <= 0 || p >= 1 ? 0 : 1,
                  child: Transform.rotate(
                    angle: p * 2.4,
                    child: Container(
                      width: 26,
                      height: 13,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: LinearGradient(
                            colors: [accent, Colors.white]),
                      ),
                    ),
                  ),
                ),
              );
            }),
          Positioned(
            right: 40,
            top: 40,
            child: Icon(Icons.medication_rounded, size: 58, color: primary),
          ),
          status(_seg(t, 0.75, 0.9) > 0.5
              ? 'Prescription refilled'
              : 'Refilling prescription',
              done: _seg(t, 0.75, 0.9) > 0.5),
        ]);
      case SpringMicroScene.dnaSpin:
        children.addAll([
          Center(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 30),
              child: SizedBox(
                width: 190,
                height: 84,
                child: CustomPaint(
                  painter: _DnaPainter(t, primary, accent),
                ),
              ),
            ),
          ),
          status('Analysing results…'),
        ]);
      case SpringMicroScene.syringeFill:
        final fill = _seg(t, 0.12, 0.8);
        children.addAll([
          Center(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 30),
              child: Transform.rotate(
                angle: -0.7,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 128,
                      height: 34,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: sub, width: 2),
                        color: context.springSurface,
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          width: 124 * fill,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            gradient: context.springFlood,
                          ),
                        ),
                      ),
                    ),
                    Container(width: 34, height: 4, color: sub),
                  ],
                ),
              ),
            ),
          ),
          status(fill > 0.95 ? 'Dose ready' : 'Preparing dose',
              done: fill > 0.95),
        ]);
      case SpringMicroScene.tempRise:
        final rise = _seg(t, 0.1, 0.82);
        children.addAll([
          Center(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 30, right: 70),
              child: SizedBox(
                width: 30,
                height: 96,
                child: Stack(
                  alignment: Alignment.bottomCenter,
                  children: [
                    Container(
                      width: 16,
                      height: 88,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        color: context.springSurface,
                        border: Border.all(color: sub.withValues(alpha: 0.4)),
                      ),
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Container(
                          height: 84 * rise,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            color: const Color(0xFFE5484D),
                          ),
                        ),
                      ),
                    ),
                    Container(
                      width: 30,
                      height: 30,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFFE5484D),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            right: 64,
            top: 48,
            child: Text(
              '${(96 + rise * 2.6).toStringAsFixed(1)}°',
              style: TextStyle(
                  fontSize: 30, fontWeight: FontWeight.w900, color: ink),
            ),
          ),
          status(rise > 0.95 ? 'Normal temperature' : 'Measuring…',
              done: rise > 0.95),
        ]);
      case SpringMicroScene.doctorCall:
        final ring = (t * 2) % 1;
        final connected = _seg(t, 0.55, 0.7);
        children.addAll([
          Center(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 30),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (connected < 0.5)
                    Container(
                      width: 74 + ring * 44,
                      height: 74 + ring * 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: primary.withValues(alpha: (1 - ring) * 0.6),
                          width: 2,
                        ),
                      ),
                    ),
                  disc(Icons.person_rounded, 72, primary, Colors.white),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: disc(Icons.videocam_rounded, 30,
                        const Color(0xFF22A35B), Colors.white),
                  ),
                ],
              ),
            ),
          ),
          status(connected > 0.5 ? 'Connected · Dr. Lee' : 'Connecting…',
              done: connected > 0.5),
        ]);
      case SpringMicroScene.labSpin:
        children.addAll([
          Center(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 30),
              child: Transform.rotate(
                angle: t * math.pi * 6,
                child: SizedBox(
                  width: 96,
                  height: 96,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: sub.withValues(alpha: 0.35), width: 2),
                        ),
                      ),
                      for (var i = 0; i < 6; i++)
                        Transform.translate(
                          offset: Offset(math.cos(i * math.pi / 3) * 34,
                              math.sin(i * math.pi / 3) * 34),
                          child: Container(
                            width: 18,
                            height: 18,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: i.isEven ? primary : accent,
                            ),
                          ),
                        ),
                      disc(Icons.science_rounded, 34, context.springSurface,
                          ink),
                    ],
                  ),
                ),
              ),
            ),
          ),
          status('Spinning samples…'),
        ]);
      case SpringMicroScene.crossBuild:
        final p = _seg(t, 0.1, 0.75);
        final done = _seg(t, 0.78, 0.9);
        Widget piece(double dx, double dy, double w, double h, double delay) {
          final q = _seg(t, 0.1 + delay, 0.55 + delay);
          return Transform.translate(
            offset: Offset(dx * (1 - q), dy * (1 - q)),
            child: Opacity(
              opacity: q,
              child: Container(
                width: w,
                height: h,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  gradient: context.springFlood,
                ),
              ),
            ),
          );
        }

        children.addAll([
          Center(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 30),
              child: Transform.scale(
                scale: 1 + math.sin(done * math.pi) * 0.12,
                child: SizedBox(
                  width: 84,
                  height: 84,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      piece(0, -46, 28, 84, 0),
                      piece(-46, 0, 84, 28, 0.12),
                    ],
                  ),
                ),
              ),
            ),
          ),
          status(done > 0.5 ? 'Health records loaded' : 'Loading records…',
              done: done > 0.5),
        ]);
        // Keep the compiler aware p drives the assembly timing.
        assert(p >= 0);
      case SpringMicroScene.breathBloom:
        final breath = (math.sin(t * math.pi * 2 - math.pi / 2) + 1) / 2;
        children.addAll([
          Center(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 30),
              child: SizedBox(
                width: 110,
                height: 110,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    for (var i = 0; i < 8; i++)
                      Transform.translate(
                        offset: Offset(
                          math.cos(i * math.pi / 4) * (14 + breath * 24),
                          math.sin(i * math.pi / 4) * (14 + breath * 24),
                        ),
                        child: Container(
                          width: 26 + breath * 10,
                          height: 26 + breath * 10,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: (i.isEven ? primary : accent)
                                .withValues(alpha: 0.55),
                          ),
                        ),
                      ),
                    disc(Icons.spa_rounded, 40, primary, Colors.white),
                  ],
                ),
              ),
            ),
          ),
          status(breath > 0.5 ? 'Breathe in…' : 'Breathe out…'),
        ]);
      case SpringMicroScene.stepRing:
        final p = _seg(t, 0.08, 0.85);
        children.addAll([
          Center(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 30),
              child: SizedBox(
                width: 96,
                height: 96,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 96,
                      height: 96,
                      child: CircularProgressIndicator(
                        value: p,
                        strokeWidth: 10,
                        backgroundColor: context.springSurface,
                        valueColor: AlwaysStoppedAnimation<Color>(primary),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.directions_walk_rounded,
                            size: 26, color: ink),
                        Text('${(p * 8000).round()}',
                            style: TextStyle(
                                fontWeight: FontWeight.w900, color: ink)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          status(p > 0.95 ? 'Goal reached · 8,000 steps' : 'Counting steps',
              done: p > 0.95),
        ]);
      case SpringMicroScene.receiptPrint:
        final print = _seg(t, 0.12, 0.68);
        final tear = _seg(t, 0.74, 0.9);
        children.addAll([
          Positioned(
            left: 0,
            right: 0,
            top: 14,
            child: Center(
              child: Container(
                width: 150,
                height: 16,
                decoration: BoxDecoration(
                  color: ink.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 28,
            child: Center(
              child: Transform.translate(
                offset: Offset(tear * 26, tear * 60),
                child: Transform.rotate(
                  angle: tear * 0.35,
                  child: Opacity(
                    opacity: 1 - tear,
                    child: Container(
                      width: 128,
                      height: 104 * print,
                      padding: const EdgeInsets.all(10),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.vertical(
                            bottom: Radius.circular(6)),
                      ),
                      child: print < 0.25
                          ? const SizedBox.shrink()
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('SPRING STUDIO',
                                    style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.black)),
                                const SizedBox(height: 6),
                                for (var i = 0; i < 3; i++)
                                  Container(
                                    height: 5,
                                    margin: const EdgeInsets.only(bottom: 5),
                                    width: 70.0 + i * 14,
                                    color: Colors.black26,
                                  ),
                                const Spacer(),
                                Row(
                                  children: [
                                    for (var i = 0; i < 14; i++)
                                      Container(
                                        width: i.isEven ? 2 : 4,
                                        height: 16,
                                        margin:
                                            const EdgeInsets.only(right: 2),
                                        color: Colors.black,
                                      ),
                                  ],
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          status(
              tear > 0.4
                  ? 'Receipt torn · print again'
                  : print > 0.9
                      ? 'Total \$18.50 · thank you'
                      : 'Printing…',
              done: print > 0.9 && tear <= 0.4),
        ]);
    }

    return Opacity(
      opacity: fade.clamp(0.0, 1.0),
      child: Stack(clipBehavior: Clip.hardEdge, children: children),
    );
  }

  Widget _coupon(
      BuildContext context, String text, Color primary, Color ink) {
    return Container(
      width: 76,
      height: 52,
      decoration: BoxDecoration(
        color: context.springSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: primary, width: 1.6),
      ),
      child: Center(
        child: Text(text,
            style: TextStyle(
                fontSize: 18, fontWeight: FontWeight.w900, color: ink)),
      ),
    );
  }
}

class _RoutePainter extends CustomPainter {
  _RoutePainter(this.p, this.color, this.sub);

  final double p;
  final Color color;
  final Color sub;

  @override
  void paint(Canvas canvas, Size size) {
    final start = Offset(14, size.height - 12);
    final end = Offset(size.width - 16, 16);
    final c1 = Offset(size.width * 0.35, size.height - 8);
    final c2 = Offset(size.width * 0.6, 12);
    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, end.dx, end.dy);
    canvas.drawPath(
      path,
      Paint()
        ..color = sub.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
    final metric = path.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * p),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
    final pos = metric.getTangentForOffset(metric.length * p)?.position ??
        start;
    canvas.drawCircle(start, 7, Paint()..color = sub);
    canvas.drawCircle(end, 9, Paint()..color = color);
    canvas.drawCircle(
        end, 4, Paint()..color = Colors.white);
    canvas.drawCircle(pos, 11, Paint()..color = Colors.white);
    canvas.drawCircle(pos, 8, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_RoutePainter old) => old.p != p || old.color != color;
}

class _EcgPainter extends CustomPainter {
  _EcgPainter(this.p, this.color);

  final double p;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final mid = size.height / 2;
    final points = <Offset>[];
    for (double x = 0; x <= size.width; x += 3) {
      final phase = (x / size.width * 3) % 1;
      double y = mid;
      if (phase > 0.42 && phase < 0.5) {
        y = mid - (phase - 0.42) / 0.08 * size.height * 0.42;
      } else if (phase >= 0.5 && phase < 0.58) {
        y = mid - size.height * 0.42 +
            (phase - 0.5) / 0.08 * size.height * 0.58;
      } else if (phase >= 0.58 && phase < 0.66) {
        y = mid + size.height * 0.16 -
            (phase - 0.58) / 0.08 * size.height * 0.16;
      }
      points.add(Offset(x, y));
    }
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color.withValues(alpha: 0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    final metric = path.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * p),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_EcgPainter old) => old.p != p || old.color != color;
}

class _DnaPainter extends CustomPainter {
  _DnaPainter(this.t, this.colorA, this.colorB);

  final double t;
  final Color colorA;
  final Color colorB;

  @override
  void paint(Canvas canvas, Size size) {
    final mid = size.height / 2;
    for (var i = 0; i <= 16; i++) {
      final x = 8 + i * (size.width - 16) / 16;
      final phase = t * math.pi * 4 + i * 0.55;
      final y1 = mid + math.sin(phase) * size.height * 0.36;
      final y2 = mid - math.sin(phase) * size.height * 0.36;
      final depth = (math.cos(phase) + 1) / 2;
      canvas.drawLine(
        Offset(x, y1),
        Offset(x, y2),
        Paint()
          ..color = colorA.withValues(alpha: 0.3)
          ..strokeWidth = 2,
      );
      canvas.drawCircle(
          Offset(x, y1), 3 + depth * 3.5, Paint()..color = colorA);
      canvas.drawCircle(
          Offset(x, y2), 3 + (1 - depth) * 3.5, Paint()..color = colorB);
    }
  }

  @override
  bool shouldRepaint(_DnaPainter old) => old.t != t;
}
