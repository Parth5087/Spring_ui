import 'package:flutter/material.dart';
import 'package:spring_ui/spring_ui.dart';

import 'motion_kit/buttons/aurora_button.dart';
import 'motion_kit/buttons/brutalist_button.dart';
import 'motion_kit/buttons/clay_button.dart';
import 'motion_kit/buttons/glass_button.dart';
import 'motion_kit/buttons/liquid_glass_button.dart';
import 'motion_kit/buttons/morphing_button.dart';
import 'motion_kit/buttons/neumorphic_button.dart';
import 'motion_kit/buttons/tactile3d_button.dart';
import 'motion_kit/cards_charts/live_widgets.dart';
import 'motion_kit/classic/classic.dart';
import 'motion_kit/core/motion_theme.dart';
import 'motion_kit/health/health.dart';
import 'motion_kit/micro/check_list.dart';
import 'motion_kit/micro/filter_chips.dart';
import 'motion_kit/micro/floating_field.dart';
import 'motion_kit/micro/otp_boxes.dart';
import 'motion_kit/micro/page_dots.dart';
import 'motion_kit/micro/press_hold.dart';
import 'motion_kit/micro/promo_code.dart';
import 'motion_kit/micro/reorder_list.dart';
import 'motion_kit/micro/time_wheel.dart';
import 'motion_kit/micro/typing_bubble.dart';
import 'motion_kit/navigation/glass_lens_bar.dart';
import 'motion_kit/navigation/hop_bar.dart';
import 'motion_kit/navigation/liquid_notch_bar.dart';
import 'motion_kit/navigation/liquid_tab_bar.dart';
import 'motion_kit/navigation/name_pill_bar.dart';
import 'motion_kit/pickers/bloom_date_range_picker.dart';
import 'motion_kit/toggles_premium/premium_toggle.dart';
import 'motion_kit/pickers/liquid_date_picker.dart'
    hide Glass, GlassBox, PressScale;
import 'motion_kit/rating/rating.dart';
import 'motion_kit/scenes/chai.dart';
import 'motion_kit/shop/shop.dart';
import 'motion_kit/scenes/lotus.dart';
import 'motion_kit/scenes/tide.dart';


/// Motion Kit tab: the supplied Motion Kit project, category by
/// category, inside the Spring UI example shell. Widget code is the
/// original zip code; only this shell and the shared theme are new.
class MotionKitTab extends StatefulWidget {
  const MotionKitTab({
    super.key,
    required this.isDark,
    required this.onToggleTheme,
  });

  final bool isDark;
  final VoidCallback onToggleTheme;

  @override
  State<MotionKitTab> createState() => _MotionKitTabState();
}

class _Item {
  const _Item(this.name, this.child, {this.fullScreen});

  final String name;
  final Widget child;
  final Widget Function()? fullScreen;
}

