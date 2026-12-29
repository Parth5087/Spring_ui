part of 'navigation.dart';

/// Glassy tabs V5: frosted pill, gradient lens, icon+label.
class GlassyTabsV5 extends StatelessWidget {
  const GlassyTabsV5({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
    this.color,
  });

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return _GlassyTabs(
      labels: labels,
      index: index,
      onChanged: onChanged,
      color: color,
      variant: 5,
    );
  }
}

/// Glassy tabs V7: clear glass, oval lens, dot indicator.
class GlassyTabsV7 extends StatelessWidget {
  const GlassyTabsV7({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
    this.color,
  });

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return _GlassyTabs(
      labels: labels,
      index: index,
      onChanged: onChanged,
      color: color,
      variant: 7,
    );
  }
}

class _GlassyTabs extends StatelessWidget {
  const _GlassyTabs({
    required this.labels,
    required this.index,
    required this.onChanged,
    this.color,
    required this.variant,
  });

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;
  final Color? color;
  final int variant;

  void _select(int i) {
    SpringHaptics.selection();
    onChanged(i);
  }

  @override
  Widget build(BuildContext context) {
    final palette =
        color == null ? context.springPalette : SpringPalette.fromColor(color!);
    final height = variant == 5 ? 58.0 : 52.0;
    return springCustomize(
      color: color,
      child: LayoutBuilder(
        builder: (context, c) {
          final slot = c.maxWidth / labels.length;
          return GlassBox(
            radius: 999,
            child: SizedBox(
              height: height,
              child: Stack(
                children: [
                  AnimatedPositioned(
                    duration: _navDuration(
                      context,
                      const Duration(milliseconds: 520),
                    ),
                    curve: Curves.easeOutCubic,
                    left: slot * index + 5,
                    top: 5,
                    width: slot > 10 ? slot - 10 : 0,
                    height: height - 10,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: variant == 5 ? palette.flood : null,
                        color: variant == 7
                            ? Colors.white.withValues(
                                alpha: context.springIsDark ? 0.16 : 0.75,
                              )
                            : null,
                        borderRadius: BorderRadius.circular(999),
                        border: variant == 7
                            ? Border.all(
                                color: Colors.white.withValues(alpha: 0.7),
                              )
                            : null,
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      for (var i = 0; i < labels.length; i++)
                        Expanded(
                          child: _NavItemAccess(
                            label: labels[i],
                            selected: i == index,
                            onActivate: () => _select(i),
                            onNext: () => _select(
                              (i + 1).clamp(0, labels.length - 1),
                            ),
                            onPrevious: () => _select(
                              (i - 1).clamp(0, labels.length - 1),
                            ),
                            canNext: i < labels.length - 1,
                            canPrevious: i > 0,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              excludeFromSemantics: true,
                              onTap: () => _select(i),
                              child: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                        labels[i],
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: i == index
                                              ? (variant == 5
                                                  ? Colors.white
                                                  : context.springInk)
                                              : context.springMutedIcon,
                                        ),
                                    ),
                                    if (variant == 7)
                                      AnimatedContainer(
                                        duration: _navDuration(
                                          context,
                                          const Duration(milliseconds: 360),
                                        ),
                                        width: i == index ? 18 : 5,
                                        height: 5,
                                        decoration: BoxDecoration(
                                          gradient: palette.flood,
                                          borderRadius:
                                              BorderRadius.circular(99),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
