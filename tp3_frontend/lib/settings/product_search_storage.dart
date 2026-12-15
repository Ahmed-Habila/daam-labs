import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class ProductSearchStorage {
  Future<String?> read(String userId);

  Future<void> write(String userId, String query);
}

final productSearchStorageProvider = Provider<ProductSearchStorage>(
  (ref) => SecureProductSearchStorage(),
);

class SecureProductSearchStorage implements ProductSearchStorage {
  SecureProductSearchStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  String _key(String userId) => 'product_search_$userId';

  @override
  Future<String?> read(String userId) {
    return _storage.read(key: _key(userId));
  }

  @override
  Future<void> write(String userId, String query) {
    return _storage.write(key: _key(userId), value: query);
  }
}
