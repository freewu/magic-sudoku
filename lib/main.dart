import 'package:flutter/material.dart';

import 'app.dart';
import 'l10n/app_language.dart';
import 'services/settings_store.dart';
import 'state/settings_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final SettingsStore store = SettingsStore();
  final Locale locale = WidgetsBinding.instance.platformDispatcher.locale;
  final SettingsController controller = await SettingsController.load(
    store: store,
    systemLanguage: AppLanguage.fromLocale(locale),
  );
  runApp(MagicSudokuApp(controller: controller));
}
