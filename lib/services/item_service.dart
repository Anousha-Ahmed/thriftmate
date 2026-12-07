import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/item.dart';
import '../models/user_profile.dart';

class ItemException implements Exception {
  const ItemException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// All Firestore access for listings (collection: items).
///
/// Queries use a single filter and sort on the device, so no composite
/// Firestore index is needed.
class ItemService {
  ItemService._();
  static final ItemService instance = ItemService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _items =>
      _db.collection('items');

  /// Every item that is still for sale (shown to buyers), newest first.
  Stream<List<Item>> activeItems() => _items
      .where('status', isEqualTo: 'active')
      .snapshots()
      .map(_toSortedList);

  /// One seller's items (active and sold), newest first.
  Stream<List<Item>> sellerItems(String sellerId) => _items
      .where('sellerId', isEqualTo: sellerId)
      .snapshots()
      .map(_toSortedList);

  /// A single listing (used when honouring an accepted offer at checkout).
  Future<Item?> getItem(String id) async {
    final doc = await _items.doc(id).get();
    return doc.exists ? Item.fromDoc(doc) : null;
  }

  List<Item> _toSortedList(QuerySnapshot<Map<String, dynamic>> snap) {
    final now = DateTime.now();
    final list = snap.docs.map(Item.fromDoc).toList();
    list.sort((a, b) => (b.createdAt ?? now).compareTo(a.createdAt ?? now));
    return list;
  }

  Future<void> addItem({
    required UserProfile seller,
    required String name,
    required String category,
    required String brand,
    required String size,
    required String condition,
    required int price,
    int? salePrice,
    required String description,
    required List<String> images,
  }) async {
    await _items.add({
      'sellerId': seller.uid,
      'sellerName': seller.name,
      'sellerUsername': seller.username,
      'name': name.trim(),
      'category': category,
      'brand': brand.trim(),
      'size': size,
      'condition': condition,
      'price': price,
      'salePrice': salePrice,
      'description': description.trim(),
      'images': images,
      'status': 'active',
      'views': 0,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateItem(
    String id, {
    required String name,
    required String category,
    required String brand,
    required String size,
    required String condition,
    required int price,
    int? salePrice,
    required String description,
    required List<String> images,
  }) async {
    await _items.doc(id).update({
      'name': name.trim(),
      'category': category,
      'brand': brand.trim(),
      'size': size,
      'condition': condition,
      'price': price,
      'salePrice': salePrice,
      'description': description.trim(),
      'images': images,
    });
  }

  Future<void> markSold(String id) => _items.doc(id).update({'status': 'sold'});

  /// True when [itemId] appears in an order that is still in flight
  /// (pending, shipped or awaiting a return pickup).
  Future<bool> _inOpenOrder(String itemId, Object? sellerId) async {
    if (sellerId is! String || sellerId.isEmpty) return false;
    final snap = await _db
        .collection('orders')
        .where('sellerId', isEqualTo: sellerId)
        .get();
    return snap.docs.any((doc) {
      final data = doc.data();
      final status = data['status'];
      if (status != 'pending' &&
          status != 'shipped' &&
          status != 'return_requested') {
        return false;
      }
      final lines = (data['lines'] as List?) ?? const [];
      return lines.any((l) => l is Map && l['itemId'] == itemId);
    });
  }

  Future<void> relist(String id) async {
    final doc = await _items.doc(id).get();
    if (await _inOpenOrder(id, doc.data()?['sellerId'])) {
      throw const ItemException(
        'This item is part of an open order. Relist it only after the order is cancelled or returned.',
      );
    }
    await _items.doc(id).update({'status': 'active'});
  }

  /// Counts a view when a buyer opens an item.
  Future<void> incrementViews(String id) =>
      _items.doc(id).update({'views': FieldValue.increment(1)});

  Future<void> deleteItem(String id) async {
    final doc = await _items.doc(id).get();
    if (await _inOpenOrder(id, doc.data()?['sellerId'])) {
      throw const ItemException(
        'This item is part of an open order and cannot be deleted.',
      );
    }
    await _items.doc(id).delete();
  }
}
