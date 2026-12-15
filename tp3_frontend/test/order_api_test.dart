import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tp3_frontend/cart/order_api.dart';

void main() {
  test(
    'fetches authenticated order history and parses saved order details',
    () async {
      final api = OrderApi(
        baseUrl: 'http://localhost:3000/api',
        client: MockClient((request) async {
          expect(request.method, 'GET');
          expect(request.url.path, '/api/orders');
          expect(request.headers['Authorization'], 'Bearer client-token');
          return http.Response('''
          {
            "orders": [
              {
                "id": "order-id",
                "createdAt": "2026-11-25T18:00:00.000Z",
                "items": [
                  {
                    "productId": "medicine-id",
                    "productName": "Paracetamol",
                    "unitPrice": 3.5,
                    "quantity": 2
                  }
                ],
                "totalPrice": 7
              }
            ]
          }
          ''', 200);
        }),
      );

      final orders = await api.fetchOrders(token: 'client-token');

      expect(orders, hasLength(1));
      expect(orders.single.id, 'order-id');
      expect(
        orders.single.createdAt,
        DateTime.parse('2026-11-25T18:00:00.000Z'),
      );
      expect(orders.single.items.single.productName, 'Paracetamol');
      expect(orders.single.items.single.quantity, 2);
      expect(orders.single.totalPrice, 7);
    },
  );
}
