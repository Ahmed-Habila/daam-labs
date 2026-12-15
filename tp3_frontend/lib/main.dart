import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth/local_ca_trust_stub.dart'
    if (dart.library.io) 'auth/local_ca_trust_io.dart' as local_ca_trust;
import 'auth/auth_page.dart';
import 'auth/session_provider.dart';
import 'auth/session_storage.dart';
import 'cart/cart_provider.dart';
import 'home_page.dart';
import 'products/pharmacist_dashboard.dart';
import 'settings/app_localizations.dart';
import 'settings/app_settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await local_ca_trust.configureLocalCaTrust();
  final preferences = await SharedPreferences.getInstance();
  final sessionStorage = SecureAuthSessionStorage();
  final initialUser = await sessionStorage.restore();
  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        authSessionStorageProvider.overrideWithValue(sessionStorage),
        initialAuthenticatedUserProvider.overrideWithValue(initialUser),
      ],
      child: const PharmacyApp(),
    ),
  );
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
    final settings = ref.watch(appSettingsProvider);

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
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF087F8C),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
      themeMode: settings.isDarkMode ? ThemeMode.dark : ThemeMode.light,
      locale: Locale(settings.languageCode),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: user == null
          ? const AuthPage()
          : user.role == 'pharmacist'
          ? const PharmacistDashboard()
          : const HomePage(),
    );
  }
}
