part of 'inputs.dart';

// ===========================================================================
// Premium input variants: checkbox styles, radio, quantity, slider,
// rating and text inputs. Every widget here is controlled
// (value + onChanged), accepts a `color:` override (null follows the
// active [SpringPalette]) and reads ink/surface colours from the
// brightness-aware theme extensions, so both themes work.
// ===========================================================================

/// Resolves the palette for a widget: derived from [color] when given,
/// otherwise the ambient [SpringPaletteScope] palette.
SpringPalette _paletteOf(BuildContext context, Color? color) =>
    color == null ? context.springPalette : SpringPalette.fromColor(color);

/// Shared card decoration for the premium inputs, in both themes.
BoxDecoration _inputCard(BuildContext context, SpringPalette palette,
    {double radius = 20}) {
  return BoxDecoration(
    color: context.springCard,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: palette.primary.withValues(alpha: 0.18)),
  );
}

/// Renders the six premium [SpringCheckboxStyle]s added after
/// [SpringCheckboxStyle.taskComplete]. [t] runs 0 (unchecked) to
/// 1 (checked) and reverses when unchecked.

/// Rising wave fill for [SpringCheckboxStyle.liquidFill].
class _CheckWavePainter extends CustomPainter {
  _CheckWavePainter(this.t, this.primary, this.deep);
  final double t;
  final Color primary;
  final Color deep;
  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0) return;
    final level = size.height * (1 - t);
    final path = Path()..moveTo(0, size.height);
    for (double x = 0; x <= size.width; x += 2) {
      final y = level +
          math.sin(x / size.width * math.pi * 2 + t * 7) *
              2.4 *
              math.sin(t * math.pi);
      path.lineTo(x, y.clamp(0.0, size.height));
    }
    path
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [primary, deep],
          ).createShader(Offset.zero & size));
  }

  @override
  bool shouldRepaint(_CheckWavePainter old) =>
      old.t != t || old.primary != primary || old.deep != deep;
}

/// Bright arc chasing the border for [SpringCheckboxStyle.borderChase].
class _BorderChasePainter extends CustomPainter {
  _BorderChasePainter(this.t, this.color);
  final double t;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final rect = Rect.fromLTWH(1.5, 1.5, size.width - 3, size.height - 3);
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(9)));
    for (final metric in path.computeMetrics()) {
      final start = metric.length * t;
      final seg = metric.length * 0.32;
      final end = math.min(start + seg, metric.length);
      canvas.drawPath(
          metric.extractPath(start, end),
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round);
      if (start + seg > metric.length) {
        canvas.drawPath(
            metric.extractPath(0, start + seg - metric.length),
            Paint()
              ..color = color
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3
              ..strokeCap = StrokeCap.round);
      }
    }
  }

  @override
  bool shouldRepaint(_BorderChasePainter old) =>
      old.t != t || old.color != color;
}

