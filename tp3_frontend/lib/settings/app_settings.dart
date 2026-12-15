import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw StateError('SharedPreferences must be initialized in main.'),
);

final appSettingsProvider =
    NotifierProvider<AppSettingsController, AppSettings>(
      AppSettingsController.new,
    );

class AppSettings {
  const AppSettings({required this.languageCode, required this.isDarkMode});

  final String languageCode;
  final bool isDarkMode;

  AppSettings copyWith({String? languageCode, bool? isDarkMode}) {
    return AppSettings(
      languageCode: languageCode ?? this.languageCode,
      isDarkMode: isDarkMode ?? this.isDarkMode,
    );
  }
}

class AppSettingsController extends Notifier<AppSettings> {
  static const _languageKey = 'app_language';
  static const _darkModeKey = 'app_dark_mode';

  @override
  AppSettings build() {
    final preferences = ref.watch(sharedPreferencesProvider);
    final savedLanguage = preferences.getString(_languageKey);
    return AppSettings(
      languageCode: savedLanguage == 'fr' ? 'fr' : 'en',
      isDarkMode: preferences.getBool(_darkModeKey) ?? false,
    );
  }

  Future<void> setLanguage(String languageCode) async {
    if (languageCode != 'en' && languageCode != 'fr') {
      throw ArgumentError.value(languageCode, 'languageCode');
    }
    await ref
        .read(sharedPreferencesProvider)
        .setString(_languageKey, languageCode);
    state = state.copyWith(languageCode: languageCode);
  }

  Future<void> setDarkMode(bool enabled) async {
    await ref.read(sharedPreferencesProvider).setBool(_darkModeKey, enabled);
    state = state.copyWith(isDarkMode: enabled);
  }
}
