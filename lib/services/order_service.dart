import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/item.dart';
import '../models/shop_order.dart';
import '../models/user_profile.dart';
import '../utils/format.dart';
import 'email_service.dart';
import 'notification_service.dart';

class OrderException implements Exception {
  const OrderException(this.message);
  final String message;
}

/// Firestore access for orders (collection: orders).
class OrderService {
  OrderService._();
  static final OrderService instance = OrderService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<List<ShopOrder>> buyerOrders(String buyerId) => _db
      .collection('orders')
      .where('buyerId', isEqualTo: buyerId)
      .snapshots()
      .map(_toSortedList);

  Stream<List<ShopOrder>> sellerOrders(String sellerId) => _db
      .collection('orders')
      .where('sellerId', isEqualTo: sellerId)
      .snapshots()
      .map(_toSortedList);

  Stream<ShopOrder?> watchOrder(String orderId) => _db
      .collection('orders')
      .doc(orderId)
      .snapshots()
      .map((doc) => doc.exists ? ShopOrder.fromDoc(doc) : null);

  List<ShopOrder> _toSortedList(QuerySnapshot<Map<String, dynamic>> snap) {
    final now = DateTime.now();
    final list = snap.docs.map(ShopOrder.fromDoc).toList();
    list.sort((a, b) => (b.createdAt ?? now).compareTo(a.createdAt ?? now));
    return list;
  }

  Future<String?> _buyerEmail(UserProfile buyer) async {
    if (buyer.email.trim().isNotEmpty) return buyer.email.trim();
    try {
      final snap = await _db.collection('users').doc(buyer.uid).get();
      return snap.data()?['email'] as String?;
    } catch (_) {
      return null;
    }
  }

  Map<String, String> _orderEmailParams(ShopOrder o) {
    final items = o.lines
        .map((l) => '${l.name} (Size ${l.size}) — ${formatPrice(l.price)}')
        .join('\n');
    return {
      'order_number': o.shortId,
      'buyer_name': o.buyerName,
      'items': items,
      'subtotal': formatPrice(o.subtotal),
      'discount': o.discount > 0
          ? '- ${formatPrice(o.discount)} (${o.promoCode ?? ''})'
          : '',
      'delivery_fee': formatPrice(o.deliveryFee),
      'total': formatPrice(o.total),
      'payment': o.paymentLabel,
      'shipping_name': o.shipping.name,
      'shipping_phone': o.shipping.phone,
      'shipping_address': '${o.shipping.address}, ${o.shipping.city}',
      'seller_name': o.sellerName,
      'date': o.createdAt == null ? '' : formatDateTime(o.createdAt!),
    };
  }

  Future<void> _sendOrderEmail(ShopOrder o, String subject) async {
    try {
      final email = await _buyerEmail(
        UserProfile(
          uid: o.buyerId,
          name: o.buyerName,
          username: o.buyerUsername,
          email: '',
          role: 'buyer',
        ),
      );
      if (email == null || email.isEmpty) return;
      await EmailService.instance.send(
        to: email,
        subject: subject,
        params: _orderEmailParams(o),
      );
    } catch (_) {
      // Confirmation email is best-effort and must not fail the order flow.
    }
  }

