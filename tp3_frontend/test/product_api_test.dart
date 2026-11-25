import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tp3_frontend/auth/auth_api.dart';
import 'package:tp3_frontend/products/product_api.dart';

void main() {
  test('reports an HTTP status when the server returns a non-JSON error', () {
    final api = ProductApi(
      baseUrl: 'http://localhost:3000/api',
      client: MockClient(
        (_) async => http.Response(
          '<!doctype html><title>Not Found</title>',
          404,
          headers: const {'content-type': 'text/html'},
        ),
      ),
    );

    expect(
      api.fetchProducts(),
      throwsA(
        isA<ApiException>().having(
          (error) => error.message,
          'message',
          'Product request failed (HTTP 404).',
        ),
      ),
    );
  });
}
