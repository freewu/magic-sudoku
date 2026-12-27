import 'package:material_ui/material_ui.dart';

import '../core/app_info.dart';
import '../core/battle_support.dart';
import '../l10n/app_i18n.dart';
import '../state/settings_controller.dart';
import '../sudoku/sudoku_data.dart';
import '../theme/app_theme.dart';
import '../theme/battle_colors.dart';
import 'widgets/battle_color_picker.dart';
import 'widgets/confirm_dialog.dart';
import 'widgets/page_header.dart';
import 'widgets/segmented_selector.dart';
import 'widgets/settings_card.dart';
import 'widgets/triple_tap.dart';
import 'widgets/unlock_code_dialog.dart';

/// 设置页：主题、语言、默认难度、高亮开关、数据管理与关于。
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.controller});

  final SettingsController controller;

  Future<void> _clearBestTimes(BuildContext context) async {
    final bool ok = await showConfirmDialog(
      context,
      title: t.clearBestTimesConfirmTitle,
      body: t.clearBestTimesConfirmBody,
      cancelLabel: t.cancelLabel,
      confirmLabel: t.confirmClearAction,
      destructive: true,
    );
    if (!ok) return;
    await controller.clearBestTimes();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(t.clearedBestToast)));
  }

  Future<void> _resetProgress(BuildContext context) async {
    final bool ok = await showConfirmDialog(
      context,
      title: t.resetProgressConfirmTitle,
      body: t.resetProgressConfirmBody,
      cancelLabel: t.cancelLabel,
      confirmLabel: t.confirmResetAction,
      destructive: true,
    );
    if (!ok) return;
    await controller.resetProgress();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(t.resetProgressToast)));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, Widget? _) {
        return LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double horizontal = constraints.maxWidth >= 720 ? 32 : 18;
            final bool battleSupported =
                controller.battleDebugMode || isBattleModeSupported(context);
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(horizontal, 28, horizontal, 28),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: double.infinity),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      PageHeader(
                        title: t.settingsTitle,
                        subtitle: t.settingsSubtitle,
                      ),
                      const SizedBox(height: 22),
                      _AppearanceCard(controller: controller),
                      const SizedBox(height: 16),
                      _LanguageCard(controller: controller),
                      const SizedBox(height: 16),
                      _GameCard(controller: controller),
                      const SizedBox(height: 16),
                      if (battleSupported) ...<Widget>[
                        _BattleColorsCard(controller: controller),
                        const SizedBox(height: 16),
                      ],
                      _DataCard(
                        onClearBestTimes: () => _clearBestTimes(context),
                        onResetProgress: () => _resetProgress(context),
                      ),
                      const SizedBox(height: 16),
                      _AboutCard(
                        onVersionTripleTap: () =>
                            handleVersionTripleTap(context, controller),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Icon(
                            Icons.lock_outline_rounded,
                            size: 13,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            t.settingsFootnote,
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _AppearanceCard extends StatelessWidget {
  const _AppearanceCard({required this.controller});

  final SettingsController controller;

  @override
  Widget build(BuildContext context) {
    return SettingsCard(
      title: t.settingsAppearance,
      icon: Icons.palette_outlined,
      child: SegmentedSelector<ThemeMode>(
        selected: controller.themeMode,
        onChanged: controller.setThemeMode,
        options: <SelectorOption<ThemeMode>>[
          SelectorOption<ThemeMode>(
            value: ThemeMode.system,
            label: t.themeSystem,
            icon: Icons.brightness_auto_rounded,
            key: const Key('settings-theme-system'),
          ),
          SelectorOption<ThemeMode>(
            value: ThemeMode.light,
            label: t.themeLight,
            icon: Icons.light_mode_outlined,
            key: const Key('settings-theme-light'),
          ),
          SelectorOption<ThemeMode>(
            value: ThemeMode.dark,
            label: t.themeDark,
            icon: Icons.dark_mode_outlined,
            key: const Key('settings-theme-dark'),
          ),
        ],
      ),
    );
  }
}

class _LanguageCard extends StatelessWidget {
  const _LanguageCard({required this.controller});

  final SettingsController controller;

  @override
  Widget build(BuildContext context) {
    final TextStyle labelStyle = TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      color: AppColors.textPrimary,
    );
    return SettingsCard(
      title: t.settingsLanguage,
      icon: Icons.translate_rounded,
      subtitle: t.settingsLanguageHint,
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: AppColors.surfaceHigh,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: AppColors.outline.withValues(alpha: 0.6)),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<AppLanguage>(
            key: const Key('settings-language-select'),
            value: controller.language,
            isExpanded: true,
            dropdownColor: AppColors.surfaceHigher,
            borderRadius: BorderRadius.circular(14),
            icon: Icon(
              Icons.expand_more_rounded,
              color: AppColors.textSecondary,
            ),
            selectedItemBuilder: (BuildContext context) {
              return <Widget>[
                for (final AppLanguage language in AppLanguage.values)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Row(
                      children: <Widget>[
                        Icon(
                          Icons.language_rounded,
                          size: 17,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 9),
                        Flexible(
                          child: Text(
                            language.nativeLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: labelStyle,
                          ),
                        ),
                      ],
                    ),
                  ),
              ];
            },
            items: <DropdownMenuItem<AppLanguage>>[
              for (final AppLanguage language in AppLanguage.values)
                DropdownMenuItem<AppLanguage>(
                  key: Key('settings-language-${language.code}'),
                  value: language,
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          language.nativeLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: language == controller.language
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: language == controller.language
                                ? AppColors.primary
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                      if (language == controller.language)
                        Icon(
                          Icons.check_rounded,
                          size: 18,
                          color: AppColors.primary,
                        ),
                    ],
                  ),
                ),
            ],
            onChanged: (AppLanguage? language) {
              if (language != null) {
                controller.setLanguage(language);
              }
            },
          ),
        ),
      ),
    );
  }
}

