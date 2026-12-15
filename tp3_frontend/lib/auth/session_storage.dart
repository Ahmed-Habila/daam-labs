import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'auth_api.dart';

final authSessionStorageProvider = Provider<AuthSessionStorage>(
  (ref) => SecureAuthSessionStorage(),
);

final initialAuthenticatedUserProvider = Provider<AuthenticatedUser?>(
  (ref) => null,
);

abstract interface class AuthSessionStorage {
  Future<void> save(AuthenticatedUser user);

  Future<AuthenticatedUser?> restore();

  Future<void> clear();
}

class SecureAuthSessionStorage implements AuthSessionStorage {
  SecureAuthSessionStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'authenticated_session';

  final FlutterSecureStorage _storage;

  @override
  Future<void> save(AuthenticatedUser user) async {
    try {
      await _storage.write(
        key: _key,
        value: jsonEncode({
          'id': user.id,
          'name': user.name,
          'role': user.role,
          'token': user.token,
          'address': user.address,
          'latitude': user.latitude,
          'longitude': user.longitude,
          'profileImageUrl': user.profileImageUrl,
        }),
      );
    } on PlatformException {
      throw const ApiException('Could not securely save the login session.');
    } on MissingPluginException {
      throw const ApiException('Secure session storage is unavailable.');
    }
  }

  @override
  Future<AuthenticatedUser?> restore() async {
    String? storedValue;
    try {
      storedValue = await _storage.read(key: _key);
    } on PlatformException {
      throw const ApiException('Could not securely restore the login session.');
    } on MissingPluginException {
      throw const ApiException('Secure session storage is unavailable.');
    }
    if (storedValue == null) return null;

    dynamic decoded;
    try {
      decoded = jsonDecode(storedValue);
    } on FormatException {
      await clear();
      return null;
    }
    if (decoded is! Map<String, dynamic> ||
        decoded['token'] is! String ||
        decoded['id'] is! String ||
        decoded['name'] is! String ||
        decoded['role'] is! String ||
        !const {'client', 'pharmacist'}.contains(decoded['role']) ||
        (decoded['address'] != null && decoded['address'] is! String) ||
        (decoded['latitude'] != null && decoded['latitude'] is! num) ||
        (decoded['longitude'] != null && decoded['longitude'] is! num) ||
        (decoded['profileImageUrl'] != null &&
            decoded['profileImageUrl'] is! String) ||
        !_isTokenActive(decoded['token'] as String)) {
      await clear();
      return null;
    }

    return AuthenticatedUser.fromJson(
      decoded,
      decoded['token'] as String,
    );
  }

  bool _isTokenActive(String token) {
    final segments = token.split('.');
    if (segments.length != 3) return false;
    try {
      final payload = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(segments[1]))),
      );
      final expiresAt = payload is Map<String, dynamic> ? payload['exp'] : null;
      return expiresAt is num &&
          DateTime.fromMillisecondsSinceEpoch(
            expiresAt.toInt() * 1000,
          ).isAfter(DateTime.now());
    } on FormatException {
      return false;
    }
  }

  @override
  Future<void> clear() async {
    try {
      await _storage.delete(key: _key);
    } on PlatformException {
      throw const ApiException('Could not securely clear the login session.');
    } on MissingPluginException {
      throw const ApiException('Secure session storage is unavailable.');
    }
  }
}
