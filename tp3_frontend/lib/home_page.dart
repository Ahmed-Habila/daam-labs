import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth/auth_api.dart';
import 'auth/session_provider.dart';
import 'cart/cart_provider.dart';
import 'cart/shopping_cart_page.dart';
import 'products/product_api.dart';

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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadProducts());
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

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(sessionProvider)!;
    final cart = ref.watch(cartProvider);
    final cartQuantity = cart.fold<int>(0, (sum, line) => sum + line.quantity);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Medicines'),
        actions: [
          Badge(
            isLabelVisible: cartQuantity > 0,
            label: Text('$cartQuantity'),
            child: IconButton(
              key: const Key('openCartButton'),
              tooltip: 'Shopping cart',
              onPressed: _openCart,
              icon: const Icon(Icons.shopping_cart_outlined),
            ),
          ),
          IconButton(
            tooltip: 'Sign out',
            onPressed: () => ref.read(sessionProvider.notifier).logout(),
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
                  'Hello, ${user.name}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Text(
                  'Signed in as ${user.role} · Account ID: ${user.id}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                TextField(
                  key: const Key('productSearchField'),
                  controller: _searchController,
                  onChanged: (value) => setState(() => _searchQuery = value),
                  decoration: InputDecoration(
                    labelText: 'Search medicines',
                    hintText: 'Search by name or description',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchQuery.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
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
                child: const Text('Try again'),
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
                      ? 'No medicines are available right now.'
                      : 'No medicines match your search.',
                ),
              ),
            ),
          ...products.map(_buildProductCard),
        ],
      ),
    );
  }

  Widget _buildProductCard(PharmacyProduct product) {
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
                  Text('Price: \$${product.price.toStringAsFixed(2)}'),
                  Text('Available: ${product.stock}'),
                ],
              ),
              const SizedBox(height: 8),
              const Align(
                alignment: Alignment.centerRight,
                child: Text('View details'),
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
    final cartQuantity = ref
        .watch(cartProvider)
        .where((line) => line.product.id == product.id)
        .fold<int>(0, (sum, line) => sum + line.quantity);
    final canAddToCart = cartQuantity < product.stock;

    return Scaffold(
      appBar: AppBar(title: const Text('Medicine details')),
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
                    'Description',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    product.description.isEmpty
                        ? 'No description available.'
                        : product.description,
                  ),
                  const SizedBox(height: 20),
                  Text('Price', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text('\$${product.price.toStringAsFixed(2)}'),
                  const SizedBox(height: 20),
                  Text(
                    'Available quantity',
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
                                    '${product.name} added to cart '
                                    '(quantity ${cartQuantity + 1}).',
                                  ),
                                ),
                              );
                          }
                        : null,
                    icon: const Icon(Icons.add_shopping_cart),
                    label: Text(
                      product.stock == 0
                          ? 'Out of stock'
                          : canAddToCart
                          ? 'Add to cart'
                          : 'Stock limit reached',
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
