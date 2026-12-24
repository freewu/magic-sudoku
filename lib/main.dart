import 'dart:async';

import 'bootstrap.dart';
import 'services/tray_service.dart';
import 'state/settings_controller.dart';

TrayService? _trayService;

Future<void> main() => bootstrap(
  onStarted: (SettingsController controller) {
    // 保留顶层引用，避免托盘图标随服务对象被回收。
    _trayService = TrayService(controller: controller);
    return _trayService!.init();
  },
);
