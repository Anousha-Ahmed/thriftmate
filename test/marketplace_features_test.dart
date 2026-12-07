import 'package:flutter_test/flutter_test.dart';
import 'package:thriftmate/models/item.dart';
import 'package:thriftmate/models/shop_order.dart';
import 'package:thriftmate/utils/analytics.dart';
import 'package:thriftmate/utils/promo.dart';
import 'package:thriftmate/utils/share_content.dart';
import 'package:thriftmate/utils/trust.dart';

ShopOrder _order({
  String id = 'order1',
  String status = 'pending',
  DateTime? createdAt,
  DateTime? deliveredAt,
  int subtotal = 1000,
}) {
  return ShopOrder(
    id: id,
    buyerId: 'buyer1',
    buyerName: 'Buyer One',
    sellerId: 'seller1',
    sellerName: 'Seller One',
    sellerUsername: 'sellerone',
    lines: const [
      OrderLine(
        itemId: 'item1',
        name: 'Denim Jacket',
        brand: 'Levis',
        size: 'M',
        price: 1000,
      ),
    ],
    subtotal: subtotal,
    deliveryFee: kDeliveryFee,
    status: status,
    shipping: const ShippingAddress(
      name: 'Buyer One',
      phone: '03001234567',
      city: 'Lahore',
      address: '12 Mall Road',
    ),
    createdAt: createdAt,
    deliveredAt: deliveredAt,
  );
}

Item _item() => Item(
  id: 'item1',
  sellerId: 'seller1',
  sellerName: 'Seller One',
  sellerUsername: 'sellerone',
  name: 'Denim Jacket',
  category: 'Outerwear',
  brand: 'Levis',
  size: 'M',
  condition: 'Like New',
  price: 1200,
  description: '',
  images: const [],
  status: 'active',
  views: 10,
);

void main() {
  group('Trusted Seller badge', () {
    test('needs a 4.0+ rating and at least 3 delivered orders', () {
      expect(isTrustedSeller(4.5, 5), isTrue);
      expect(isTrustedSeller(4.0, 3), isTrue);
      expect(isTrustedSeller(3.9, 10), isFalse);
      expect(isTrustedSeller(5.0, 2), isFalse);
      expect(isTrustedSeller(0, 0), isFalse);
    });
  });

  group('item share message', () {
    test('includes name, price, size and seller handle', () {
      final message = itemShareMessage(_item());
      expect(message, contains('"Denim Jacket"'));
      expect(message, contains('Rs. 1,200'));
      expect(message, contains('size M'));
      expect(message, contains('@sellerone'));
    });
  });

  group('order cancel and return rules', () {
    test('only a pending order can be cancelled', () {
      expect(_order(status: 'pending').canCancel, isTrue);
      expect(_order(status: 'shipped').canCancel, isFalse);
      expect(_order(status: 'delivered').canCancel, isFalse);
      expect(_order(status: 'cancelled').canCancel, isFalse);
    });

    test('a delivered order can be returned within 3 days only', () {
      final now = DateTime.now();
      final fresh = _order(
        status: 'delivered',
        deliveredAt: now.subtract(const Duration(days: 2)),
      );
      final late = _order(
        status: 'delivered',
        deliveredAt: now.subtract(const Duration(days: 4)),
      );
      expect(fresh.canRequestReturn, isTrue);
      expect(late.canRequestReturn, isFalse);
      expect(_order(status: 'shipped').canRequestReturn, isFalse);
      expect(_order(status: 'return_requested').canRequestReturn, isFalse);
    });

    test('status helpers recognise the new states', () {
      expect(_order(status: 'cancelled').isCancelled, isTrue);
      expect(_order(status: 'return_requested').isReturnRequested, isTrue);
      expect(_order(status: 'returned').isReturned, isTrue);
      expect(_order(status: 'delivered').isDelivered, isTrue);
    });
  });

  group('THRIFTMATE10 promo', () {
    test('is valid regardless of case and surrounding spaces', () {
      expect(isPromoCodeValid('THRIFTMATE10'), isTrue);
      expect(isPromoCodeValid(' thriftmate10 '), isTrue);
      expect(isPromoCodeValid('THRIFT10'), isFalse);
      expect(isPromoCodeValid(''), isFalse);
    });

    test('takes exactly 10% off the subtotal', () {
      expect(promoDiscountFor(2500), 250);
      expect(promoDiscountFor(1999), 200);
      expect(promoDiscountFor(0), 0);
    });

    test('discounted order total keeps delivery on top', () {
      final order = ShopOrder(
        id: 'o1',
        buyerId: 'buyer1',
        buyerName: 'Buyer One',
        sellerId: 'seller1',
        sellerName: 'Seller One',
        sellerUsername: 'sellerone',
        lines: const [
          OrderLine(
            itemId: 'item1',
            name: 'Denim Jacket',
            brand: 'Levis',
            size: 'M',
            price: 2500,
          ),
        ],
        subtotal: 2500,
        deliveryFee: kDeliveryFee,
        discount: 250,
        promoCode: kPromoCode,
        status: 'pending',
        shipping: const ShippingAddress(
          name: 'Buyer One',
          phone: '03001234567',
          city: 'Lahore',
          address: '12 Mall Road',
        ),
      );
      expect(order.total, 2500 - 250 + kDeliveryFee);
      // The platform funds the promo, so seller earnings ignore it.
      expect(order.sellerEarnings, order.subtotal - order.platformFee);
    });
  });

  group('seller analytics', () {
    test('cancelled orders do not count as sales', () {
      final now = DateTime.now();
      final orders = [
        _order(id: 'a', createdAt: now, subtotal: 1000),
        _order(id: 'b', status: 'cancelled', createdAt: now, subtotal: 2000),
        _order(id: 'c', status: 'delivered', createdAt: now, subtotal: 500),
      ];
      final today = last7DaysSales(orders, now: now).last;
      expect(today.orders, 2);
      expect(today.revenue, 1500);
    });
  });
}
