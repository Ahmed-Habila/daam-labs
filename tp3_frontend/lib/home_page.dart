import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth/auth_api.dart';
import 'auth/session_provider.dart';
import 'cart/cart_provider.dart';
import 'cart/order_history_page.dart';
import 'cart/shopping_cart_page.dart';
import 'products/product_api.dart';
import 'settings/app_localizations.dart';
import 'settings/product_search_storage.dart';
import 'settings/settings_page.dart';
import 'profile/profile_page.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  final _searchController = TextEditingController();
  List<PharmacyProduct> _products = const [];
  bool _isLoading = true;
  String? _loadError;
  String _searchQuery = '';
  bool _searchEdited = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadProducts();
      _restoreSearchQuery();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadProducts() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    try {
      final products = await ref.read(productApiProvider).fetchProducts();
      if (!mounted) return;
      setState(() {
        _products = products;
        _loadError = null;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _loadError = error.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _restoreSearchQuery() async {
    final user = ref.read(sessionProvider);
    if (user == null) return;
    try {
      final savedQuery = await ref
          .read(productSearchStorageProvider)
          .read(user.id);
      if (!mounted || _searchEdited || savedQuery == null) return;
      _searchController.value = TextEditingValue(
        text: savedQuery,
        selection: TextSelection.collapsed(offset: savedQuery.length),
      );
      setState(() => _searchQuery = savedQuery);
    } catch (_) {
      if (mounted) _showSearchStorageError();
    }
  }

  Future<void> _saveSearchQuery(String query) async {
    final user = ref.read(sessionProvider);
    if (user == null) return;
    try {
      await ref.read(productSearchStorageProvider).write(user.id, query);
    } catch (_) {
      if (mounted) _showSearchStorageError();
    }
  }

  void _showSearchStorageError() {
    final strings = AppLocalizations.of(context);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(strings.text('searchSaveError'))));
  }

  void _onSearchChanged(String value) {
    setState(() {
      _searchEdited = true;
      _searchQuery = value;
    });
    unawaited(_saveSearchQuery(value));
  }

  void _openSettings() {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const SettingsPage()));
  }

  List<PharmacyProduct> get _filteredProducts {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return _products;
    return _products
        .where(
          (product) =>
              product.name.toLowerCase().contains(query) ||
              product.description.toLowerCase().contains(query),
        )
        .toList(growable: false);
  }

  void _openProduct(PharmacyProduct product) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProductDetailsPage(product: product),
      ),
    );
  }

  Future<void> _openCart() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const ShoppingCartPage()),
    );
    if (mounted) await _loadProducts();
  }

  void _openOrderHistory() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const OrderHistoryPage()),
    );
  }

  Future<void> _signOut() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(sessionProvider.notifier).logout();
    } on ApiException catch (error) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final user = ref.watch(sessionProvider)!;
    final cart = ref.watch(cartProvider);
    final cartQuantity = cart.fold<int>(0, (sum, line) => sum + line.quantity);

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.text('medicines')),
        actions: [
          IconButton(
            key: const Key('openProfileButton'),
            tooltip: strings.text('profile'),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const ProfilePage()),
              );
            },
            icon: user.profileImageUrl == null
                ? const Icon(Icons.account_circle_outlined)
                : CircleAvatar(
                    radius: 12,
                    backgroundImage: NetworkImage(
                      ref
                          .read(authApiProvider)
                          .profileImageUri(user.profileImageUrl!)
                          .toString(),
                    ),
                  ),
          ),
          IconButton(
            key: const Key('openSettingsButton'),
            tooltip: strings.text('settings'),
            onPressed: _openSettings,
            icon: const Icon(Icons.settings_outlined),
          ),
          IconButton(
            key: const Key('openOrderHistoryButton'),
            tooltip: strings.text('orderHistory'),
            onPressed: _openOrderHistory,
            icon: const Icon(Icons.receipt_long_outlined),
          ),
          Badge(
            isLabelVisible: cartQuantity > 0,
            label: Text('$cartQuantity'),
            child: IconButton(
              key: const Key('openCartButton'),
              tooltip: strings.text('shoppingCart'),
              onPressed: _openCart,
              icon: const Icon(Icons.shopping_cart_outlined),
            ),
          ),
          IconButton(
            tooltip: strings.text('signOut'),
            onPressed: _signOut,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  strings.text('helloName', {'name': user.name}),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Text(
                  strings.text('signedInAs', {
                    'role': user.role,
                    'id': user.id,
                  }),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                TextField(
                  key: const Key('productSearchField'),
                  controller: _searchController,
                  onChanged: _onSearchChanged,
                  decoration: InputDecoration(
                    labelText: strings.text('searchMedicines'),
                    hintText: strings.text('searchHint'),
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchQuery.isEmpty
                        ? null
                        : IconButton(
                            tooltip: strings.text('clearSearch'),
                            onPressed: () {
                              _searchController.clear();
                              _onSearchChanged('');
                            },
                            icon: const Icon(Icons.clear),
                          ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: _buildProductList()),
        ],
      ),
    );
  }

  Widget _buildProductList() {
    final strings = AppLocalizations.of(context);
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_loadError != null && _products.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_loadError!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _loadProducts,
                child: Text(strings.text('tryAgain')),
              ),
            ],
          ),
        ),
      );
    }

    final products = _filteredProducts;
    return RefreshIndicator(
      onRefresh: _loadProducts,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          if (_loadError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                _loadError!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          if (products.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 48),
              child: Center(
                child: Text(
                  _searchQuery.isEmpty
                      ? strings.text('noMedicines')
                      : strings.text('noSearchResults'),
                ),
              ),
            ),
          ...products.map(_buildProductCard),
        ],
      ),
    );
  }

  Widget _buildProductCard(PharmacyProduct product) {
    final strings = AppLocalizations.of(context);
    return Card(
      child: InkWell(
        key: Key('product-${product.id}'),
        borderRadius: BorderRadius.circular(12),
        onTap: () => _openProduct(product),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                product.name,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 16,
                runSpacing: 4,
                children: [
                  Text(
                    '${strings.text('price')}: '
                    '\$${product.price.toStringAsFixed(2)}',
                  ),
                  Text(strings.text('available', {'quantity': product.stock})),
                ],
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: Text(strings.text('viewDetails')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ProductDetailsPage extends ConsumerWidget {
  const ProductDetailsPage({required this.product, super.key});

  final PharmacyProduct product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final cartQuantity = ref
        .watch(cartProvider)
        .where((line) => line.product.id == product.id)
        .fold<int>(0, (sum, line) => sum + line.quantity);
    final canAddToCart = cartQuantity < product.stock;

    return Scaffold(
      appBar: AppBar(title: Text(strings.text('medicineDetails'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    strings.text('description'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    product.description.isEmpty
                        ? strings.text('noDescriptionAvailable')
                        : product.description,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    strings.text('price'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text('\$${product.price.toStringAsFixed(2)}'),
                  const SizedBox(height: 20),
                  Text(
                    strings.text('availableQuantity'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text('${product.stock}'),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: canAddToCart
                        ? () {
                            ref.read(cartProvider.notifier).addProduct(product);
                            ScaffoldMessenger.of(context)
                              ..hideCurrentSnackBar()
                              ..showSnackBar(
                                SnackBar(
                                  content: Text(
                                    strings.text('addedToCart', {
                                      'name': product.name,
                                      'quantity': cartQuantity + 1,
                                    }),
                                  ),
                                ),
                              );
                          }
                        : null,
                    icon: const Icon(Icons.add_shopping_cart),
                    label: Text(
                      product.stock == 0
                          ? strings.text('outOfStock')
                          : canAddToCart
                          ? strings.text('addToCart')
                          : strings.text('stockLimitReached'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