Widget _premiumCheckboxBox(BuildContext context, SpringCheckboxStyle style,
    double t, SpringPalette palette) {
  final e = Curves.easeOutCubic.transform(t.clamp(0.0, 1.0));
  final back = Curves.easeOutBack.transform(t.clamp(0.0, 1.0));
  final primary = palette.primary;
  Widget check({double scale = 1, double opacity = 1}) => Transform.scale(
        scale: scale,
        child: Icon(Icons.check_rounded,
            size: 18, color: Colors.white.withValues(alpha: opacity.clamp(0.0, 1.0))),
      );
  Widget filledBox({double size = 28, double radius = 9}) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: palette.flood,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(
              color: Colors.white.withValues(alpha: 0.35), width: 1),
          boxShadow: [
            BoxShadow(
                color: palette.deep.withValues(alpha: 0.35 * e),
                blurRadius: 12,
                offset: const Offset(0, 5)),
          ],
        ),
        child: Center(child: check(scale: back, opacity: t)),
      );
  Widget outlineBox({double size = 28, double radius = 9}) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: context.springOpaqueCard,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(
              color: context.springSubInk.withValues(alpha: 0.45), width: 2),
        ),
      );

  switch (style) {
    case SpringCheckboxStyle.magnetic:
      // Corner dots are pulled toward the box; the check snaps in
      // from the left as if attracted by a magnet.
      final dist = 19 - 6 * e;
      return SizedBox(
        width: 48,
        height: 48,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.hardEdge,
          children: [
            for (var i = 0; i < 4; i++)
              Transform.translate(
                offset: Offset(
                  math.cos(math.pi / 4 + i * math.pi / 2) * dist,
                  math.sin(math.pi / 4 + i * math.pi / 2) * dist,
                ),
                child: Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: (i.isEven ? primary : palette.accent)
                        .withValues(alpha: 0.25 + 0.75 * e),
                  ),
                ),
              ),
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: Color.lerp(context.springOpaqueCard, primary, e),
                borderRadius: BorderRadius.circular(9),
                border: Border.all(
                    color: Color.lerp(
                        context.springSubInk.withValues(alpha: 0.45),
                        primary,
                        e)!,
                    width: 2),
              ),
              child: Center(
                child: Transform.translate(
                  offset: Offset(-16 * (1 - back), 0),
                  child: check(opacity: t),
                ),
              ),
            ),
          ],
        ),
      );
    case SpringCheckboxStyle.flip3d:
      // A coin-flip around the vertical axis: outline face out,
      // filled face in (counter-mirrored so the check reads true).
      final filled = e >= 0.5;
      return SizedBox(
        width: 48,
        height: 48,
        child: Center(
          child: Transform.scale(
            scale: 1 + 0.14 * math.sin(e * math.pi),
            child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.0014)
          ..rotateY(e * math.pi),
              child: filled
                  ? Transform.scale(scaleX: -1, child: filledBox())
                  : outlineBox(),
            ),
          ),
        ),
      );
    case SpringCheckboxStyle.shapeShift:
      // Square rounds off and rotates into a diamond; the check
      // counter-rotates so it stays upright.
      return SizedBox(
        width: 48,
        height: 48,
        child: Center(
          child: Transform.rotate(
            angle: e * math.pi / 4,
        child: Container(
          width: 27,
          height: 27,
          decoration: BoxDecoration(
            color: Color.lerp(context.springOpaqueCard, primary, e),
            borderRadius: BorderRadius.circular(8 + 6 * e),
            border: Border.all(
                color: Color.lerp(
                    context.springSubInk.withValues(alpha: 0.45),
                    palette.deep,
                    e)!,
                width: 2),
          ),
          child: Center(
              child: Transform.rotate(
                angle: -e * math.pi / 4,
                child: check(scale: back, opacity: t),
              ),
            ),
          ),
          ),
        ),
      );
    case SpringCheckboxStyle.gooey:
      // A droplet falls in and merges while the blob squashes.
      final squash = math.sin(e * math.pi);
      return SizedBox(
        width: 48,
        height: 48,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Transform.translate(
              offset: Offset(0, -17 * (1 - e)),
              child: Opacity(
                opacity: (squash * 1.4).clamp(0.0, 1.0),
                child: Container(
                  width: 11,
                  height: 13,
                  decoration: BoxDecoration(
                    gradient: palette.flood,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(11),
                      topRight: Radius.circular(11),
                      bottomLeft: Radius.circular(11),
                      bottomRight: Radius.circular(3),
                    ),
                  ),
                ),
              ),
            ),
            Container(
              width: 28 + 9 * squash,
              height: 28 - 6 * squash,
              decoration: BoxDecoration(
                color: Color.lerp(context.springOpaqueCard, primary, e),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(9 + 7 * squash),
                  topRight: Radius.circular(9 + 3 * squash),
                  bottomLeft: Radius.circular(9 + 3 * squash),
                  bottomRight: Radius.circular(9 + 7 * squash),
                ),
                border: Border.all(
                    color: Color.lerp(
                        context.springSubInk.withValues(alpha: 0.45),
                        palette.deep,
                        e)!,
                    width: 2),
              ),
              child: Center(child: check(scale: back, opacity: t)),
            ),
          ],
        ),
      );
    case SpringCheckboxStyle.neonTrace:
      // Dark glass box; a glowing stroke traces the border, then
      // draws the check.
      return SizedBox(
        width: 48,
        height: 48,
        child: Center(
          child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: context.springOpaqueCard,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: primary.withValues(alpha: 0.45 + 0.55 * e),
              width: 2),
          boxShadow: [
            BoxShadow(
                color: primary.withValues(alpha: 0.55 * e),
                blurRadius: 16,
                spreadRadius: 1),
          ],
        ),
        child: CustomPaint(
          painter: _NeonTracePainter(t, primary, palette.accent),
        ),
          ),
        ),
      );
    case SpringCheckboxStyle.stamp:
      // Slams down oversized and rotated, settling with a bounce,
      // inside a dashed-feel accent ring.
      final scale = 1 + 0.45 * (1 - e) - 0.07 * math.sin(e * math.pi);
      return SizedBox(
        width: 48,
        height: 48,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.hardEdge,
          children: [
            Opacity(
              opacity: e,
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: palette.accent.withValues(alpha: 0.8),
                      width: 1.6),
                ),
              ),
            ),
            Transform.rotate(
              angle: -0.24 * (1 - e),
              child: Transform.scale(
                scale: scale,
                child: e < 0.04 ? outlineBox() : filledBox(),
              ),
            ),
          ],
        ),
      );

    case SpringCheckboxStyle.confettiCheck:
      final burst = math.sin(e * math.pi);
      final pieces = _isLite(context) ? 6 : 12;
      return SizedBox(width:48,height:48,child:Stack(alignment:Alignment.center,clipBehavior:Clip.hardEdge,children:[
        for (var i = 0; i < pieces; i++)
          Transform.translate(offset:Offset(math.cos(i*math.pi*2/pieces)*(14+13*burst),math.sin(i*math.pi*2/pieces)*(14+13*burst)-6*burst),
              child:Transform.rotate(angle:i+e*2,child:Opacity(opacity:burst,child:Container(width:i.isEven?6:4,
              height:3,decoration:BoxDecoration(color:[primary,palette.accent,Colors.pinkAccent,Colors.amber][i%4],
              borderRadius:BorderRadius.circular(2)))))),
        e<0.04?outlineBox():filledBox(),
      ]));
    case SpringCheckboxStyle.drawPathCheck:
      return SizedBox(width:48,height:48,child:Center(child:Container(width:32,height:32,decoration:BoxDecoration(color:context.springOpaqueCard,
          borderRadius:BorderRadius.circular(10),border:Border.all(color:Color.lerp(context.springSubInk.withValues(alpha:.45),
          primary,e)!,width:2)),child:CustomPaint(painter:_DrawPathCheckPainter(t,primary)))));
    case SpringCheckboxStyle.starBurstCheck:
      final burst=math.sin(e*math.pi);
      final rays = _isLite(context) ? 4 : 8;
      return SizedBox(width:48,height:48,child:Stack(alignment:Alignment.center,clipBehavior:Clip.hardEdge,children:[
        Transform.scale(scale:.4+.75*burst,child:Opacity(opacity:burst,child:Icon(Icons.star_rounded,size:46,color:palette.accent.withValues(alpha:.85)))),
        for (var i = 0; i < rays; i++) Transform.translate(offset:Offset(math.cos(i*math.pi*2/rays)*(16+8*burst),
            math.sin(i*math.pi*2/rays)*(16+8*burst)),child:Opacity(opacity:burst,child:Container(width:3,height:3,decoration:BoxDecoration(shape:BoxShape.circle,
            color:primary)))),
        e<0.04?outlineBox():filledBox(),
      ]));
    default:
      return outlineBox();
  }
}


