import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_api.dart';
import '../auth/session_provider.dart';
import '../settings/app_localizations.dart';
import 'cart_provider.dart';
import 'order_api.dart';

class ShoppingCartPage extends ConsumerStatefulWidget {
  const ShoppingCartPage({super.key});

  @override
  ConsumerState<ShoppingCartPage> createState() => _ShoppingCartPageState();
}

class _ShoppingCartPageState extends ConsumerState<ShoppingCartPage> {
  bool _isSubmitting = false;
  String? _errorMessage;
  PlacedOrder? _placedOrder;

  Future<void> _placeOrder() async {
    final lines = ref.read(cartProvider);
    final user = ref.read(sessionProvider);
    if (lines.isEmpty || user == null) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
      _placedOrder = null;
    });

    try {
      final order = await ref
          .read(orderApiProvider)
          .placeOrder(
            token: user.token,
            items: lines
                .map(
                  (line) => OrderItemInput(
                    productId: line.product.id,
                    quantity: line.quantity,
                  ),
                )
                .toList(growable: false),
          );
      ref.read(cartProvider.notifier).clear();
      if (mounted) setState(() => _placedOrder = order);
    } on ApiException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final lines = ref.watch(cartProvider);
    final total = lines.fold<double>(0, (sum, line) => sum + line.subtotal);

    return Scaffold(
      appBar: AppBar(title: Text(strings.text('shoppingCart'))),
      body: Column(
        children: [
          if (_errorMessage != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.errorContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(_errorMessage!),
            ),
          if (_placedOrder case final order?)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(strings.text('orderPlaced', {'id': order.id})),
            ),
          Expanded(
            child: lines.isEmpty
                ? Center(child: Text(strings.text('cartEmpty')))
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: lines.map(_buildCartItem).toList(),
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    strings.text('total', {'amount': total.toStringAsFixed(2)}),
                    key: const Key('cartTotal'),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: lines.isEmpty || _isSubmitting
                        ? null
                        : _placeOrder,
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(strings.text('placeOrder')),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCartItem(CartLine line) {
    final strings = AppLocalizations.of(context);
    final product = line.product;
    final cart = ref.read(cartProvider.notifier);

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
                  tooltip: strings.text('removeFromCart', {
                    'name': product.name,
                  }),
                  onPressed: () => cart.removeProduct(product.id),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
            Text(
              strings.text('eachPrice', {
                'price': '\$${product.price.toStringAsFixed(2)}',
              }),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                IconButton(
                  key: Key('decrease-${product.id}'),
                  tooltip: strings.text('decreaseQuantity', {
                    'name': product.name,
                  }),
                  onPressed: line.quantity <= 1
                      ? null
                      : () => cart.decrement(product.id),
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Text(
                  '${line.quantity}',
                  key: Key('quantity-${product.id}'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                IconButton(
                  key: Key('increase-${product.id}'),
                  tooltip: strings.text('increaseQuantity', {
                    'name': product.name,
                  }),
                  onPressed: line.quantity >= product.stock
                      ? null
                      : () => cart.increment(product.id),
                  icon: const Icon(Icons.add_circle_outline),
                ),
                const Spacer(),
                Text(
                  strings.text('subtotal', {
                    'amount': line.subtotal.toStringAsFixed(2),
                  }),
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
