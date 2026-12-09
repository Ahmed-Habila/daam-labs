import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tp3_frontend/auth/auth_api.dart';
import 'package:tp3_frontend/auth/session_provider.dart';
import 'package:tp3_frontend/cart/cart_provider.dart';
import 'package:tp3_frontend/cart/order_api.dart';
import 'package:tp3_frontend/cart/shopping_cart_page.dart';
import 'package:tp3_frontend/home_page.dart';
import 'package:tp3_frontend/main.dart';
import 'package:tp3_frontend/products/pharmacist_dashboard.dart';
import 'package:tp3_frontend/products/product_api.dart';

class FakeAuthApi extends AuthApi {
  FakeAuthApi() : super(baseUrl: 'http://localhost');

  @override
  Future<AuthenticatedUser> login({
    required String email,
    required String password,
  }) async {
    return const AuthenticatedUser(
      id: 'test-user-id',
      name: 'Test User',
      role: 'client',
      token: 'test-token',
    );
  }

  @override
  Future<AuthenticatedUser> register({
    required String name,
    required String email,
    required String password,
  }) async {
    return AuthenticatedUser(
      id: 'new-client-id',
      name: name,
      role: 'client',
      token: 'registration-token',
    );
  }
}

class FakePharmacistAuthApi extends FakeAuthApi {
  @override
  Future<AuthenticatedUser> login({
    required String email,
    required String password,
  }) async {
    return const AuthenticatedUser(
      id: 'pharmacist-id',
      name: 'Morgan Pharmacist',
      role: 'pharmacist',
      token: 'pharmacist-token',
    );
  }
}

class FakeProductApi extends ProductApi {
  FakeProductApi()
    : _products = [
        const PharmacyProduct(
          id: 'medicine-1',
          name: 'Paracetamol',
          description: 'Pain relief tablets',
          price: 3.5,
          stock: 12,
        ),
        const PharmacyProduct(
          id: 'medicine-2',
          name: 'Vitamin D',
          description: 'Daily immune support',
          price: 6.25,
          stock: 4,
        ),
      ],
      super(baseUrl: 'http://localhost');

  final List<PharmacyProduct> _products;
  var _nextId = 3;

  @override
  Future<List<PharmacyProduct>> fetchProducts() async {
    return List.of(_products);
  }

  @override
  Future<PharmacyProduct> createProduct(
    String token,
    ProductInput input,
  ) async {
    final product = _fromInput('medicine-${_nextId++}', input);
    _products.add(product);
    return product;
  }

  @override
  Future<PharmacyProduct> updateProduct(
    String token,
    String id,
    ProductInput input,
  ) async {
    final index = _products.indexWhere((product) => product.id == id);
    final product = _fromInput(id, input);
    _products[index] = product;
    return product;
  }

  @override
  Future<void> deleteProduct(String token, String id) async {
    _products.removeWhere((product) => product.id == id);
  }

  PharmacyProduct _fromInput(String id, ProductInput input) {
    return PharmacyProduct(
      id: id,
      name: input.name,
      description: input.description,
      price: input.price,
      stock: input.stock,
    );
  }
}

class FakeOrderApi extends OrderApi {
  FakeOrderApi() : super(baseUrl: 'http://localhost');

  List<OrderItemInput> lastOrderItems = const [];

  @override
  Future<PlacedOrder> placeOrder({
    required String token,
    required List<OrderItemInput> items,
  }) async {
    lastOrderItems = items;
    return const PlacedOrder(id: 'test-order-id', totalPrice: 7);
  }
}

