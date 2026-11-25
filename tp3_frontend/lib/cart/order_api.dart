import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../auth/auth_api.dart';

final orderApiProvider = Provider<OrderApi>((ref) {
  return OrderApi(baseUrl: defaultApiBaseUrl);
});

class OrderItemInput {
  const OrderItemInput({required this.productId, required this.quantity});

  final String productId;
  final int quantity;

  Map<String, Object> toJson() => {
    'productId': productId,
    'quantity': quantity,
  };
}

class PlacedOrder {
  const PlacedOrder({required this.id, required this.totalPrice});

  final String id;
  final double totalPrice;
}

class OrderApi {
  OrderApi({required this.baseUrl, http.Client? client})
    : _client = client ?? http.Client();

  final String baseUrl;
  final http.Client _client;

  Future<PlacedOrder> placeOrder({
    required String token,
    required List<OrderItemInput> items,
  }) async {
    try {
      final response = await _client.post(
        Uri.parse('$baseUrl/orders'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'items': items.map((item) => item.toJson()).toList(),
        }),
      );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(
          apiErrorMessage(response, fallback: 'Could not place the order'),
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const ApiException('The server returned an invalid order.');
      }
      final order = decoded['order'];
      if (order is! Map<String, dynamic> ||
          order['id'] is! String ||
          order['totalPrice'] is! num) {
        throw const ApiException('The server returned an invalid order.');
      }
      return PlacedOrder(
        id: order['id'] as String,
        totalPrice: (order['totalPrice'] as num).toDouble(),
      );
    } on ApiException {
      rethrow;
    } on http.ClientException {
      throw const ApiException(
        'Could not connect to the server. Check your connection and try again.',
      );
    } on FormatException {
      throw const ApiException('The server returned an invalid response.');
    }
  }
}