class _GameCard extends StatelessWidget {
  const _GameCard({required this.controller});

  final SettingsController controller;

  @override
  Widget build(BuildContext context) {
    final TextStyle labelStyle = TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      color: AppColors.textPrimary,
    );
    final TextStyle hintStyle = TextStyle(
      fontSize: 12.5,
      height: 1.4,
      color: AppColors.textSecondary,
    );
    return SettingsCard(
      title: t.settingsGame,
      icon: Icons.sports_esports_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(t.defaultDifficulty, style: labelStyle),
          const SizedBox(height: 3),
          Text(t.defaultDifficultyHint, style: hintStyle),
          const SizedBox(height: 10),
          SegmentedSelector<Difficulty>(
            selected: controller.defaultDifficulty,
            onChanged: controller.setDefaultDifficulty,
            options: <SelectorOption<Difficulty>>[
              for (final Difficulty difficulty in Difficulty.all)
                SelectorOption<Difficulty>(
                  value: difficulty,
                  label: t.difficultyLabel(difficulty),
                  key: Key('settings-difficulty-${difficulty.code}'),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(color: AppColors.outline.withValues(alpha: 0.55)),
          const SizedBox(height: 6),
          _SettingsSwitch(
            tileKey: const Key('settings-highlight-same'),
            title: t.highlightSame,
            subtitle: t.highlightSameHint,
            value: controller.highlightSame,
            onChanged: controller.setHighlightSame,
          ),
          const SizedBox(height: 6),
          Divider(color: AppColors.outline.withValues(alpha: 0.55)),
          const SizedBox(height: 6),
          _SettingsSwitch(
            tileKey: const Key('settings-highlight-peers'),
            title: t.highlightPeers,
            subtitle: t.highlightPeersHint,
            value: controller.highlightPeers,
            onChanged: controller.setHighlightPeers,
          ),
        ],
      ),
    );
  }
}

class _BattleColorsCard extends StatelessWidget {
  const _BattleColorsCard({required this.controller});

  final SettingsController controller;

  @override
  Widget build(BuildContext context) {
    return SettingsCard(
      title: t.battleColorsTitle,
      icon: Icons.people_alt_outlined,
      subtitle: t.battleColorsHint,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _BattleColorRow(
            player: 1,
            colorValue: controller.battleColor1,
            onChanged: (int value) =>
                controller.setBattleColors(value, controller.battleColor2),
          ),
          const SizedBox(height: 12),
          _BattleColorRow(
            player: 2,
            colorValue: controller.battleColor2,
            onChanged: (int value) =>
                controller.setBattleColors(controller.battleColor1, value),
          ),
        ],
      ),
    );
  }
}

