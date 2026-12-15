import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_localizations.dart';
import 'app_settings.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  Future<void> _save(
    BuildContext context,
    Future<void> Function() update,
  ) async {
    try {
      await update();
    } catch (error) {
      if (!context.mounted) return;
      final strings = AppLocalizations.of(context);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(strings.text('settingsSaveError'))),
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final settings = ref.watch(appSettingsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(strings.text('settings'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            strings.text('language'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            key: const Key('languageSelector'),
            initialValue: settings.languageCode,
            decoration: InputDecoration(labelText: strings.text('language')),
            items: [
              DropdownMenuItem(
                value: 'en',
                child: Text(strings.text('english')),
              ),
              DropdownMenuItem(
                value: 'fr',
                child: Text(strings.text('french')),
              ),
            ],
            onChanged: (languageCode) {
              if (languageCode == null) return;
              _save(
                context,
                () => ref
                    .read(appSettingsProvider.notifier)
                    .setLanguage(languageCode),
              );
            },
          ),
          const SizedBox(height: 24),
          Text(
            strings.text('appearance'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          SwitchListTile(
            key: const Key('darkModeSwitch'),
            contentPadding: EdgeInsets.zero,
            title: Text(strings.text('darkMode')),
            subtitle: Text(strings.text('darkModeDescription')),
            value: settings.isDarkMode,
            onChanged: (enabled) {
              _save(
                context,
                () =>
                    ref.read(appSettingsProvider.notifier).setDarkMode(enabled),
              );
            },
          ),
        ],
      ),
    );
  }
}
