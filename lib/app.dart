import 'package:material_ui/material_ui.dart';

import 'l10n/app_i18n.dart';
import 'state/settings_controller.dart';
import 'theme/app_theme.dart';
import 'ui/home_page.dart';

/// 应用根组件：监听 [SettingsController]，同步全局配色与语言后重建。
class MagicSudokuApp extends StatelessWidget {
  const MagicSudokuApp({super.key, required this.controller});

  final SettingsController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, Widget? _) {
        final ThemeMode mode = controller.themeMode;
        final Brightness platform =
            WidgetsBinding.instance.platformDispatcher.platformBrightness;
        final bool dark = switch (mode) {
          ThemeMode.dark => true,
          ThemeMode.light => false,
          ThemeMode.system => platform == Brightness.dark,
        };
        final AppPalette palette = dark ? kDarkPalette : kLightPalette;

        // 先更新全局入口，再构建页面，保证所有组件读到同一套配色与文案。
        AppColors.apply(palette);
        applyAppLanguage(controller.language);

        return MaterialApp(
          title: t.appTitle,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.of(palette),
          home: HomePage(controller: controller),
        );
      },
    );
  }
}
