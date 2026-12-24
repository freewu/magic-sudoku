import 'dart:async';

import 'package:flutter/material.dart';

import 'app.dart';
import 'l10n/app_language.dart';
import 'services/settings_store.dart';
import 'services/tray_service.dart';
import 'state/settings_controller.dart';

TrayService? _trayService;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final SettingsStore store = SettingsStore();
  final Locale locale = WidgetsBinding.instance.platformDispatcher.locale;
  final SettingsController controller = await SettingsController.load(
    store: store,
    systemLanguage: AppLanguage.fromLocale(locale),
  );
  runApp(MagicSudokuApp(controller: controller));
  // 保留顶层引用，避免托盘图标随服务对象被回收。
  _trayService = TrayService(controller: controller);
  unawaited(_trayService!.init());
}
