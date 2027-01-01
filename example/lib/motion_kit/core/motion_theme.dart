import 'package:flutter/material.dart';

/// Badha widget na light / dark rang ek j jagya e
class MotionColors {
  const MotionColors(this.dark);
  final bool dark;

  Color _p(int d, int l) => Color(dark ? d : l);
  Color get bg => _p(0xFF121212, 0xFFF4F5F8);
  Color get card => _p(0xFF191919, 0xFFFFFFFF);
  Color get track => _p(0xFF0C0C0C, 0xFFECEEF3);
  Color get line => _p(0xFF3A3A3A, 0xFFD5D8E0);
  Color get muted => _p(0xFF8E8E8E, 0xFF6B7080);
  Color get ink => _p(0xFFFFFFFF, 0xFF12141C);
  Color get thumb => _p(0xFFEDEDED, 0xFF1B1D24);
  Color get onThumb => _p(0xFF000000, 0xFFFFFFFF);
  Color get fill => _p(0xFF2A2A2A, 0xFFE2E5EC);
  Color get fill2 => _p(0xFF454545, 0xFFFFFFFF);

  LinearGradient get shineGradient => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: dark
            ? const [Color(0xFFFFFFFF), Color(0xFFC9C9C9)]
            : const [Color(0xFF3A3D48), Color(0xFF16181F)],
      );

  BoxDecoration box({Color? color, double r = 14, bool border = true}) =>
      BoxDecoration(
        color: color ?? track,
        borderRadius: BorderRadius.circular(r),
        border: border ? Border.all(color: line) : null,
      );

  BoxDecoration shine([double r = 12]) => BoxDecoration(
      gradient: shineGradient, borderRadius: BorderRadius.circular(r));
}

extension MotionContext on BuildContext {
  MotionColors get motion =>
      MotionColors(Theme.of(this).brightness == Brightness.dark);
}