void main() {
  testWidgets('shows validation errors for empty login fields', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: PharmacyApp()));
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(find.text('Enter your password'), findsOneWidget);
  });

  testWidgets('stores authenticated user in Riverpod and shows home', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authApiProvider.overrideWithValue(FakeAuthApi()),
          productApiProvider.overrideWithValue(FakeProductApi()),
        ],
        child: const PharmacyApp(),
      ),
    );

    await tester.enterText(
      find.byKey(const Key('emailField')),
      'user@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('passwordField')),
      'password123',
    );
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Hello, Test User'), findsOneWidget);
    expect(find.textContaining('Signed in as client'), findsOneWidget);
    expect(find.textContaining('Account ID: test-user-id'), findsOneWidget);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(PharmacyApp)),
    );
    expect(container.read(sessionProvider)?.token, 'test-token');

    await tester.tap(find.byTooltip('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('registers a client and opens the authenticated screen', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authApiProvider.overrideWithValue(FakeAuthApi()),
          productApiProvider.overrideWithValue(FakeProductApi()),
        ],
        child: const PharmacyApp(),
      ),
    );
    await tester.tap(find.text('New here? Create an account'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('nameField')), 'New Client');
    await tester.enterText(
      find.byKey(const Key('emailField')),
      'new@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('passwordField')),
      'password123',
    );
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(find.text('Hello, New Client'), findsOneWidget);
    expect(find.textContaining('Account ID: new-client-id'), findsOneWidget);
  });

  testWidgets('pharmacist can add, edit, and delete products', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authApiProvider.overrideWithValue(FakePharmacistAuthApi()),
          productApiProvider.overrideWithValue(FakeProductApi()),
        ],
        child: const PharmacyApp(),
      ),
    );

    await tester.enterText(
      find.byKey(const Key('emailField')),
      'pharmacist@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('passwordField')),
      'password123',
    );
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.byType(PharmacistDashboard), findsOneWidget);
    expect(find.text('Paracetamol'), findsOneWidget);
    expect(find.text('Pain relief tablets'), findsOneWidget);
    expect(find.text('Price: \$3.50'), findsOneWidget);
    expect(find.text('Available quantity: 12'), findsOneWidget);

    await tester.tap(find.byTooltip('Edit Paracetamol'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('productNameField')),
      'Paracetamol 500mg',
    );
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(find.text('Paracetamol 500mg'), findsOneWidget);

    await tester.tap(find.text('Add product'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('productNameField')),
      'Vitamin C',
    );
    await tester.enterText(
      find.byKey(const Key('productDescriptionField')),
      'Supplement',
    );
    await tester.enterText(find.byKey(const Key('productPriceField')), '5.25');
    await tester.enterText(find.byKey(const Key('productStockField')), '20');
    await tester.tap(find.widgetWithText(FilledButton, 'Add product'));
    await tester.pumpAndSettle();
    expect(find.text('Vitamin C'), findsOneWidget);
    expect(find.text('Available quantity: 20'), findsOneWidget);

    await tester.tap(find.byTooltip('Delete Vitamin C'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Vitamin C'), findsNothing);
  });

  testWidgets('client can search medicines and view product details', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authApiProvider.overrideWithValue(FakeAuthApi()),
          productApiProvider.overrideWithValue(FakeProductApi()),
        ],
        child: const PharmacyApp(),
      ),
    );

    await tester.enterText(
      find.byKey(const Key('emailField')),
      'client@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('passwordField')),
      'password123',
    );
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Paracetamol'), findsOneWidget);
    expect(find.text('Vitamin D'), findsOneWidget);
    expect(find.text('Available: 12'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('productSearchField')),
      'immune',
    );
    await tester.pumpAndSettle();
    expect(find.text('Paracetamol'), findsNothing);
    expect(find.text('Vitamin D'), findsOneWidget);

    await tester.tap(find.byKey(const Key('product-medicine-2')));
    await tester.pumpAndSettle();
    expect(find.byType(ProductDetailsPage), findsOneWidget);
    expect(find.text('Daily immune support'), findsOneWidget);
    expect(find.text('\$6.25'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
  });

  testWidgets('client can manage cart quantities and place an order', (
    tester,
  ) async {
    final orderApi = FakeOrderApi();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authApiProvider.overrideWithValue(FakeAuthApi()),
          productApiProvider.overrideWithValue(FakeProductApi()),
          orderApiProvider.overrideWithValue(orderApi),
        ],
        child: const PharmacyApp(),
      ),
    );

    await tester.enterText(
      find.byKey(const Key('emailField')),
      'client@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('passwordField')),
      'password123',
    );
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('product-medicine-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add to cart'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('product-medicine-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add to cart'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('openCartButton')));
    await tester.pumpAndSettle();
    expect(find.byType(ShoppingCartPage), findsOneWidget);
    expect(find.text('Total: \$9.75'), findsOneWidget);

    await tester.tap(find.byTooltip('Remove Vitamin D from cart'));
    await tester.pumpAndSettle();
    expect(find.text('Total: \$3.50'), findsOneWidget);

    await tester.tap(find.byKey(const Key('increase-medicine-1')));
    await tester.pumpAndSettle();
    expect(find.text('Total: \$7.00'), findsOneWidget);
    await tester.tap(find.byKey(const Key('decrease-medicine-1')));
    await tester.pumpAndSettle();
    expect(find.text('Total: \$3.50'), findsOneWidget);
    await tester.tap(find.byKey(const Key('increase-medicine-1')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Place order'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Order placed successfully'), findsOneWidget);
    expect(find.text('Your cart is empty.'), findsOneWidget);
    expect(orderApi.lastOrderItems, hasLength(1));
    expect(orderApi.lastOrderItems.single.productId, 'medicine-1');
    expect(orderApi.lastOrderItems.single.quantity, 2);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(ShoppingCartPage)),
    );
    expect(container.read(cartProvider), isEmpty);
  });
}
