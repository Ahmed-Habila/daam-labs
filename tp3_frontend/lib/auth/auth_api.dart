import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import 'network_error_stub.dart'
    if (dart.library.io) 'network_error_io.dart'
    as network_errors;

const _apiBaseUrl = String.fromEnvironment('API_BASE_URL');

String get defaultApiBaseUrl {
  if (_apiBaseUrl.isNotEmpty) return _apiBaseUrl;
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return 'https://10.0.2.2:3000/api';
  }
  return 'https://localhost:3000/api';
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
    this.address,
    this.latitude,
    this.longitude,
    this.profileImageUrl,
  });

  final String id;
  final String name;
  final String role;
  final String token;
  final String? address;
  final double? latitude;
  final double? longitude;
  final String? profileImageUrl;

  factory AuthenticatedUser.fromJson(Map<String, dynamic> json, String token) {
    return AuthenticatedUser(
      id: json['id'] as String,
      name: json['name'] as String,
      role: json['role'] as String,
      token: token,
      address: json['address'] as String?,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      profileImageUrl: json['profileImageUrl'] as String?,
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
    : _client = createApiHttpClient(client);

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

  Future<AuthenticatedUser> currentUser({required String token}) async {
    try {
      final response = await _client.get(
        Uri.parse('$baseUrl/auth/me'),
        headers: {'Authorization': 'Bearer $token'},
      );
      return _parseUserResponse(
        response,
        token: token,
        fallback: 'Could not load the current user',
      );
    } on ApiException {
      rethrow;
    } on http.ClientException {
      throw const ApiException(
        'Could not connect to the server. Check your connection and try again.',
      );
    }
  }

  Future<void> logout({required String token}) async {
    try {
      final response = await _client.post(
        Uri.parse('$baseUrl/auth/logout'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(
          apiErrorMessage(response, fallback: 'Could not revoke the session'),
        );
      }
    } on ApiException {
      rethrow;
    } on http.ClientException {
      throw const ApiException(
        'Could not connect to the server to revoke your session.',
      );
    }
  }

  Future<AuthenticatedUser> updateProfile({
    required String token,
    required String name,
    String? password,
    required String address,
    required double? latitude,
    required double? longitude,
  }) async {
    try {
      final body = <String, Object?>{
        'name': name,
        'address': address,
        'latitude': latitude,
        'longitude': longitude,
      };
      if (password != null && password.isNotEmpty) body['password'] = password;

      final response = await _client.patch(
        Uri.parse('$baseUrl/auth/profile'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );
      return _parseUserResponse(
        response,
        token: token,
        fallback: 'Profile update failed',
      );
    } on ApiException {
      rethrow;
    } on http.ClientException {
      throw const ApiException(
        'Could not connect to the server. Check your connection and try again.',
      );
    }
  }

  Future<AuthenticatedUser> uploadProfilePicture({
    required String token,
    required String filename,
    required Uint8List bytes,
  }) async {
    final extension = filename.split('.').last.toLowerCase();
    final subtype = switch (extension) {
      'jpg' || 'jpeg' => 'jpeg',
      'png' => 'png',
      'webp' => 'webp',
      _ => null,
    };
    if (subtype == null) {
      throw const ApiException('Choose a JPEG, PNG, or WebP image.');
    }

    try {
      final request =
          http.MultipartRequest('PUT', Uri.parse('$baseUrl/auth/profile/photo'))
            ..headers['Authorization'] = 'Bearer $token'
            ..files.add(
              http.MultipartFile.fromBytes(
                'photo',
                bytes,
                filename: filename,
                contentType: MediaType('image', subtype),
              ),
            );
      final streamedResponse = await _client.send(request);
      final response = await http.Response.fromStream(streamedResponse);
      return _parseUserResponse(
        response,
        token: token,
        fallback: 'Profile image upload failed',
      );
    } on ApiException {
      rethrow;
    } on http.ClientException {
      throw const ApiException(
        'Could not connect to the server. Check your connection and try again.',
      );
    }
  }

  Uri profileImageUri(String imagePath) {
    return Uri.parse(baseUrl).resolve(imagePath);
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
      return _parseUserResponse(
        response,
        fallback: 'Authentication failed',
        requireToken: true,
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

  AuthenticatedUser _parseUserResponse(
    http.Response response, {
    String? token,
    required String fallback,
    bool requireToken = false,
  }) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(apiErrorMessage(response, fallback: fallback));
    }

    dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw const ApiException('The server returned an invalid response.');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException('The server returned an invalid response.');
    }

    final user = decoded['user'];
    final responseToken = decoded['token'];
    final resolvedToken = token ?? responseToken;
    if (user is! Map<String, dynamic> ||
        resolvedToken is! String ||
        requireToken && responseToken is! String) {
      throw const ApiException('The server returned an invalid response.');
    }
    if (user['id'] is! String ||
        user['name'] is! String ||
        user['role'] is! String) {
      throw const ApiException('The server returned an invalid response.');
    }
    return AuthenticatedUser.fromJson(user, resolvedToken);
  }
}

http.Client createApiHttpClient([http.Client? client]) {
  return _TlsAwareHttpClient(client ?? http.Client());
}

class _TlsAwareHttpClient extends http.BaseClient {
  _TlsAwareHttpClient(this._inner);

  final http.Client _inner;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    try {
      return await _inner.send(request);
    } catch (error) {
      if (network_errors.isTlsFailure(error)) {
        throw const ApiException(
          'The server certificate could not be verified. Rebuild the Android '
          'debug app after generating the current local certificate.',
        );
      }
      rethrow;
    }
  }

  @override
  void close() {
    _inner.close();
  }
}