final _categories = <String, List<_Item>>{
  'Buttons': const [
    _Item('Glass', GlassButton()),
    _Item('Liquid Glass', LiquidGlassButton()),
    _Item('Neumorphic', NeumorphicButton()),
    _Item('Brutalist', BrutalistButton()),
    _Item('Aurora Glow', AuroraButton()),
    _Item('Clay', ClayButton()),
    _Item('Tactile 3D', Tactile3dButton()),
    _Item('Morphing', MorphingButton()),
  ],
  'Micro': const [
    _Item('Text Field', FloatingField()),
    _Item('One-time Code', OtpBoxes()),
    _Item('Typing Dots', TypingDemo()),
    _Item('Checklist', CheckList()),
    _Item('Page Dots', PageDots()),
    _Item('Time Picker', TimeWheel()),
    _Item('Drag to Reorder', ReorderStack()),
    _Item('Filters', FilterCloud()),
    _Item('Press and Hold', PressHoldMenu()),
    _Item('Promo Code', PromoTicket()),
  ],
  'Navigation': const [
    _Item('Glass Lens Bar', GlassLensBar()),
    _Item('Hop Bar', HopBar()),
    _Item('Liquid Notch Bar', LiquidNotchBar()),
    _Item('Name Pill Bar', NamePillBar()),
    _Item('Liquid Tab Bar', LiquidTabBar()),
    _Item('Underline Tabs', UnderlineTabs()),
    _Item('Pill Tabs', PillTabs()),
    _Item('Elastic Tabs', ElasticTabs()),
    _Item('Expanding Tabs', ExpandingTabs()),
    _Item('Segmented Tabs', SegmentedTabs()),
    _Item('Icon Morph Tabs', IconMorphTabs()),
  ],
  'Toggles': const [
    _Item('Elastic Switch', ElasticSwitch()),
    _Item('Liquid Morph', LiquidMorph()),
    _Item('Day Night', DayNight()),
    _Item('Rocker 3 D', Rocker3D()),
    _Item('View Switch', ViewSwitch()),
    _Item('Lock Toggle', LockToggle()),
    _Item('Sound Toggle', SoundToggle()),
    _Item('Power Dial', PowerDial()),
  ],
  'Premium Toggles': const [
    _Item('Symbiote', SymbioteToggle()),
    _Item('Snow Globe', SnowGlobeToggle()),
    _Item('Mercury', MercuryToggle()),
    _Item('Dot Matrix', DotMatrixToggle()),
    _Item('Boulder Run', BoulderRunToggle()),
    _Item('Tide', TideToggle()),
    _Item('Neon Sign', NeonSignToggle()),
    _Item('Arc Reactor', ArcReactorToggle()),
    _Item('Origami', OrigamiToggle()),
    _Item('Eclipse', EclipseToggle()),
    _Item('Sleepy Blob', SleepyBlobToggle()),
  ],
  'Shop': const [
    _Item('Add to Cart', AddToCart()),
    _Item('Wishlist', WishlistButton()),
    _Item('Checkout', CheckoutButton()),
    _Item('Order Map', OrderMap()),
    _Item('Delivery Truck', DeliveryTruck()),
    _Item('Parcel Drop', ParcelDrop()),
    _Item('Discount Tag', DiscountTag()),
    _Item('Price Drop', PriceDrop()),
    _Item('Coupon Cut', CouponCut()),
    _Item('Payment', PayButton()),
    _Item('Returns', ReturnFlow()),
  ],
  'Health': const [
    _Item('Heart Monitor', HeartMonitor()),
    _Item('Pill Pop', PillPop()),
    _Item('DNA Spin', DnaSpin()),
    _Item('Syringe Fill', SyringeFill()),
    _Item('Thermometer', Thermometer()),
    _Item('Doctor Call', DoctorCall()),
    _Item('Centrifuge', Centrifuge()),
    _Item('Cross Build', CrossBuild()),
    _Item('Breathe Bloom', BreatheBloom()),
    _Item('Watch Ring', WatchRing()),
  ],
  'Ratings': const [
    _Item('Star Bounce', StarBounce()),
    _Item('Score Pill', ScorePill()),
    _Item('Mood Gauge', MoodGauge()),
    _Item('Score Fly', ScoreFly()),
    _Item('Rating Tags', RatingTags()),
    _Item('Score Wheel', ScoreWheel()),
  ],
  'Pickers': const [
    _Item('Tactile Stepper', TactileStepper()),
    _Item('Scroll Picker', ScrollPicker()),
    _Item('Quick Presets', QuickPresets()),
    _Item('Direct Entry', DirectEntry()),
    _Item('Stock Selector', StockSelector()),
    _Item('Case Unit', CaseUnit()),
    _Item('Bloom Date Range Picker', BloomDateRangePicker()),
    _Item('Liquid Date Picker', _OpenDatePicker()),
  ],
  'Cards': const [
    _Item('6 Live Widgets', AspectRatio(aspectRatio: 594 / 506, child: LiveWidgets())),
  ],
  'Scenes': [
    _Item('Cutting Chai', const SizedBox(), fullScreen: () => const ChaiTapri()),
    _Item('Tide', const SizedBox(), fullScreen: () => const TideScreen()),
    _Item('Kamal', const SizedBox(), fullScreen: () => const LotusScreen()),
  ],
};

class _MotionKitTabState extends State<MotionKitTab> {
  String _category = _categories.keys.first;
  bool _colourful = false;

  @override
  Widget build(BuildContext context) {
    final items = _categories[_category]!;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: _colourful
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFFF8A5B),
                  Color(0xFFB45CFF),
                  Color(0xFF2FB8E6),
                ],
              )
            : null,
      ),
      child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            MediaQuery.paddingOf(context).top + 24,
            20,
            4,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Motion Kit',
                      style:
                          TextStyle(fontSize: 34, fontWeight: FontWeight.w900),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Background',
                    icon: const Icon(Icons.wallpaper),
                    onPressed: () =>
                        setState(() => _colourful = !_colourful),
                  ),
                  IconButton(
                    tooltip: 'Theme',
                    icon: Icon(
                      widget.isDark ? Icons.dark_mode : Icons.light_mode,
                    ),
                    onPressed: widget.onToggleTheme,
                  ),
                ],
              ),
              Text(
                'Category by category, same theme and palette',
                style: TextStyle(
                  color: context.springSubInk,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            children: [
              for (final name in _categories.keys)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _CategoryChip(
                    label: name,
                    selected: name == _category,
                    onTap: () => setState(() => _category = name),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            key: ValueKey(_category),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
            itemCount: items.length,
            itemBuilder: (context, i) {
              final item = items[i];
              final open = item.fullScreen;
              if (open != null) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: GlassBox(
                    radius: 20,
                    child: ListTile(
                      title: Text(
                        item.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => Stack(
                            children: [
                              Positioned.fill(child: open()),
                              const SafeArea(
                                child: Material(
                                  color: Colors.transparent,
                                  child: BackButton(),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }
              return Padding(
                padding: const EdgeInsets.only(bottom: 26),
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        item.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Center(child: item.child),
                  ],
                ),
              );
            },
          ),
        ),
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = SpringPaletteScope.of(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? palette.primary
              : context.motion.card.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: context.motion.line),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : context.motion.ink,
          ),
        ),
      ),
    );
  }
}

class _OpenDatePicker extends StatefulWidget {
  const _OpenDatePicker();

  @override
  State<_OpenDatePicker> createState() => _OpenDatePickerState();
}

class _OpenDatePickerState extends State<_OpenDatePicker> {
  DateTime? _date;

  @override
  Widget build(BuildContext context) => FilledButton(
        onPressed: () async {
          final picked =
              await showLiquidDatePicker(context, initialDate: _date);
          if (picked != null && mounted) setState(() => _date = picked);
        },
        child: Text(
          _date == null
              ? 'Open calendar'
              : '${_date!.day}/${_date!.month}/${_date!.year}',
        ),
      );
}