  /// Places one order per seller and marks every purchased item as sold,
  /// atomically, so two buyers can never get the same one-of-a-kind item.
  Future<List<String>> placeOrder({
    required UserProfile buyer,
    required List<Item> items,
    required ShippingAddress shipping,
    Map<String, int> priceOverrides = const {},
    int discount = 0,
    String? promoCode,
    String paymentMethod = 'cod',
    String paymentStatus = 'due',
    String? paymentIntentId,
  }) async {
    if (items.isEmpty) throw const OrderException('Your cart is empty.');

    final bySeller = <String, List<Item>>{};
    for (final item in items) {
      bySeller.putIfAbsent(item.sellerId, () => <Item>[]).add(item);
    }

    final cartSubtotal = items.fold<int>(
      0,
      (s, i) => s + (priceOverrides[i.id] ?? i.effectivePrice),
    );
    final int cartDiscount = discount.clamp(0, cartSubtotal);
    final sellers = bySeller.entries.toList();
    int discountAssigned = 0;

    final orderIds = <String>[];
    final placed = <ShopOrder>[];
    await _db.runTransaction((tx) async {
      orderIds.clear();
      placed.clear();
      discountAssigned = 0;

      for (final item in items) {
        final snap = await tx.get(_db.collection('items').doc(item.id));
        final data = snap.data();
        if (data == null || data['status'] != 'active') {
          throw OrderException('"${item.name}" is no longer available.');
        }
        if (data['sellerId'] == buyer.uid) {
          throw const OrderException('You cannot buy your own item.');
        }
      }

      for (var index = 0; index < sellers.length; index++) {
        final entry = sellers[index];
        final sellerItems = entry.value;
        final first = sellerItems.first;
        final subtotal = sellerItems.fold<int>(
          0,
          (s, i) => s + (priceOverrides[i.id] ?? i.effectivePrice),
        );
        // The cart discount is split across sellers proportionally; the
        // rounding remainder goes to the last seller so the sum always
        // matches what the buyer paid.
        final int groupDiscount;
        if (cartDiscount == 0) {
          groupDiscount = 0;
        } else if (index == sellers.length - 1) {
          groupDiscount = (cartDiscount - discountAssigned).clamp(0, subtotal);
        } else {
          groupDiscount =
              (subtotal * cartDiscount / cartSubtotal).round().clamp(0, subtotal);
        }
        discountAssigned += groupDiscount;
        final String? groupPromo = groupDiscount > 0 ? promoCode : null;

        final orderRef = _db.collection('orders').doc();
        final lines = sellerItems
            .map(
              (i) => OrderLine(
                itemId: i.id,
                name: i.name,
                brand: i.brand,
                size: i.size,
                price: priceOverrides[i.id] ?? i.effectivePrice,
              ),
            )
            .toList();

        tx.set(orderRef, {
          'buyerId': buyer.uid,
          'buyerName': buyer.name,
          'buyerUsername': buyer.username,
          'sellerId': entry.key,
          'sellerName': first.sellerName,
          'sellerUsername': first.sellerUsername,
          'lines': lines.map((l) => l.toMap()).toList(),
          'subtotal': subtotal,
          'deliveryFee': kDeliveryFee,
          'discount': groupDiscount,
          'promoCode': ?groupPromo,
          'status': 'pending',
          'shipping': shipping.toMap(),
          'paymentMethod': paymentMethod,
          'paymentStatus': paymentStatus,
          'paymentIntentId': ?paymentIntentId,
          'createdAt': FieldValue.serverTimestamp(),
        });
        orderIds.add(orderRef.id);
        placed.add(
          ShopOrder(
            id: orderRef.id,
            buyerId: buyer.uid,
            buyerName: buyer.name,
            buyerUsername: buyer.username,
            sellerId: entry.key,
            sellerName: first.sellerName,
            sellerUsername: first.sellerUsername,
            lines: lines,
            subtotal: subtotal,
            deliveryFee: kDeliveryFee,
            discount: groupDiscount,
            promoCode: groupPromo,
            status: 'pending',
            shipping: shipping,
            paymentMethod: paymentMethod,
            paymentStatus: paymentStatus,
            paymentIntentId: paymentIntentId,
            createdAt: DateTime.now(),
          ),
        );

        for (final i in sellerItems) {
          tx.update(_db.collection('items').doc(i.id), {'status': 'sold'});
        }
      }
    });

    for (final order in placed) {
      await NotificationService.instance.push(
        userId: order.sellerId,
        type: 'order',
        title: 'New order received',
        body: 'Order #${order.shortId} · ${formatPrice(order.total)}',
        orderId: order.id,
      );
      await NotificationService.instance.push(
        userId: order.buyerId,
        type: 'order',
        title: 'Order placed',
        body:
            'Order #${order.shortId} · ${formatPrice(order.total)} · ${order.paymentLabel.toLowerCase()}',
        orderId: order.id,
      );
      unawaited(
        _sendOrderEmail(order, 'ThriftMate order #${order.shortId} placed'),
      );
    }
    return orderIds;
  }

  /// Seller moves an order forward: pending -> shipped -> delivered.
  /// The current status is re-checked inside a transaction so a stale tap
  /// (or a concurrent cancel/return) can never skip or overwrite a state.
  Future<void> updateStatus(String orderId, String status) async {
    await _db.runTransaction((tx) async {
      final ref = _db.collection('orders').doc(orderId);
      final snap = await tx.get(ref);
      if (!snap.exists) throw const OrderException('Order not found.');
      final order = ShopOrder.fromDoc(snap);
      final allowed = (order.isPending && status == 'shipped') ||
          (order.status == 'shipped' && status == 'delivered');
      if (!allowed) {
        throw const OrderException(
          'This order can no longer be updated. It may have been cancelled or returned.',
        );
      }
      tx.update(ref, {
        'status': status,
        if (status == 'shipped') 'shippedAt': FieldValue.serverTimestamp(),
        if (status == 'delivered') 'deliveredAt': FieldValue.serverTimestamp(),
      });
    });

    if (status != 'shipped' && status != 'delivered') return;
    try {
      final snap = await _db.collection('orders').doc(orderId).get();
      if (!snap.exists) return;
      final order = ShopOrder.fromDoc(snap);
      await NotificationService.instance.push(
        userId: order.buyerId,
        type: 'order',
        title: status == 'shipped'
            ? 'Your order is on the way'
            : 'Order delivered',
        body: status == 'shipped'
            ? 'Order #${order.shortId} was marked as shipped by ${order.sellerName}.'
            : 'Order #${order.shortId} arrived · ${order.itemsSummary}. Rate the seller when you get a chance.',
        orderId: order.id,
      );
      if (status == 'delivered') {
        unawaited(
          _sendOrderEmail(
            order,
            'ThriftMate order #${order.shortId} delivered',
          ),
        );
      }
    } catch (_) {
      // The status is already saved; notification/email is best-effort.
    }
  }

