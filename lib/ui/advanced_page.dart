import 'package:flutter/material.dart';

import '../l10n/app_i18n.dart';
import '../state/settings_controller.dart';
import '../sudoku/sudoku_data.dart';
import '../sudoku/sudoku_logic.dart';
import '../sudoku/variant_data.dart';
import '../theme/app_theme.dart';
import 'game_page.dart';
import 'widgets/confirm_dialog.dart';
import 'widgets/page_header.dart';
import 'widgets/segmented_selector.dart';

/// 高阶页：十三种 9×9 变体数独入口。
class AdvancedPage extends StatelessWidget {
  const AdvancedPage({super.key, required this.controller});

  final SettingsController controller;

  Color _accentOf(SudokuVariant variant) => switch (variant) {
    SudokuVariant.killer => AppColors.violet,
    SudokuVariant.product => AppColors.orange,
    SudokuVariant.sandwich => AppColors.warning,
    SudokuVariant.arrow => AppColors.secondary,
    SudokuVariant.diagonal => AppColors.primary,
    SudokuVariant.jigsaw => AppColors.tertiary,
    SudokuVariant.thermo => AppColors.orange,
    SudokuVariant.antiKnight => AppColors.violet,
    SudokuVariant.antiKing => AppColors.warning,
    SudokuVariant.nonConsecutive => AppColors.secondary,
    SudokuVariant.kropki => AppColors.primary,
    SudokuVariant.vx => AppColors.tertiary,
    SudokuVariant.germanWhisper => AppColors.violet,
  };

  IconData _iconOf(SudokuVariant variant) => switch (variant) {
    SudokuVariant.killer => Icons.grid_on_rounded,
    SudokuVariant.product => Icons.calculate_outlined,
    SudokuVariant.sandwich => Icons.view_agenda_outlined,
    SudokuVariant.arrow => Icons.trending_flat_rounded,
    SudokuVariant.diagonal => Icons.open_in_full_rounded,
    SudokuVariant.jigsaw => Icons.extension_outlined,
    SudokuVariant.thermo => Icons.thermostat_rounded,
    SudokuVariant.antiKnight => Icons.sports_martial_arts,
    SudokuVariant.antiKing => Icons.castle_outlined,
    SudokuVariant.nonConsecutive => Icons.format_list_numbered_rounded,
    SudokuVariant.kropki => Icons.brightness_1_outlined,
    SudokuVariant.vx => Icons.compare_arrows_rounded,
    SudokuVariant.germanWhisper => Icons.graphic_eq_rounded,
  };

