import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

const _apiBaseUrl = String.fromEnvironment('API_BASE_URL');

String get defaultApiBaseUrl {
  if (_apiBaseUrl.isNotEmpty) return _apiBaseUrl;
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return 'http://10.0.2.2:3000/api';
  }
  return 'http://localhost:3000/api';
}

final authApiProvider = Provider<AuthApi>((ref) {
  return AuthApi(baseUrl: defaultApiBaseUrl);
});

class AuthenticatedUser {
  const AuthenticatedUser({
    required this.id,
    required this.name,
    required this.role,
    required this.token,
  });

  final String id;
  final String name;
  final String role;
  final String token;

  factory AuthenticatedUser.fromJson(Map<String, dynamic> json, String token) {
    return AuthenticatedUser(
      id: json['id'] as String,
      name: json['name'] as String,
      role: json['role'] as String,
      token: token,
    );
  }
}

class ApiException implements Exception {
  const ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

String apiErrorMessage(http.Response response, {required String fallback}) {
  try {
    final decoded = jsonDecode(response.body);
    if (decoded is Map<String, dynamic> && decoded['error'] is String) {
      return decoded['error'] as String;
    }
  } on FormatException {
    return '$fallback (HTTP ${response.statusCode}).';
  }
  return '$fallback (HTTP ${response.statusCode}).';
}

class AuthApi {
  AuthApi({required this.baseUrl, http.Client? client})
    : _client = client ?? http.Client();

  final String baseUrl;
  final http.Client _client;

  Future<AuthenticatedUser> register({
    required String name,
    required String email,
    required String password,
  }) {
    return _authenticate('register', {
      'name': name,
      'email': email,
      'password': password,
    });
  }

  Future<AuthenticatedUser> login({
    required String email,
    required String password,
  }) {
    return _authenticate('login', {'email': email, 'password': password});
  }

  Future<AuthenticatedUser> _authenticate(
    String endpoint,
    Map<String, String> body,
  ) async {
    try {
      final response = await _client.post(
        Uri.parse('$baseUrl/auth/$endpoint'),
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(
          apiErrorMessage(response, fallback: 'Authentication failed'),
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const ApiException('The server returned an invalid response.');
      }

      final user = decoded['user'];
      final token = decoded['token'];
      if (user is! Map<String, dynamic> || token is! String) {
        throw const ApiException('The server returned an invalid response.');
      }
      if (user['id'] is! String ||
          user['name'] is! String ||
          user['role'] is! String) {
        throw const ApiException('The server returned an invalid response.');
      }
      return AuthenticatedUser.fromJson(user, token);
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