class _BattleColorRow extends StatelessWidget {
  const _BattleColorRow({
    required this.player,
    required this.colorValue,
    required this.onChanged,
  });

  final int player;
  final int colorValue;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final Color accent = battleColorOf(colorValue);
    return Container(
      padding: const EdgeInsets.fromLTRB(13, 11, 13, 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.32)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 11,
                height: 11,
                decoration: BoxDecoration(
                  color: accent,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                t.battlePlayer(player),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  t.battleColorHint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          BattleColorPicker(
            selected: colorValue,
            onChanged: onChanged,
            keyPrefix: 'settings-battle-color-$player',
          ),
        ],
      ),
    );
  }
}

class _SettingsSwitch extends StatelessWidget {
  const _SettingsSwitch({
    required this.tileKey,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final Key tileKey;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile.adaptive(
      key: tileKey,
      contentPadding: EdgeInsets.zero,
      value: value,
      onChanged: onChanged,
      activeTrackColor: AppColors.primary,
      title: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Text(
          subtitle,
          style: TextStyle(
            fontSize: 12.5,
            height: 1.4,
            color: AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _DataCard extends StatelessWidget {
  const _DataCard({
    required this.onClearBestTimes,
    required this.onResetProgress,
  });

  final VoidCallback onClearBestTimes;
  final VoidCallback onResetProgress;

  @override
  Widget build(BuildContext context) {
    return SettingsCard(
      title: t.settingsData,
      icon: Icons.storage_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _DataActionRow(
            title: t.clearBestTimes,
            subtitle: t.clearBestTimesHint,
            buttonKey: const Key('settings-clear-best'),
            buttonLabel: t.confirmClearAction,
            icon: Icons.delete_sweep_outlined,
            destructive: false,
            onPressed: onClearBestTimes,
          ),
          const SizedBox(height: 12),
          Divider(color: AppColors.outline.withValues(alpha: 0.55)),
          const SizedBox(height: 12),
          _DataActionRow(
            title: t.resetProgress,
            subtitle: t.resetProgressHint,
            buttonKey: const Key('settings-reset-progress'),
            buttonLabel: t.confirmResetAction,
            icon: Icons.restart_alt_rounded,
            destructive: true,
            onPressed: onResetProgress,
          ),
        ],
      ),
    );
  }
}

class _DataActionRow extends StatelessWidget {
  const _DataActionRow({
    required this.title,
    required this.subtitle,
    required this.buttonKey,
    required this.buttonLabel,
    required this.icon,
    required this.destructive,
    required this.onPressed,
  });

  final String title;
  final String subtitle;
  final Key buttonKey;
  final String buttonLabel;
  final IconData icon;
  final bool destructive;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final Color accent = destructive
        ? AppColors.error
        : AppColors.textSecondary;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.4,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        OutlinedButton.icon(
          key: buttonKey,
          onPressed: onPressed,
          icon: Icon(icon, size: 16),
          label: Text(buttonLabel),
          style: OutlinedButton.styleFrom(
            foregroundColor: accent,
            side: BorderSide(color: accent.withValues(alpha: 0.45)),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(11),
            ),
            textStyle: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _AboutCard extends StatelessWidget {
  const _AboutCard({required this.onVersionTripleTap});

  final VoidCallback onVersionTripleTap;

  @override
  Widget build(BuildContext context) {
    return SettingsCard(
      title: t.settingsAbout,
      icon: Icons.info_outline_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            t.aboutDescription,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.55,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          _InfoRow(
            label: t.aboutVersion,
            value: TripleTapDetector(
              key: const Key('settings-version-trigger'),
              onTripleTap: onVersionTripleTap,
              child: Text(
                'v$kAppVersion',
                key: const Key('settings-version'),
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final Widget value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        SizedBox(
          width: 76,
          child: Text(
            label,
            style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(child: value),
      ],
    );
  }
}
