import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:tray_manager/tray_manager.dart';

import '../core/app_info.dart';
import '../l10n/app_i18n.dart';
import '../state/settings_controller.dart';
import 'window_lifecycle_service.dart';

/// 桌面端系统托盘：提供版本号、显示窗体、外观、界面语言与退出入口。
///
/// 使用 `tray_manager` 新版原生 API（`TrayIcon` / `Menu` / `MenuItem`），
/// 每个菜单项都带有对应的小图标。设置变化时重建菜单与文案，并复用
/// [SettingsController] 的持久化逻辑；窗口关闭时隐藏到托盘。
class TrayService {
  TrayService({required this.controller});

  final SettingsController controller;
  final WindowLifecycleService _windowLifecycle = WindowLifecycleService();

  TrayIcon? _trayIcon;
  Menu? _menu;
  Image? _appIcon;
  final Map<String, Image> _icons = <String, Image>{};
  bool _initialized = false;
  bool _rebuildScheduled = false;
  bool _disposed = false;

  static bool get isDesktop =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.linux ||
          defaultTargetPlatform == TargetPlatform.macOS);

  Future<void> init() async {
    if (_initialized || _disposed || !isDesktop) return;
    try {
      if (!TrayManager.instance.isSupported()) return;
      _initialized = true;
      // 启动时 app 尚未完成首帧构建，先同步全局语言，保证首版菜单文案正确。
      applyAppLanguage(controller.language);
      controller.addListener(_handleControllerChanged);

      final TrayIcon? tray = TrayIcon.create();
      if (tray == null) return;
      _trayIcon = tray;

      _appIcon = ImageAsset.fromAsset('assets/icon/app_icon.png');
      if (_appIcon != null) tray.icon = _appIcon;
      tray.setTooltip(t.appTitle);
      _applyMenu();
      // 原生事件监听只会在首个监听器注册时启用，右键弹出菜单依赖该监听链路。
      tray.addListener((TrayIconEvent _) {});
      tray.setContextMenuTrigger(ContextMenuTrigger.rightClicked);
      tray.setVisible(true);
      // 托盘就绪后再接管窗口关闭，避免托盘不可用时隐藏窗口导致无法找回。
      await _windowLifecycle.attach();
    } catch (error) {
      debugPrint('TrayService init failed: $error');
    }
  }

  void _handleControllerChanged() {
    if (_rebuildScheduled || _disposed) return;
    _rebuildScheduled = true;
    // 点击原生菜单项时先让菜单关闭，再重建菜单，避免在事件回调中销毁当前项。
    Future<void>.delayed(Duration.zero, () {
      _rebuildScheduled = false;
      if (_disposed || !_initialized) return;
      applyAppLanguage(controller.language);
      _trayIcon?.setTooltip(t.appTitle);
      _applyMenu();
    });
  }

  void _applyMenu() {
    final TrayIcon? tray = _trayIcon;
    if (tray == null) return;
    final Menu? menu = Menu.create();
    if (menu == null) return;

    _addVersionItem(menu);
    _addShowWindowItem(menu);
    _addAppearanceItem(menu);
    _addLanguageItem(menu);
    _addQuitItem(menu);

    final Menu? old = _menu;
    _menu = menu;
    tray.setContextMenu(menu);
    old?.dispose();
  }

  void _addShowWindowItem(Menu menu) {
    final MenuItem? item = MenuItem.createWithLabelAndType(
      t.trayShowWindow,
      MenuItemType.normal,
    );
    if (item == null) return;
    item.addListener((MenuEvent event) {
      if (event is MenuItemClickedEvent) {
        _windowLifecycle.show();
      }
    });
    menu.addItem(item);
    _setIcon(item, 'show_window.png');
  }

  void _addAppearanceItem(Menu menu) {
    final Menu? submenu = Menu.create();
    if (submenu == null) return;
    final List<(ThemeMode, String, String)> entries =
        <(ThemeMode, String, String)>[
          (ThemeMode.system, t.themeSystem, 'theme_system.png'),
          (ThemeMode.light, t.themeLight, 'theme_light.png'),
          (ThemeMode.dark, t.themeDark, 'theme_dark.png'),
        ];
    for (final (ThemeMode mode, String label, String iconFile) in entries) {
      final MenuItem? item = MenuItem.createWithLabelAndType(
        label,
        MenuItemType.radio,
      );
      if (item == null) continue;
      item.radioGroup = 1;
      item.state = controller.themeMode == mode
          ? MenuItemState.checked
          : MenuItemState.unchecked;
      item.addListener((MenuEvent event) {
        if (event is MenuItemClickedEvent) {
          unawaited(controller.setThemeMode(mode));
        }
      });
      // 原生菜单项只有在加入菜单后才拥有平台控件，图标必须在 addItem 之后设置。
      submenu.addItem(item);
      _setIcon(item, iconFile);
    }
    _addSubmenuRoot(menu, submenu, t.settingsAppearance, 'appearance.png');
  }

  void _addLanguageItem(Menu menu) {
    final Menu? submenu = Menu.create();
    if (submenu == null) return;
    for (final AppLanguage language in AppLanguage.values) {
      final MenuItem? item = MenuItem.createWithLabelAndType(
        language.nativeLabel,
        MenuItemType.radio,
      );
      if (item == null) continue;
      item.radioGroup = 2;
      item.state = controller.language == language
          ? MenuItemState.checked
          : MenuItemState.unchecked;
      item.addListener((MenuEvent event) {
        if (event is MenuItemClickedEvent) {
          unawaited(controller.setLanguage(language));
        }
      });
      submenu.addItem(item);
      _setIcon(item, _languageIcon(language));
    }
    _addSubmenuRoot(menu, submenu, t.settingsLanguage, 'language.png');
  }

  void _addSubmenuRoot(Menu menu, Menu submenu, String label, String iconFile) {
    final MenuItem? root = MenuItem.createWithLabelAndType(
      label,
      MenuItemType.submenu,
    );
    if (root == null) return;
    // Windows 下带子菜单的项以子菜单句柄作为菜单 ID，先以普通项加入并设置图标，
    // 再挂载子菜单；SetSubmenu 会重建菜单项并沿用已生成的图标位图。
    menu.addItem(root);
    _setIcon(root, iconFile);
    root.submenu = submenu;
  }

  void _addQuitItem(Menu menu) {
    final MenuItem? item = MenuItem.createWithLabelAndType(
      t.trayQuit,
      MenuItemType.normal,
    );
    if (item == null) return;
    item.addListener((MenuEvent event) {
      if (event is MenuItemClickedEvent) {
        _windowLifecycle.quit();
      }
    });
    menu.addItem(item);
    _setIcon(item, 'quit.png');
  }

  void _addVersionItem(Menu menu) {
    final MenuItem? item = MenuItem.createWithLabelAndType(
      '${t.trayVersion} $kAppVersion',
      MenuItemType.normal,
    );
    if (item == null) return;
    item.isEnabled = false;
    menu.addItem(item);
    _setIcon(item, 'version.png');
  }

  String _languageIcon(AppLanguage language) => switch (language) {
    AppLanguage.zhHans => 'lang_zh_hans.png',
    AppLanguage.zhHant => 'lang_zh_hant.png',
    AppLanguage.en => 'lang_en.png',
    AppLanguage.ja => 'lang_ja.png',
    AppLanguage.es => 'lang_es.png',
  };

  void _setIcon(MenuItem item, String fileName) {
    final Image? icon = _icon(fileName);
    if (icon != null) item.icon = icon;
  }

  Image? _icon(String fileName) {
    final Image? existing = _icons[fileName];
    if (existing != null) return existing;
    final Image? icon = ImageAsset.fromAsset('assets/icon/tray/$fileName');
    if (icon != null) _icons[fileName] = icon;
    return icon;
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    if (_initialized) controller.removeListener(_handleControllerChanged);
    _windowLifecycle.dispose();
    final TrayIcon? tray = _trayIcon;
    if (tray != null) {
      try {
        tray.setVisible(false);
      } catch (_) {
        // 退出阶段原生层可能已释放，忽略即可。
      }
      tray.dispose();
    }
    _menu?.dispose();
    _appIcon?.dispose();
    for (final Image icon in _icons.values) {
      icon.dispose();
    }
    _icons.clear();
  }
}
