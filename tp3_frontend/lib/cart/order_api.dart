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

class ClientOrderItem {
  const ClientOrderItem({
    required this.productId,
    required this.productName,
    required this.unitPrice,
    required this.quantity,
  });

  final String productId;
  final String productName;
  final double unitPrice;
  final int quantity;

  factory ClientOrderItem.fromJson(Map<String, dynamic> json) {
    final productId = json['productId'];
    final productName = json['productName'];
    final unitPrice = json['unitPrice'];
    final quantity = json['quantity'];
    if (productId is! String ||
        productName is! String ||
        unitPrice is! num ||
        quantity is! num ||
        !unitPrice.isFinite ||
        !quantity.isFinite ||
        quantity % 1 != 0 ||
        quantity < 1) {
      throw const ApiException('The server returned an invalid order item.');
    }

    return ClientOrderItem(
      productId: productId,
      productName: productName,
      unitPrice: unitPrice.toDouble(),
      quantity: quantity.toInt(),
    );
  }
}

class ClientOrder {
  const ClientOrder({
    required this.id,
    required this.createdAt,
    required this.items,
    required this.totalPrice,
  });

  final String id;
  final DateTime? createdAt;
  final List<ClientOrderItem> items;
  final double totalPrice;

  factory ClientOrder.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final createdAtValue = json['createdAt'];
    final itemsValue = json['items'];
    final totalPrice = json['totalPrice'];
    if (id is! String ||
        (createdAtValue != null && createdAtValue is! String) ||
        itemsValue is! List ||
        totalPrice is! num ||
        !totalPrice.isFinite) {
      throw const ApiException('The server returned an invalid order.');
    }

    final DateTime? createdAt;
    if (createdAtValue == null) {
      createdAt = null;
    } else {
      createdAt = DateTime.tryParse(createdAtValue as String);
      if (createdAt == null) {
        throw const ApiException('The server returned an invalid order date.');
      }
    }

    final items = <ClientOrderItem>[];
    for (final item in itemsValue) {
      if (item is! Map<String, dynamic>) {
        throw const ApiException('The server returned an invalid order item.');
      }
      items.add(ClientOrderItem.fromJson(item));
    }

    return ClientOrder(
      id: id,
      createdAt: createdAt,
      items: List.unmodifiable(items),
      totalPrice: totalPrice.toDouble(),
    );
  }
}

class OrderApi {
  OrderApi({required this.baseUrl, http.Client? client})
    : _client = createApiHttpClient(client);

  final String baseUrl;
  final http.Client _client;

  Future<List<ClientOrder>> fetchOrders({required String token}) async {
    try {
      final response = await _client.get(
        Uri.parse('$baseUrl/orders'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(
          apiErrorMessage(response, fallback: 'Could not load order history'),
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic> || decoded['orders'] is! List) {
        throw const ApiException('The server returned invalid order history.');
      }

      final orders = <ClientOrder>[];
      for (final order in decoded['orders'] as List) {
        if (order is! Map<String, dynamic>) {
          throw const ApiException('The server returned an invalid order.');
        }
        orders.add(ClientOrder.fromJson(order));
      }
      return List.unmodifiable(orders);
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
