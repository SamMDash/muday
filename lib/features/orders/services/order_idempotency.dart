import 'dart:collection';
import 'dart:convert';

import 'package:crypto/crypto.dart';

/// Stable, non-reversible fingerprint for a buyer's pending order request.
/// Lines and address keys are canonicalized so retries keep the same key.
String orderRequestFingerprint({
  required String userId,
  required List<Map<String, dynamic>> lines,
  required Map<String, dynamic> shippingAddress,
  required String deliveryZone,
  required String paymentMethod,
}) {
  final canonicalLines = lines
      .map((line) => <String, dynamic>{
            'id': line['id'].toString(),
            'quantity': int.parse(line['quantity'].toString()),
          })
      .toList()
    ..sort((a, b) => a['id'].toString().compareTo(b['id'].toString()));

  final canonicalAddress =
      SplayTreeMap<String, dynamic>.from(shippingAddress);

  final payload = <String, dynamic>{
    'userId': userId,
    'lines': canonicalLines,
    'shippingAddress': canonicalAddress,
    'deliveryZone': deliveryZone,
    'paymentMethod': paymentMethod,
  };

  return sha256.convert(utf8.encode(jsonEncode(payload))).toString();
}
