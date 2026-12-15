import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_api.dart';
import '../auth/session_provider.dart';
import '../settings/app_localizations.dart';
import '../settings/settings_page.dart';
import '../profile/profile_page.dart';
import 'product_api.dart';

class PharmacistDashboard extends ConsumerStatefulWidget {
  const PharmacistDashboard({super.key});

  @override
  ConsumerState<PharmacistDashboard> createState() =>
      _PharmacistDashboardState();
}

class _PharmacistDashboardState extends ConsumerState<PharmacistDashboard> {
  List<PharmacyProduct> _products = const [];
  bool _isLoading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadProducts());
  }

  Future<void> _loadProducts() async {
    await _reloadProducts();
  }

  Future<bool> _reloadProducts({bool showLoading = true}) async {
    if (!mounted) return false;
    if (showLoading) {
      setState(() {
        _isLoading = true;
        _loadError = null;
      });
    }

    try {
      final products = await ref.read(productApiProvider).fetchProducts();
      if (!mounted) return false;
      setState(() {
        _products = products;
        _loadError = null;
      });
      return true;
    } on ApiException catch (error) {
      if (!mounted) return false;
      setState(() => _loadError = error.message);
      return false;
    } finally {
      if (mounted && showLoading) setState(() => _isLoading = false);
    }
  }

  Future<void> _addProduct() async {
    final input = await showDialog<ProductInput>(
      context: context,
      builder: (_) => const ProductEditorDialog(),
    );
    if (input == null || !mounted) return;
    final user = ref.read(sessionProvider);
    if (user == null) return;

    await _runMutation(
      () => ref.read(productApiProvider).createProduct(user.token, input),
      'productAdded',
    );
  }

  Future<void> _editProduct(PharmacyProduct product) async {
    final input = await showDialog<ProductInput>(
      context: context,
      builder: (_) => ProductEditorDialog(product: product),
    );
    if (input == null || !mounted) return;
    final user = ref.read(sessionProvider);
    if (user == null) return;

    await _runMutation(
      () => ref
          .read(productApiProvider)
          .updateProduct(user.token, product.id, input),
      'productUpdated',
    );
  }

  Future<void> _deleteProduct(PharmacyProduct product) async {
    final strings = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.text('deleteProductQuestion')),
        content: Text(
          strings.text('removeProductQuestion', {'name': product.name}),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(strings.text('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(strings.text('delete')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final user = ref.read(sessionProvider);
    if (user == null) return;

    await _runMutation(() async {
      await ref.read(productApiProvider).deleteProduct(user.token, product.id);
    }, 'productDeleted');
  }

  Future<void> _runMutation(
    Future<void> Function() action,
    String successKey,
  ) async {
    try {
      await action();
      if (!mounted) return;
      final refreshed = await _reloadProducts(showLoading: false);
      if (mounted && refreshed) _showMessage(successKey);
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message, localized: false);
    }
  }

  void _showMessage(String message, {bool localized = true}) {
    final displayedMessage = localized
        ? AppLocalizations.of(context).text(message)
        : message;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(displayedMessage)));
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

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.text('productManagement')),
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
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const SettingsPage()),
              );
            },
            icon: const Icon(Icons.settings_outlined),
          ),
          IconButton(
            tooltip: strings.text('signOut'),
            onPressed: _signOut,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              strings.text('helloName', {'name': user.name}),
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          Expanded(child: _buildProductList()),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addProduct,
        icon: const Icon(Icons.add),
        label: Text(strings.text('addProduct')),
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

    return RefreshIndicator(
      onRefresh: _loadProducts,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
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
          if (_products.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 56),
              child: Center(child: Text(strings.text('noProducts'))),
            ),
          ..._products.map(_buildProductCard),
        ],
      ),
    );
  }

  Widget _buildProductCard(PharmacyProduct product) {
    final strings = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    product.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  tooltip: strings.text('editName', {'name': product.name}),
                  onPressed: () => _editProduct(product),
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: strings.text('deleteName', {'name': product.name}),
                  onPressed: () => _deleteProduct(product),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
            Text(
              product.description.isEmpty
                  ? strings.text('noDescription')
                  : product.description,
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
                Text('${strings.text('availableQuantity')}: ${product.stock}'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class ProductEditorDialog extends StatefulWidget {
  const ProductEditorDialog({super.key, this.product});

  final PharmacyProduct? product;

  @override
  State<ProductEditorDialog> createState() => _ProductEditorDialogState();
}

class _ProductEditorDialogState extends State<ProductEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _priceController;
  late final TextEditingController _stockController;

  @override
  void initState() {
    super.initState();
    final product = widget.product;
    _nameController = TextEditingController(text: product?.name ?? '');
    _descriptionController = TextEditingController(
      text: product?.description ?? '',
    );
    _priceController = TextEditingController(
      text: product?.price.toString() ?? '',
    );
    _stockController = TextEditingController(
      text: product?.stock.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      ProductInput(
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
        price: double.parse(_priceController.text.trim()),
        stock: int.parse(_stockController.text.trim()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final editing = widget.product != null;

    return AlertDialog(
      title: Text(strings.text(editing ? 'editProduct' : 'addProduct')),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                key: const Key('productNameField'),
                controller: _nameController,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: strings.text('productName'),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? strings.text('enterProductName')
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('productDescriptionField'),
                controller: _descriptionController,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: strings.text('productDescription'),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('productPriceField'),
                controller: _priceController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(labelText: strings.text('price')),
                validator: (value) {
                  final price = double.tryParse(value?.trim() ?? '');
                  if (price == null || !price.isFinite || price < 0) {
                    return strings.text('validPrice');
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('productStockField'),
                controller: _stockController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: strings.text('availableQuantity'),
                ),
                validator: (value) {
                  final stock = int.tryParse(value?.trim() ?? '');
                  if (stock == null || stock < 0) {
                    return strings.text('validQuantity');
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(strings.text('cancel')),
        ),
        FilledButton(
          onPressed: _save,
          child: Text(strings.text(editing ? 'saveChanges' : 'addProduct')),
        ),
      ],
    );
  }
}
