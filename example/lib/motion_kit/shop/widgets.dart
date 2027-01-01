// AA FILE tools/gen.py BANAVE CHE.
part of 'shop.dart';

class AddToCart extends StatefulWidget {
  const AddToCart({
    super.key,
    this.title = 'Studio Buds',
    this.price = '₹1,299',
    this.onDone,
    this.width = 300,
  });

  final String title;
  final String price;
  final VoidCallback? onDone;
  final double width;

  @override
  State<AddToCart> createState() => _AddToCartState();
}

class _AddToCartState extends State<AddToCart> {
  late final _ShopSim _sim = _ShopSim('cart', 1.6, false);

  @override
  Widget build(BuildContext context) {
    _sim.a.t1 = widget.title;
    _sim.a.t2 = widget.price;
    _sim.onDone = widget.onDone;
    return SizedBox(
      width: widget.width,
      height: widget.width * 220 / 300,
      child: FittedBox(
        child: MicroCanvas(
            sim: _sim, size: const Size(300, 220), label: 'AddToCart'),
      ),
    );
  }
}

class WishlistButton extends StatefulWidget {
  const WishlistButton({
    super.key,
    this.item = 'Linen overshirt',
    this.count = 128,
    this.saved = false,
    this.onChanged,
    this.width = 300,
  });

  final String item;
  final int count;
  final bool saved;
  final ValueChanged<bool>? onChanged;
  final double width;

  @override
  State<WishlistButton> createState() => _WishlistButtonState();
}

class _WishlistButtonState extends State<WishlistButton> {
  late final _ShopSim _sim = _ShopSim('wishlist', 1.4, widget.saved);

  @override
  Widget build(BuildContext context) {
    _sim.a.t1 = widget.item;
    _sim.a.val = widget.count;
    _sim.onChanged = widget.onChanged;
    return SizedBox(
      width: widget.width,
      height: widget.width * 220 / 300,
      child: FittedBox(
        child: MicroCanvas(
            sim: _sim, size: const Size(300, 220), label: 'Wishlist'),
      ),
    );
  }
}

class CheckoutButton extends StatefulWidget {
  const CheckoutButton({
    super.key,
    this.onDone,
    this.width = 300,
  });

  final VoidCallback? onDone;
  final double width;

  @override
  State<CheckoutButton> createState() => _CheckoutButtonState();
}

class _CheckoutButtonState extends State<CheckoutButton> {
  late final _ShopSim _sim = _ShopSim('checkout', 3.0, false);

  @override
  Widget build(BuildContext context) {
    _sim.onDone = widget.onDone;
    return SizedBox(
      width: widget.width,
      height: widget.width * 220 / 300,
      child: FittedBox(
        child: MicroCanvas(
            sim: _sim, size: const Size(300, 220), label: 'Checkout'),
      ),
    );
  }
}

class OrderMap extends StatefulWidget {
  const OrderMap({
    super.key,
    this.progress,
    this.onDone,
    this.width = 300,
  });

  final double? progress;
  final VoidCallback? onDone;
  final double width;

  @override
  State<OrderMap> createState() => _OrderMapState();
}

class _OrderMapState extends State<OrderMap> {
  late final _ShopSim _sim = _ShopSim('ordermap', 4.2, true);

  @override
  Widget build(BuildContext context) {
    _sim.progress = widget.progress;
    _sim.onDone = widget.onDone;
    return SizedBox(
      width: widget.width,
      height: widget.width * 220 / 300,
      child: FittedBox(
        child: MicroCanvas(
            sim: _sim, size: const Size(300, 220), label: 'OrderMap'),
      ),
    );
  }
}

class DeliveryTruck extends StatefulWidget {
  const DeliveryTruck({
    super.key,
    this.title = 'Out for delivery',
    this.subtitle = 'Arriving today',
    this.onDone,
    this.width = 300,
  });

  final String title;
  final String subtitle;
  final VoidCallback? onDone;
  final double width;

  @override
  State<DeliveryTruck> createState() => _DeliveryTruckState();
}

class _DeliveryTruckState extends State<DeliveryTruck> {
  late final _ShopSim _sim = _ShopSim('truck', 2.0, true);

  @override
  Widget build(BuildContext context) {
    _sim.a.t1 = widget.title;
    _sim.a.t2 = widget.subtitle;
    _sim.onDone = widget.onDone;
    return SizedBox(
      width: widget.width,
      height: widget.width * 220 / 300,
      child: FittedBox(
        child: MicroCanvas(
            sim: _sim, size: const Size(300, 220), label: 'DeliveryTruck'),
      ),
    );
  }
}

class ParcelDrop extends StatefulWidget {
  const ParcelDrop({
    super.key,
    this.subtitle = 'Left at your door',
    this.onDone,
    this.width = 300,
  });

  final String subtitle;
  final VoidCallback? onDone;
  final double width;

  @override
  State<ParcelDrop> createState() => _ParcelDropState();
}

