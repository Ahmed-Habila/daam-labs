import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../auth/auth_api.dart';

final productApiProvider = Provider<ProductApi>((ref) {
  return ProductApi(baseUrl: defaultApiBaseUrl);
});

class PharmacyProduct {
  const PharmacyProduct({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.stock,
  });

  final String id;
  final String name;
  final String description;
  final double price;
  final int stock;

  factory PharmacyProduct.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    final description = json['description'];
    final price = json['price'];
    final stock = json['stock'];
    if (id is! String ||
        name is! String ||
        description is! String ||
        price is! num ||
        stock is! num ||
        !price.isFinite ||
        !stock.isFinite ||
        stock % 1 != 0) {
      throw const ApiException('The server returned an invalid product.');
    }

    return PharmacyProduct(
      id: id,
      name: name,
      description: description,
      price: price.toDouble(),
      stock: stock.toInt(),
    );
  }
}

class ProductInput {
  const ProductInput({
    required this.name,
    required this.description,
    required this.price,
    required this.stock,
  });

  final String name;
  final String description;
  final double price;
  final int stock;

  Map<String, Object> toJson() => {
    'name': name,
    'description': description,
    'price': price,
    'stock': stock,
  };
}

class ProductApi {
  ProductApi({required this.baseUrl, http.Client? client})
    : _client = createApiHttpClient(client);

  final String baseUrl;
  final http.Client _client;

  Future<List<PharmacyProduct>> fetchProducts() async {
    final response = await _request('GET', '', null);
    final products = response['products'];
    if (products is! List) {
      throw const ApiException('The server returned an invalid product list.');
    }
    return products
        .map((item) {
          if (item is! Map<String, dynamic>) {
            throw const ApiException('The server returned an invalid product.');
          }
          return PharmacyProduct.fromJson(item);
        })
        .toList(growable: false);
  }

  Future<PharmacyProduct> createProduct(
    String token,
    ProductInput input,
  ) async {
    final response = await _request('POST', '', token, body: input.toJson());
    return _productFromResponse(response);
  }

  Future<PharmacyProduct> updateProduct(
    String token,
    String id,
    ProductInput input,
  ) async {
    final response = await _request('PUT', '/$id', token, body: input.toJson());
    return _productFromResponse(response);
  }

  Future<void> deleteProduct(String token, String id) async {
    await _request('DELETE', '/$id', token);
  }

  PharmacyProduct _productFromResponse(Map<String, dynamic> response) {
    final product = response['product'];
    if (product is! Map<String, dynamic>) {
      throw const ApiException('The server returned an invalid product.');
    }
    return PharmacyProduct.fromJson(product);
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path,
    String? token, {
    Map<String, Object>? body,
  }) async {
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (token != null) headers['Authorization'] = 'Bearer $token';
    try {
      final uri = Uri.parse('$baseUrl/products$path');
      final encodedBody = body == null ? null : jsonEncode(body);
      final response = switch (method) {
        'GET' => await _client.get(uri, headers: headers),
        'POST' => await _client.post(uri, headers: headers, body: encodedBody),
        'PUT' => await _client.put(uri, headers: headers, body: encodedBody),
        'DELETE' => await _client.delete(uri, headers: headers),
        _ => throw StateError('Unsupported product API method: $method'),
      };

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(
          apiErrorMessage(response, fallback: 'Product request failed'),
        );
      }
      if (response.statusCode == 204) return const {};

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const ApiException('The server returned an invalid response.');
      }
      return decoded;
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
