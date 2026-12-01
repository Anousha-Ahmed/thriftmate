import '../models/item.dart';
import 'format.dart';

String itemShareMessage(Item item) {
  final price = formatPrice(item.price);
  final seller = item.sellerUsername.isEmpty
      ? item.sellerName
      : '@${item.sellerUsername}';
  return 'Check out "${item.name}" on ThriftMate — $price, size ${item.size}, '
      'sold by $seller. ThriftMate pe ye item dekho!';
}
