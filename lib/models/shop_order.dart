import 'package:cloud_firestore/cloud_firestore.dart';

import 'item.dart';

/// Flat delivery charge, applied once per seller in an order.
const int kDeliveryFee = 200;

int deliveryFeeFor(Iterable<Item> items) =>
    items.map((i) => i.sellerId).toSet().length * kDeliveryFee;

/// One item inside an order (a snapshot, so the order stays correct even
/// if the listing is edited later).
class OrderLine {
  const OrderLine({
    required this.itemId,
    required this.name,
    required this.brand,
    required this.size,
    required this.price,
  });

  final String itemId;
  final String name;
  final String brand;
  final String size;
  final int price;

  Map<String, dynamic> toMap() => {
    'itemId': itemId,
    'name': name,
    'brand': brand,
    'size': size,
    'price': price,
  };

  factory OrderLine.fromMap(Map<String, dynamic> m) => OrderLine(
    itemId: (m['itemId'] ?? '') as String,
    name: (m['name'] ?? '') as String,
    brand: (m['brand'] ?? '') as String,
    size: (m['size'] ?? '') as String,
    price: ((m['price'] ?? 0) as num).toInt(),
  );
}

class ShippingAddress {
  const ShippingAddress({
    required this.name,
    required this.phone,
    required this.city,
    required this.address,
  });

  final String name;
  final String phone;
  final String city;
  final String address;

  Map<String, dynamic> toMap() => {
    'name': name,
    'phone': phone,
    'city': city,
    'address': address,
  };

  factory ShippingAddress.fromMap(Map<String, dynamic> m) => ShippingAddress(
    name: (m['name'] ?? '') as String,
    phone: (m['phone'] ?? '') as String,
    city: (m['city'] ?? '') as String,
    address: (m['address'] ?? '') as String,
  );
}

/// An order from one buyer to one seller: orders/{orderId}.
class ShopOrder {
  const ShopOrder({
    required this.id,
    required this.buyerId,
    required this.buyerName,
    this.buyerUsername = '',
    required this.sellerId,
    required this.sellerName,
    required this.sellerUsername,
    required this.lines,
    required this.subtotal,
    required this.deliveryFee,
    required this.status,
    required this.shipping,
    this.discount = 0,
    this.promoCode,
    this.paymentMethod = 'cod',
    this.paymentStatus = 'due',
    this.paymentIntentId,
    this.createdAt,
    this.shippedAt,
    this.deliveredAt,
    this.cancelledAt,
    this.returnRequestedAt,
    this.returnReason = '',
    this.returnedAt,
  });

  final String id;
  final String buyerId;
  final String buyerName;
  final String buyerUsername;
  final String sellerId;
  final String sellerName;
  final String sellerUsername;
  final List<OrderLine> lines;
  final int subtotal;
  final int deliveryFee;
  /// Promo discount already applied to this order (funded by the platform).
  final int discount;
  final String? promoCode;
  // pending, shipped, delivered, cancelled, return_requested, returned
  final String status;
  final ShippingAddress shipping;
  final String paymentMethod; // cod, card
  final String paymentStatus; // due, paid
  final String? paymentIntentId;
  final DateTime? createdAt;
  final DateTime? shippedAt;
  final DateTime? deliveredAt;
  final DateTime? cancelledAt;
  final DateTime? returnRequestedAt;
  final String returnReason;
  final DateTime? returnedAt;

  bool get isCancelled => status == 'cancelled';
  bool get isReturnRequested => status == 'return_requested';
  bool get isReturned => status == 'returned';
  bool get isDelivered => status == 'delivered';
  bool get isPending => status == 'pending';

  bool get canCancel => isPending;

  bool get canRequestReturn {
    if (!isDelivered) return false;
    final delivered = deliveredAt;
    if (delivered == null) return false;
    final age = DateTime.now().difference(delivered.toLocal());
    return age >= Duration.zero && age <= const Duration(days: 3);
  }

  bool get paidByCard => paymentMethod == 'card';

  String get paymentLabel => paidByCard ? 'Paid by card' : 'Cash on delivery';

  int get total {
    final t = subtotal - discount + deliveryFee;
    return t < 0 ? 0 : t;
  }
  // The promo is funded by the platform: seller earnings stay based on the
  // subtotal, so sellers never lose money on a discount.
  int get platformFee => (subtotal * kPlatformFeeRate).round();
  int get sellerEarnings => subtotal - platformFee;
  String get shortId =>
      id.length <= 6 ? id.toUpperCase() : id.substring(0, 6).toUpperCase();

  String get itemsSummary {
    if (lines.isEmpty) return '';
    final first = lines.first.name;
    return lines.length == 1 ? first : '$first +${lines.length - 1} more';
  }

  static DateTime? _date(dynamic v) => v is Timestamp ? v.toDate() : null;

  factory ShopOrder.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? <String, dynamic>{};
    final rawLines = (d['lines'] as List?) ?? const [];
    return ShopOrder(
      id: doc.id,
      buyerId: (d['buyerId'] ?? '') as String,
      buyerName: (d['buyerName'] ?? '') as String,
      buyerUsername: (d['buyerUsername'] ?? '') as String,
      sellerId: (d['sellerId'] ?? '') as String,
      sellerName: (d['sellerName'] ?? '') as String,
      sellerUsername: (d['sellerUsername'] ?? '') as String,
      lines: rawLines
          .map((e) => OrderLine.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList(),
      subtotal: ((d['subtotal'] ?? 0) as num).toInt(),
      deliveryFee: ((d['deliveryFee'] ?? 0) as num).toInt(),
      discount: ((d['discount'] ?? 0) as num).toInt(),
      promoCode: d['promoCode'] as String?,
      status: (d['status'] ?? 'pending') as String,
      shipping: ShippingAddress.fromMap(
        Map<String, dynamic>.from((d['shipping'] ?? const {}) as Map),
      ),
      paymentMethod: (d['paymentMethod'] ?? 'cod') as String,
      paymentStatus: (d['paymentStatus'] ?? 'due') as String,
      paymentIntentId: d['paymentIntentId'] as String?,
      createdAt: _date(d['createdAt']),
      shippedAt: _date(d['shippedAt']),
      deliveredAt: _date(d['deliveredAt']),
      cancelledAt: _date(d['cancelledAt']),
      returnRequestedAt: _date(d['returnRequestedAt']),
      returnReason: (d['returnReason'] ?? '') as String,
      returnedAt: _date(d['returnedAt']),
    );
  }
}
