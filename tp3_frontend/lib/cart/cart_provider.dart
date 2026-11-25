import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../products/product_api.dart';

final cartProvider = NotifierProvider<CartController, List<CartLine>>(
  CartController.new,
);

class CartLine {
  const CartLine({required this.product, required this.quantity});

  final PharmacyProduct product;
  final int quantity;

  double get subtotal => product.price * quantity;

  CartLine withQuantity(int value) {
    return CartLine(product: product, quantity: value);
  }
}

class CartController extends Notifier<List<CartLine>> {
  @override
  List<CartLine> build() => const [];

  void addProduct(PharmacyProduct product) {
    if (product.stock < 1) return;
    final index = state.indexWhere((line) => line.product.id == product.id);
    if (index < 0) {
      state = [...state, CartLine(product: product, quantity: 1)];
      return;
    }

    final line = state[index];
    if (line.quantity >= product.stock) return;
    state = [
      for (var i = 0; i < state.length; i++)
        if (i == index) line.withQuantity(line.quantity + 1) else state[i],
    ];
  }

  void increment(String productId) {
    _changeQuantity(productId, 1);
  }

  void decrement(String productId) {
    _changeQuantity(productId, -1);
  }

  void removeProduct(String productId) {
    state = state.where((line) => line.product.id != productId).toList();
  }

  void clear() {
    state = const [];
  }

  void _changeQuantity(String productId, int change) {
    final index = state.indexWhere((line) => line.product.id == productId);
    if (index < 0) return;

    final line = state[index];
    final quantity = line.quantity + change;
    if (quantity < 1 || quantity > line.product.stock) return;
    state = [
      for (var i = 0; i < state.length; i++)
        if (i == index) line.withQuantity(quantity) else state[i],
    ];
  }
}