/// Draws a check as one pen stroke for [SpringCheckboxStyle.drawPathCheck].
class _DrawPathCheckPainter extends CustomPainter {
  _DrawPathCheckPainter(this.t,this.color);
  final double t; final Color color;
  @override void paint(Canvas canvas, Size size){
    final p=Path()..moveTo(size.width*.24,size.height*.54)..lineTo(size.width*.43,size.height*.72)..lineTo(size.width*.78,size.height*.30);
    canvas.drawPath(p,Paint()..color=color.withValues(alpha:.18)..style=PaintingStyle.stroke..strokeWidth=3.4..strokeCap=StrokeCap.round..strokeJoin=StrokeJoin.round);
    final metric=p.computeMetrics().first;
    canvas.drawPath(metric.extractPath(0,metric.length*t.clamp(0.0,1.0)),Paint()..color=color..style=PaintingStyle.stroke..strokeWidth=3.4..strokeCap=StrokeCap.round..strokeJoin=StrokeJoin.round);
  }
  @override bool shouldRepaint(_DrawPathCheckPainter old)=>old.t!=t||old.color!=color;
}

/// Traces a rounded-rect border then a check, for
/// [SpringCheckboxStyle.neonTrace].
class _NeonTracePainter extends CustomPainter {
  _NeonTracePainter(this.t, this.primary, this.accent);

  final double t;
  final Color primary;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(2.5, 2.5, size.width - 5, size.height - 5);
    final border = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(8)));
    // Always-visible base border so the box reads in dark mode even
    // before the neon trace runs.
    canvas.drawPath(
      border,
      Paint()
        ..color = primary.withValues(alpha: 0.45)
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke,
    );
    for (final metric in border.computeMetrics()) {
      canvas.drawPath(
        metric.extractPath(0, metric.length * t.clamp(0.0, 1.0)),
        Paint()
          ..color = primary
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      );
    }
    final check = Path()
      ..moveTo(size.width * 0.30, size.height * 0.53)
      ..lineTo(size.width * 0.45, size.height * 0.68)
      ..lineTo(size.width * 0.72, size.height * 0.34);
    // Faint check outline while unchecked, so the control is never
    // an invisible dark square.
    canvas.drawPath(
      check,
      Paint()
        ..color = accent.withValues(alpha: 0.35)
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );
    final checkT = ((t - 0.5) / 0.5).clamp(0.0, 1.0);
    if (checkT <= 0) return;
    for (final metric in check.computeMetrics()) {
      canvas.drawPath(
        metric.extractPath(0, metric.length * checkT),
        Paint()
          ..color = accent
          ..strokeWidth = 2.8
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..style = PaintingStyle.stroke,
      );
    }
  }

  @override
  bool shouldRepaint(_NeonTracePainter old) =>
      old.t != t || old.primary != primary || old.accent != accent;
}

