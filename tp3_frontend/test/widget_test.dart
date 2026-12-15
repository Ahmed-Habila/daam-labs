import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tp3_frontend/auth/auth_api.dart';
import 'package:tp3_frontend/auth/session_provider.dart';
import 'package:tp3_frontend/auth/session_storage.dart';
import 'package:tp3_frontend/cart/cart_provider.dart';
import 'package:tp3_frontend/cart/order_api.dart';
import 'package:tp3_frontend/cart/order_history_page.dart';
import 'package:tp3_frontend/cart/shopping_cart_page.dart';
import 'package:tp3_frontend/home_page.dart';
import 'package:tp3_frontend/main.dart';
import 'package:tp3_frontend/products/pharmacist_dashboard.dart';
import 'package:tp3_frontend/products/product_api.dart';
import 'package:tp3_frontend/profile/profile_page.dart';
import 'package:tp3_frontend/settings/app_settings.dart';
import 'package:tp3_frontend/settings/product_search_storage.dart';

class FakeAuthApi extends AuthApi {
  FakeAuthApi() : super(baseUrl: 'http://localhost');

  var logoutCalls = 0;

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

  @override
  Future<AuthenticatedUser> updateProfile({
    required String token,
    required String name,
    String? password,
    required String address,
    required double? latitude,
    required double? longitude,
  }) async {
    return AuthenticatedUser(
      id: 'test-user-id',
      name: name,
      role: 'client',
      token: token,
      address: address,
      latitude: latitude,
      longitude: longitude,
    );
  }

  @override
  Future<void> logout({required String token}) async {
    logoutCalls++;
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
  Future<List<ClientOrder>> fetchOrders({required String token}) async {
    return const [
      ClientOrder(
        id: 'order-12345678',
        createdAt: null,
        items: [
          ClientOrderItem(
            productId: 'medicine-1',
            productName: 'Paracetamol',
            unitPrice: 3.5,
            quantity: 2,
          ),
        ],
        totalPrice: 7,
      ),
    ];
  }

  @override
  Future<PlacedOrder> placeOrder({
    required String token,
    required List<OrderItemInput> items,
  }) async {
    lastOrderItems = items;
    return const PlacedOrder(id: 'test-order-id', totalPrice: 7);
  }
}

class FakeProductSearchStorage implements ProductSearchStorage {
  final values = <String, String>{};

  @override
  Future<String?> read(String userId) async => values[userId];

  @override
  Future<void> write(String userId, String query) async {
    values[userId] = query;
  }
}

class FakeAuthSessionStorage implements AuthSessionStorage {
  AuthenticatedUser? storedUser;

  @override
  Future<void> save(AuthenticatedUser user) async {
    storedUser = user;
  }

  @override
  Future<AuthenticatedUser?> restore() async => storedUser;

  @override
  Future<void> clear() async {
    storedUser = null;
  }
}

Future<SharedPreferences> pumpPharmacyApp(
  WidgetTester tester, {
  AuthApi? authApi,
  ProductApi? productApi,
  OrderApi? orderApi,
  FakeProductSearchStorage? searchStorage,
  FakeAuthSessionStorage? sessionStorage,
}) async {
  SharedPreferences.setMockInitialValues({});
  final preferences = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        authApiProvider.overrideWithValue(authApi ?? FakeAuthApi()),
        productApiProvider.overrideWithValue(productApi ?? FakeProductApi()),
        orderApiProvider.overrideWithValue(orderApi ?? FakeOrderApi()),
        productSearchStorageProvider.overrideWithValue(
          searchStorage ?? FakeProductSearchStorage(),
        ),
        authSessionStorageProvider.overrideWithValue(
          sessionStorage ?? FakeAuthSessionStorage(),
        ),
        initialAuthenticatedUserProvider.overrideWithValue(null),
      ],
      child: const PharmacyApp(),
    ),
  );
  await tester.pumpAndSettle();
  return preferences;
}

