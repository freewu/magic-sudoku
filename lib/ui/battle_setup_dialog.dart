import 'package:flutter/material.dart';

import '../l10n/app_i18n.dart';
import '../state/settings_controller.dart';
import '../sudoku/sudoku_data.dart';
import '../sudoku/variant_data.dart';
import '../theme/app_theme.dart';
import '../theme/battle_colors.dart';
import 'battle_page.dart';
import 'widgets/battle_color_picker.dart';
import 'widgets/segmented_selector.dart';

/// 一次对战设置的结果。
@immutable
class BattleSetupResult {
  const BattleSetupResult({
    required this.difficulty,
    required this.color1,
    required this.color2,
  });

  final Difficulty difficulty;
  final int color1;
  final int color2;
}

/// 弹出对战设置对话框，确认后进入本地双人对战页面。
Future<void> openBattleSetup({
  required BuildContext context,
  required SettingsController controller,
  required GridSize size,
  SudokuVariant? variant,
}) async {
  final BattleSetupResult? result = await showDialog<BattleSetupResult>(
    context: context,
    builder: (BuildContext context) => _BattleSetupDialog(
      controller: controller,
      size: size,
      variant: variant,
    ),
  );
  if (result == null || !context.mounted) return;
  await controller.setBattleColors(result.color1, result.color2);
  if (!context.mounted) return;
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (BuildContext context) => BattlePage(
        controller: controller,
        size: size,
        variant: variant,
        difficulty: result.difficulty,
        color1: result.color1,
        color2: result.color2,
      ),
    ),
  );
}

class _BattleSetupDialog extends StatefulWidget {
  const _BattleSetupDialog({
    required this.controller,
    required this.size,
    required this.variant,
  });

  final SettingsController controller;
  final GridSize size;
  final SudokuVariant? variant;

  @override
  State<_BattleSetupDialog> createState() => _BattleSetupDialogState();
}

class _BattleSetupDialogState extends State<_BattleSetupDialog> {
  late Difficulty _difficulty;
  late int _color1;
  late int _color2;

  @override
  void initState() {
    super.initState();
    _difficulty = widget.controller.defaultDifficulty;
    _color1 = widget.controller.battleColor1;
    _color2 = widget.controller.battleColor2;
  }

  String get _gameTitle {
    final SudokuVariant? variant = widget.variant;
    if (variant != null) return t.variantName(variant);
    return t.gridTitle(widget.size.size);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      key: const Key('battle-setup-dialog'),
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Container(
          padding: const EdgeInsets.fromLTRB(24, 22, 24, 20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.outline),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.32),
                blurRadius: 32,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(
                        Icons.people_alt_rounded,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        t.battleSetupTitle,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      key: const Key('battle-setup-close'),
                      tooltip: t.cancelLabel,
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(
                        Icons.close_rounded,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  t.battleSetupHint,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.45,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceHigh,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.outline.withValues(alpha: 0.6),
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        widget.variant == null
                            ? Icons.grid_on_rounded
                            : Icons.layers_rounded,
                        size: 18,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          _gameTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Text(
                        t.difficultyLabel(_difficulty),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  t.battleDifficulty,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                SegmentedSelector<Difficulty>(
                  selected: _difficulty,
                  onChanged: (Difficulty value) =>
                      setState(() => _difficulty = value),
                  options: <SelectorOption<Difficulty>>[
                    for (final Difficulty difficulty in Difficulty.all)
                      SelectorOption<Difficulty>(
                        value: difficulty,
                        label: t.difficultyLabel(difficulty),
                        key: Key('battle-setup-difficulty-${difficulty.code}'),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                _PlayerColorSection(
                  player: 1,
                  colorValue: _color1,
                  onChanged: (int value) => setState(() => _color1 = value),
                ),
                const SizedBox(height: 14),
                _PlayerColorSection(
                  player: 2,
                  colorValue: _color2,
                  onChanged: (int value) => setState(() => _color2 = value),
                ),
                const SizedBox(height: 20),
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 340),
                    child: Row(
                      key: const Key('battle-setup-actions'),
                      children: <Widget>[
                        Expanded(
                          child: OutlinedButton(
                            key: const Key('battle-setup-cancel'),
                            onPressed: () => Navigator.of(context).pop(),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.textSecondary,
                              side: BorderSide(color: AppColors.outline),
                              minimumSize: const Size.fromHeight(46),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(13),
                              ),
                            ),
                            child: Text(t.cancelLabel),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton.icon(
                            key: const Key('battle-setup-start'),
                            onPressed: () {
                              Navigator.of(context).pop(
                                BattleSetupResult(
                                  difficulty: _difficulty,
                                  color1: _color1,
                                  color2: _color2,
                                ),
                              );
                            },
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: AppColors.onPrimary,
                              minimumSize: const Size.fromHeight(46),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(13),
                              ),
                            ),
                            icon: const Icon(
                              Icons.sports_esports_rounded,
                              size: 18,
                            ),
                            label: Text(
                              t.battleStartAction,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PlayerColorSection extends StatelessWidget {
  const _PlayerColorSection({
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
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 12,
                height: 12,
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
            keyPrefix: 'battle-color-$player',
          ),
        ],
      ),
    );
  }
}