  void _openGame(BuildContext context, SudokuVariant variant) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => GamePage(
          controller: controller,
          size: kVariantSize,
          difficulty: controller.defaultDifficulty,
          variant: variant,
        ),
      ),
    );
  }

  Future<void> _restartSaved(
    BuildContext context,
    SudokuVariant variant,
  ) async {
    final GameState? saved = controller.savedVariantGame(variant);
    if (saved == null) return;
    final bool ok = await showConfirmDialog(
      context,
      title: t.confirmRestartTitle,
      body: t.confirmRestartBody,
      cancelLabel: t.cancelLabel,
      confirmLabel: t.confirmRestartAction,
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    await controller.saveGame(resetState(saved));
    if (!context.mounted) return;
    _openGame(context, variant);
  }

  Widget _variantColumn(BuildContext context, List<SudokuVariant> variants) {
    return Column(
      children: <Widget>[
        for (int i = 0; i < variants.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(height: 16),
          _VariantCard(
            variant: variants[i],
            accent: _accentOf(variants[i]),
            icon: _iconOf(variants[i]),
            controller: controller,
            onOpen: () => _openGame(context, variants[i]),
            onRestart: () => _restartSaved(context, variants[i]),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, Widget? _) {
        return LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double horizontal = constraints.maxWidth >= 720 ? 32 : 18;
            final bool wide = constraints.maxWidth >= 860;
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(horizontal, 28, horizontal, 28),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: double.infinity),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      PageHeader(
                        title: t.advancedTitle,
                        subtitle: t.advancedSubtitle,
                      ),
                      const SizedBox(height: 18),
                      _DifficultyCard(controller: controller),
                      const SizedBox(height: 22),
                      if (wide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Expanded(
                              child: _variantColumn(context, <SudokuVariant>[
                                for (
                                  int i = 0;
                                  i < SudokuVariant.all.length;
                                  i += 2
                                )
                                  SudokuVariant.all[i],
                              ]),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _variantColumn(context, <SudokuVariant>[
                                for (
                                  int i = 1;
                                  i < SudokuVariant.all.length;
                                  i += 2
                                )
                                  SudokuVariant.all[i],
                              ]),
                            ),
                          ],
                        )
                      else
                        for (
                          int i = 0;
                          i < SudokuVariant.all.length;
                          i++
                        ) ...<Widget>[
                          _VariantCard(
                            variant: SudokuVariant.all[i],
                            accent: _accentOf(SudokuVariant.all[i]),
                            icon: _iconOf(SudokuVariant.all[i]),
                            controller: controller,
                            onOpen: () =>
                                _openGame(context, SudokuVariant.all[i]),
                            onRestart: () =>
                                _restartSaved(context, SudokuVariant.all[i]),
                          ),
                          if (i < SudokuVariant.all.length - 1)
                            const SizedBox(height: 14),
                        ],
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

class _DifficultyCard extends StatelessWidget {
  const _DifficultyCard({required this.controller});

  final SettingsController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.outline.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.tune_rounded, size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(
                t.defaultDifficulty,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            t.advancedDifficultyHint,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.4,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          SegmentedSelector<Difficulty>(
            selected: controller.defaultDifficulty,
            onChanged: controller.setDefaultDifficulty,
            options: <SelectorOption<Difficulty>>[
              for (final Difficulty difficulty in Difficulty.all)
                SelectorOption<Difficulty>(
                  value: difficulty,
                  label: t.difficultyLabel(difficulty),
                  key: Key('advanced-difficulty-${difficulty.code}'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _VariantCard extends StatelessWidget {
  const _VariantCard({
    required this.variant,
    required this.accent,
    required this.icon,
    required this.controller,
    required this.onOpen,
    required this.onRestart,
  });

  final SudokuVariant variant;
  final Color accent;
  final IconData icon;
  final SettingsController controller;
  final VoidCallback onOpen;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    final bool inProgress = controller.savedVariantGame(variant) != null;
    final int? best = controller.variantBestTime(
      variant,
      controller.defaultDifficulty,
    );
    final int wins = controller.variantWinsOf(variant);
    final String bestLine =
        '${t.bestLabel} · ${t.difficultyLabel(controller.defaultDifficulty)} ${formatBest(best)}';
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: Key('variant-card-${variant.code}'),
        borderRadius: BorderRadius.circular(22),
        onTap: onOpen,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                accent.withValues(alpha: 0.16),
                AppColors.surface,
              ],
            ),
            border: Border.all(color: accent.withValues(alpha: 0.34)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon, color: accent, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      t.variantName(variant),
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  if (inProgress)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            Icons.play_circle_outline_rounded,
                            size: 13,
                            color: AppColors.warning,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            t.inProgress,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.warning,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: <Widget>[
                  Icon(
                    Icons.emoji_events_outlined,
                    size: 15,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      bestLine,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    t.winsCount(wins),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: accent,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (inProgress)
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _VariantActionButton(
                        buttonKey: Key('variant-continue-${variant.code}'),
                        label: t.continueLabel,
                        backgroundColor: AppColors.warning.withValues(
                          alpha: 0.16,
                        ),
                        foregroundColor: AppColors.warning,
                        onTap: onOpen,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _VariantActionButton(
                        buttonKey: Key('variant-restart-${variant.code}'),
                        label: t.restartLabel,
                        backgroundColor: AppColors.surfaceHigh,
                        foregroundColor: AppColors.textPrimary,
                        onTap: onRestart,
                      ),
                    ),
                  ],
                )
              else
                Container(
                  height: 42,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    t.startLabel,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: accent,
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              Text(
                t.variantDesc(variant),
                key: Key('variant-desc-${variant.code}'),
                style: TextStyle(
                  fontSize: 13,
                  height: 1.45,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VariantActionButton extends StatelessWidget {
  const _VariantActionButton({
    required this.buttonKey,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.onTap,
  });

  final Key buttonKey;
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        key: buttonKey,
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: SizedBox(
          height: 42,
          child: Center(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: foregroundColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
