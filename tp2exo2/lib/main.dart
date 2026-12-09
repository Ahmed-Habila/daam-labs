import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const ProductApp());
}

class ProductApp extends StatelessWidget {
  const ProductApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Product',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color.fromARGB(255, 74, 146, 110)),
        scaffoldBackgroundColor: const Color.fromARGB(255, 245, 242, 228),
        useMaterial3: true,
      ),
      home: const ProductScreen(),
    );
  }
}

class ProductScreen extends StatefulWidget {
  const ProductScreen({super.key});

  @override
  State<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends State<ProductScreen> {
  static const productName = 'Sneakers';
  static const unitPrice = 40.0;
  int _quantity = 1;

  double get _totalPrice => unitPrice * _quantity;

  void _changeQuantity(int change) {
    setState(() {
      _quantity = (_quantity + change).clamp(1, 10);
    });
  }

  void _confirmOrder() {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => OrderSummaryScreen(
          productName: productName,
          unitPrice: unitPrice,
          quantity: _quantity,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sneakers'), centerTitle: false),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          children: [
            const SizedBox(height: 8),
            Text('Unit price: ${unitPrice.toStringAsFixed(0)}'),
            const SizedBox(height: 6),
            _QuantityRow(
              quantity: _quantity,
              onDecrease: _quantity > 1 ? () => _changeQuantity(-1) : null,
              onIncrease: _quantity < 10 ? () => _changeQuantity(1) : null,
            ),
            const SizedBox(height: 6),
            Text('Total: ${_totalPrice.toStringAsFixed(0)}'),
            const SizedBox(height: 42),
            SizedBox(
              height: 40,
              child: FilledButton(
                onPressed: _confirmOrder,
                child: const Text('Confirm'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuantityRow extends StatelessWidget {
  const _QuantityRow({
    required this.quantity,
    required this.onDecrease,
    required this.onIncrease,
  });

  final int quantity;
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Text('Quantity:'),
        const Spacer(),
        IconButton(
          onPressed: onDecrease,
          tooltip: 'Decrease quantity',
          icon: const Icon(Icons.remove, size: 16),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
        ),
        Text('$quantity'),
        IconButton(
          onPressed: onIncrease,
          tooltip: 'Increase quantity',
          icon: const Icon(Icons.add, size: 16),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
        ),
      ],
    );
  }
}

class OrderSummaryScreen extends StatelessWidget {
  const OrderSummaryScreen({
    required this.productName,
    required this.unitPrice,
    required this.quantity,
    super.key,
  });

  final String productName;
  final double unitPrice;
  final int quantity;

  @override
  Widget build(BuildContext context) {
    final totalPrice = unitPrice * quantity;

    return Scaffold(
      appBar: AppBar(title: const Text('Order summary'), centerTitle: false),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          children: [
            const SizedBox(height: 8),
            Text(productName),
            const SizedBox(height: 20),
            Text('Quantity: $quantity'),
            const SizedBox(height: 20),
            Text('Total: ${totalPrice.toStringAsFixed(0)}'),
            const SizedBox(height: 42),
            SizedBox(
              height: 40,
              child: FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Back'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
