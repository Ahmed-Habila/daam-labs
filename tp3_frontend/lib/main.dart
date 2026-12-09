import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth/auth_page.dart';
import 'auth/session_provider.dart';
import 'cart/cart_provider.dart';
import 'home_page.dart';
import 'products/pharmacist_dashboard.dart';

void main() {
  runApp(const ProviderScope(child: PharmacyApp()));
}

class PharmacyApp extends ConsumerWidget {
  const PharmacyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(sessionProvider, (previous, next) {
      if (previous != null && next == null) {
        ref.read(cartProvider.notifier).clear();
      }
    });
    final user = ref.watch(sessionProvider);

    return MaterialApp(
      title: 'Pharmacy',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF087F8C),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
      home: user == null
          ? const AuthPage()
          : user.role == 'pharmacist'
          ? const PharmacistDashboard()
          : const HomePage(),
    );
  }
}
