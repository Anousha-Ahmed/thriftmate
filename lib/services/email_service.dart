import 'dart:convert';

import 'package:http/http.dart' as http;

class EmailService {
  EmailService._();
  static final EmailService instance = EmailService._();

  static const String _serviceId = String.fromEnvironment('EMAILJS_SERVICE_ID');
  static const String _templateId = String.fromEnvironment(
    'EMAILJS_TEMPLATE_ID',
  );
  static const String _publicKey = String.fromEnvironment('EMAILJS_PUBLIC_KEY');

  bool get configured =>
      _serviceId.isNotEmpty && _templateId.isNotEmpty && _publicKey.isNotEmpty;

  Future<void> send({
    required String to,
    required String subject,
    required Map<String, String> params,
  }) async {
    if (!configured || to.trim().isEmpty) return;
    try {
      final response = await http.post(
        Uri.parse('https://api.emailjs.com/api/v1.0/email/send'),
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode({
          'service_id': _serviceId,
          'template_id': _templateId,
          'user_id': _publicKey,
          'template_params': {'to_email': to, 'subject': subject, ...params},
        }),
      );
      if (response.statusCode >= 400) {
        throw Exception('EmailJS responded ${response.statusCode}');
      }
    } catch (_) {
      // Email must never fail checkout or the delivered-status update.
    }
  }
}