class _ParcelDropState extends State<ParcelDrop> {
  late final _ShopSim _sim = _ShopSim('parcel', 3.4, true);

  @override
  Widget build(BuildContext context) {
    _sim.a.t1 = widget.subtitle;
    _sim.onDone = widget.onDone;
    return SizedBox(
      width: widget.width,
      height: widget.width * 220 / 300,
      child: FittedBox(
        child: MicroCanvas(
            sim: _sim, size: const Size(300, 220), label: 'ParcelDrop'),
      ),
    );
  }
}

class DiscountTag extends StatefulWidget {
  const DiscountTag({
    super.key,
    this.onDone,
    this.width = 300,
  });

  final VoidCallback? onDone;
  final double width;

  @override
  State<DiscountTag> createState() => _DiscountTagState();
}

class _DiscountTagState extends State<DiscountTag> {
  late final _ShopSim _sim = _ShopSim('tag', 2.2, false);

  @override
  Widget build(BuildContext context) {
    _sim.onDone = widget.onDone;
    return SizedBox(
      width: widget.width,
      height: widget.width * 220 / 300,
      child: FittedBox(
        child: MicroCanvas(
            sim: _sim, size: const Size(300, 220), label: 'DiscountTag'),
      ),
    );
  }
}

class PriceDrop extends StatefulWidget {
  const PriceDrop({
    super.key,
    this.title = 'Smart Watch S2',
    this.oldPrice = 2499,
    this.newPrice = 1999,
    this.onDone,
    this.width = 300,
  });

  final String title;
  final int oldPrice;
  final int newPrice;
  final VoidCallback? onDone;
  final double width;

  @override
  State<PriceDrop> createState() => _PriceDropState();
}

class _PriceDropState extends State<PriceDrop> {
  late final _ShopSim _sim = _ShopSim('price', 2.4, false);

  @override
  Widget build(BuildContext context) {
    _sim.a.t1 = widget.title;
    _sim.a.old = widget.oldPrice;
    _sim.a.val = widget.newPrice;
    _sim.onDone = widget.onDone;
    return SizedBox(
      width: widget.width,
      height: widget.width * 220 / 300,
      child: FittedBox(
        child: MicroCanvas(
            sim: _sim, size: const Size(300, 220), label: 'PriceDrop'),
      ),
    );
  }
}

class CouponCut extends StatefulWidget {
  const CouponCut({
    super.key,
    this.offer = '20%',
    this.code = 'SAVE20',
    this.saved = 'You saved ₹240',
    this.onDone,
    this.width = 300,
  });

  final String offer;
  final String code;
  final String saved;
  final VoidCallback? onDone;
  final double width;

  @override
  State<CouponCut> createState() => _CouponCutState();
}

class _CouponCutState extends State<CouponCut> {
  late final _ShopSim _sim = _ShopSim('coupon', 2.6, false);

  @override
  Widget build(BuildContext context) {
    _sim.a.t1 = widget.offer;
    _sim.a.t2 = widget.code;
    _sim.a.t3 = widget.saved;
    _sim.onDone = widget.onDone;
    return SizedBox(
      width: widget.width,
      height: widget.width * 220 / 300,
      child: FittedBox(
        child: MicroCanvas(
            sim: _sim, size: const Size(300, 220), label: 'CouponCut'),
      ),
    );
  }
}

class PayButton extends StatefulWidget {
  const PayButton({
    super.key,
    this.amount = 1299,
    this.method = 'UPI',
    this.onDone,
    this.width = 300,
  });

  final int amount;
  final String method;
  final VoidCallback? onDone;
  final double width;

  @override
  State<PayButton> createState() => _PayButtonState();
}

class _PayButtonState extends State<PayButton> {
  late final _ShopSim _sim = _ShopSim('pay', 3.4, false);

  @override
  Widget build(BuildContext context) {
    _sim.a.val = widget.amount;
    _sim.a.t1 = widget.method;
    _sim.onDone = widget.onDone;
    return SizedBox(
      width: widget.width,
      height: widget.width * 220 / 300,
      child: FittedBox(
        child: MicroCanvas(
            sim: _sim, size: const Size(300, 220), label: 'Pay'),
      ),
    );
  }
}

class ReturnFlow extends StatefulWidget {
  const ReturnFlow({
    super.key,
    this.refund = 499,
    this.onDone,
    this.width = 300,
  });

  final int refund;
  final VoidCallback? onDone;
  final double width;

  @override
  State<ReturnFlow> createState() => _ReturnFlowState();
}

class _ReturnFlowState extends State<ReturnFlow> {
  late final _ShopSim _sim = _ShopSim('returns', 3.6, false);

  @override
  Widget build(BuildContext context) {
    _sim.a.val = widget.refund;
    _sim.onDone = widget.onDone;
    return SizedBox(
      width: widget.width,
      height: widget.width * 220 / 300,
      child: FittedBox(
        child: MicroCanvas(
            sim: _sim, size: const Size(300, 220), label: 'ReturnFlow'),
      ),
    );
  }
}
