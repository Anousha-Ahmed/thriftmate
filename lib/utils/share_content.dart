import 'package:flutter/foundation.dart' show kIsWeb;

import '../config/app_config.dart';
import '../models/item.dart';
import 'format.dart';

/// Public link that opens this listing in the web app (`.../?item=<id>`).
/// On the browser build the current origin is used; elsewhere the hosted
/// address is the fallback.
String itemShareLink(String itemId) {
  final Uri base = Uri.base;
  final bool liveWeb =
      kIsWeb && base.host.isNotEmpty && base.scheme.startsWith('http');
  final String origin = liveWeb ? base.origin : AppConfig.publicBaseUrl;
  return Uri.parse('$origin/')
      .replace(queryParameters: {'item': itemId})
      .toString();
}

String itemShareMessage(Item item) {
  final price = formatPrice(item.effectivePrice);
  final seller = item.sellerUsername.isEmpty
      ? item.sellerName
      : '@${item.sellerUsername}';
  return 'Check out "${item.name}" on ThriftMate — $price, size ${item.size}, '
      'sold by $seller. ThriftMate pe ye item dekho!\n'
      '${itemShareLink(item.id)}';
}
