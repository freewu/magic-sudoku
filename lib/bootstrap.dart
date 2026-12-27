import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'l10n/app_language.dart';
import 'services/settings_store.dart';
import 'state/settings_controller.dart';

/// 共享启动流程：加载设置并启动界面。
///
/// [onStarted] 供桌面端在界面启动后初始化托盘等平台能力。
/// 移动端入口不传该回调，从而避免把桌面专用依赖打进移动端 AOT 产物。
Future<void> bootstrap({
  FutureOr<void> Function(SettingsController controller)? onStarted,
}) async {
  WidgetsFlutterBinding.ensureInitialized();
  final SettingsStore store = SettingsStore();
  final Locale locale = WidgetsBinding.instance.platformDispatcher.locale;
  final SettingsController controller = await SettingsController.load(
    store: store,
    systemLanguage: AppLanguage.fromLocale(locale),
  );
  runApp(MagicSudokuApp(controller: controller));
  if (onStarted != null) {
    unawaited(Future<void>.sync(() => onStarted(controller)));
  }
}
