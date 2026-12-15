import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_api.dart';
import '../auth/session_provider.dart';
import '../settings/app_localizations.dart';
import 'order_api.dart';

class OrderHistoryPage extends ConsumerStatefulWidget {
  const OrderHistoryPage({super.key});

  @override
  ConsumerState<OrderHistoryPage> createState() => _OrderHistoryPageState();
}

class _OrderHistoryPageState extends ConsumerState<OrderHistoryPage> {
  List<ClientOrder> _orders = const [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadOrders());
  }

  Future<void> _loadOrders() async {
    final user = ref.read(sessionProvider);
    if (!mounted || user == null) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final orders = await ref
          .read(orderApiProvider)
          .fetchOrders(token: user.token);
      if (!mounted) return;
      setState(() {
        _orders = orders;
        _errorMessage = null;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(strings.text('orderHistory'))),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    final strings = AppLocalizations.of(context);
    if (_isLoading && _orders.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_errorMessage != null && _orders.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _loadOrders,
                child: Text(strings.text('tryAgain')),
              ),
            ],
          ),
        ),
      );
    }
    if (_orders.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadOrders,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(height: 180),
            Icon(Icons.receipt_long_outlined, size: 48),
            SizedBox(height: 16),
            Center(child: Text(strings.text('noOrders'))),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadOrders,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_errorMessage != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                _errorMessage!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          ..._orders.map(_buildOrderCard),
        ],
      ),
    );
  }

  Widget _buildOrderCard(ClientOrder order) {
    final strings = AppLocalizations.of(context);
    final date = order.createdAt;
    final dateLabel = date == null
        ? strings.text('dateUnavailable')
        : '${MaterialLocalizations.of(context).formatFullDate(date.toLocal())} '
              'at ${TimeOfDay.fromDateTime(date.toLocal()).format(context)}';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.text('orderNumber', {'id': _shortOrderId(order.id)}),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(dateLabel),
              ],
            ),
            const Divider(height: 24),
            ...order.items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: Text(item.productName)),
                    const SizedBox(width: 8),
                    Text(
                      strings.text('orderQuantityPrice', {
                        'quantity': item.quantity,
                        'price': item.unitPrice.toStringAsFixed(2),
                      }),
                    ),
                  ],
                ),
              ),
            ),
            const Divider(height: 20),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                strings.text('total', {
                  'amount': order.totalPrice.toStringAsFixed(2),
                }),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _shortOrderId(String id) {
    return id.length <= 8 ? id : id.substring(id.length - 8);
  }
}