  /// Buyer cancels a pending order. Only the seller can edit their items, so
  /// they stay sold and the seller is asked to use Relist in My Listings.
  Future<void> cancelOrder(String orderId, String buyerId) async {
    late ShopOrder order;
    await _db.runTransaction((tx) async {
      final ref = _db.collection('orders').doc(orderId);
      final snap = await tx.get(ref);
      if (!snap.exists) throw const OrderException('Order not found.');
      order = ShopOrder.fromDoc(snap);
      if (order.buyerId != buyerId) {
        throw const OrderException('Only the buyer can cancel this order.');
      }
      if (!order.isPending) {
        throw const OrderException(
          'This order can no longer be cancelled. Ask the seller for a return after delivery.',
        );
      }
      tx.update(ref, {
        'status': 'cancelled',
        'cancelledAt': FieldValue.serverTimestamp(),
      });
    });

    await NotificationService.instance.push(
      userId: order.sellerId,
      type: 'order',
      title: 'Order cancelled',
      body:
          'Order #${order.shortId} was cancelled by ${order.buyerName} · ${order.itemsSummary}. Relist the items from My Listings.',
      orderId: order.id,
    );
  }

  /// Buyer requests a return within 3 days of delivery, with a reason.
  Future<void> requestReturn(
    String orderId,
    String buyerId,
    String reason,
  ) async {
    if (reason.trim().isEmpty) {
      throw const OrderException(
        'Please tell the seller why you are returning this order.',
      );
    }
    late ShopOrder order;
    await _db.runTransaction((tx) async {
      final ref = _db.collection('orders').doc(orderId);
      final snap = await tx.get(ref);
      if (!snap.exists) throw const OrderException('Order not found.');
      order = ShopOrder.fromDoc(snap);
      if (order.buyerId != buyerId) {
        throw const OrderException('Only the buyer can request a return.');
      }
      if (!order.isDelivered) {
        throw const OrderException(
          'You can only return an order after it has been delivered.',
        );
      }
      if (!order.canRequestReturn) {
        throw const OrderException(
          'The 3-day return window for this order has passed.',
        );
      }
      tx.update(ref, {
        'status': 'return_requested',
        'returnReason': reason.trim(),
        'returnRequestedAt': FieldValue.serverTimestamp(),
      });
    });

    await NotificationService.instance.push(
      userId: order.sellerId,
      type: 'order',
      title: 'Return requested',
      body:
          'Order #${order.shortId} · ${order.itemsSummary} · ${reason.trim()}',
      orderId: order.id,
    );
  }

  /// Seller confirms the returned items arrived; they go back on sale.
  Future<void> completeReturn(String orderId, String sellerId) async {
    late ShopOrder order;
    await _db.runTransaction((tx) async {
      final ref = _db.collection('orders').doc(orderId);
      final snap = await tx.get(ref);
      if (!snap.exists) throw const OrderException('Order not found.');
      order = ShopOrder.fromDoc(snap);
      if (order.sellerId != sellerId) {
        throw const OrderException('Only the seller can confirm this return.');
      }
      if (!order.isReturnRequested) {
        throw const OrderException('This order has no pending return.');
      }
      tx.update(ref, {
        'status': 'returned',
        'returnedAt': FieldValue.serverTimestamp(),
      });
      for (final line in order.lines) {
        tx.update(_db.collection('items').doc(line.itemId), {
          'status': 'active',
        });
      }
    });

    await NotificationService.instance.push(
      userId: order.buyerId,
      type: 'order',
      title: 'Return completed',
      body:
          'The seller received the return for order #${order.shortId} · ${order.itemsSummary}',
      orderId: order.id,
    );
  }
}