void main() {
  testWidgets('shows validation errors for empty login fields', (tester) async {
    await pumpPharmacyApp(tester);
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(find.text('Enter your password'), findsOneWidget);
  });

  testWidgets('stores authenticated user in Riverpod and shows home', (
    tester,
  ) async {
    final sessionStorage = FakeAuthSessionStorage();
    final authApi = FakeAuthApi();
    await pumpPharmacyApp(
      tester,
      authApi: authApi,
      sessionStorage: sessionStorage,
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
    expect(sessionStorage.storedUser?.token, 'test-token');

    await tester.tap(find.byTooltip('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    expect(authApi.logoutCalls, 1);
    expect(sessionStorage.storedUser, isNull);
  });

  testWidgets('registers a client and opens the authenticated screen', (
    tester,
  ) async {
    await pumpPharmacyApp(tester);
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
    await pumpPharmacyApp(tester, authApi: FakePharmacistAuthApi());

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
    final searchStorage = FakeProductSearchStorage();
    await pumpPharmacyApp(tester, searchStorage: searchStorage);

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
    expect(searchStorage.values['test-user-id'], 'immune');
    expect(find.text('Paracetamol'), findsNothing);
    expect(find.text('Vitamin D'), findsOneWidget);

    await tester.tap(find.byKey(const Key('product-medicine-2')));
    await tester.pumpAndSettle();
    expect(find.byType(ProductDetailsPage), findsOneWidget);
    expect(find.text('Daily immune support'), findsOneWidget);
    expect(find.text('\$6.25'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
  });

  testWidgets('restores a client search from secure storage', (tester) async {
    final searchStorage = FakeProductSearchStorage()
      ..values['test-user-id'] = 'immune';
    await pumpPharmacyApp(tester, searchStorage: searchStorage);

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

    expect(
      tester
          .widget<TextField>(find.byKey(const Key('productSearchField')))
          .controller
          ?.text,
      'immune',
    );
    expect(find.text('Paracetamol'), findsNothing);
    expect(find.text('Vitamin D'), findsOneWidget);
  });

  testWidgets('client can manage cart quantities and place an order', (
    tester,
  ) async {
    final orderApi = FakeOrderApi();
    await pumpPharmacyApp(tester, orderApi: orderApi);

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

  testWidgets('client can view previous and current order details', (
    tester,
  ) async {
    await pumpPharmacyApp(tester);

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

    await tester.tap(find.byKey(const Key('openOrderHistoryButton')));
    await tester.pumpAndSettle();

    expect(find.byType(OrderHistoryPage), findsOneWidget);
    expect(find.text('Order 12345678'), findsOneWidget);
    expect(find.text('Date unavailable'), findsOneWidget);
    expect(find.text('Paracetamol'), findsOneWidget);
    expect(find.text('2 × \$3.50'), findsOneWidget);
    expect(find.text('Total: \$7.00'), findsOneWidget);
  });

  testWidgets('saves language and appearance preferences', (tester) async {
    final preferences = await pumpPharmacyApp(tester);

    await tester.tap(find.byKey(const Key('openSettingsButton')));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);

    await tester.tap(find.byKey(const Key('darkModeSwitch')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('languageSelector')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('French').last);
    await tester.pumpAndSettle();

    expect(preferences.getString('app_language'), 'fr');
    expect(preferences.getBool('app_dark_mode'), isTrue);
    expect(find.text('Paramètres'), findsOneWidget);
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.locale?.languageCode, 'fr');
    expect(app.themeMode, ThemeMode.dark);
  });

  testWidgets('client can edit their profile', (tester) async {
    await pumpPharmacyApp(tester);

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

    await tester.tap(find.byKey(const Key('openProfileButton')));
    await tester.pumpAndSettle();
    expect(find.byType(ProfilePage), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('profileNameField')),
      'Updated Client',
    );
    await tester.enterText(
      find.byKey(const Key('profilePasswordField')),
      'new-password-123',
    );
    await tester.ensureVisible(find.byKey(const Key('saveProfileButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('saveProfileButton')));
    await tester.pumpAndSettle();

    expect(find.byType(ProfilePage), findsNothing);
    expect(find.text('Hello, Updated Client'), findsOneWidget);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(HomePage)),
    );
    expect(container.read(sessionProvider)?.name, 'Updated Client');
  });
}
