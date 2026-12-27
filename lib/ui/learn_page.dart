import 'package:material_ui/material_ui.dart';

import '../core/battle_support.dart';
import '../l10n/app_i18n.dart';
import '../state/app_data.dart';
import '../state/settings_controller.dart';
import '../sudoku/sudoku_data.dart';
import '../sudoku/sudoku_logic.dart';
import '../theme/app_theme.dart';
import 'battle_setup_dialog.dart';
import 'game_page.dart';
import 'widgets/battle_entry_button.dart';
import 'widgets/confirm_dialog.dart';
import 'widgets/page_header.dart';

/// 入门页：4×4 / 6×6 / 9×9 宫格入口与解锁进度。
class LearnPage extends StatelessWidget {
  const LearnPage({super.key, required this.controller});

  final SettingsController controller;

  Color _accentOf(GridSize size) => switch (size) {
    GridSize.four => AppColors.primary,
    GridSize.six => AppColors.secondary,
    GridSize.nine => AppColors.violet,
  };

  Future<void> _openBattle(BuildContext context, GridSize size) {
    return openBattleSetup(
      context: context,
      controller: controller,
      size: size,
    );
  }

  void _openGame(BuildContext context, GridSize size) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => GamePage(
          controller: controller,
          size: size,
          difficulty: controller.defaultDifficulty,
        ),
      ),
    );
  }

  Future<void> _restartSaved(BuildContext context, GridSize size) async {
    final GameState? saved = controller.data.savedGame(size);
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
    _openGame(context, size);
  }

  void _showLocked(BuildContext context, GridSize size) {
    final GridSize? previous = size.previous;
    if (previous == null) return;
    final int remaining = kUnlockWins - controller.winsOf(previous);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            remaining > 0
                ? t.unlockRemaining(remaining, size.size)
                : t.unlockNeed(previous.size, kUnlockWins),
          ),
          duration: const Duration(seconds: 2),
        ),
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
            final bool wide = constraints.maxWidth >= 760;
            final bool battleSupported =
                controller.battleDebugMode || isBattleModeSupported(context);
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(horizontal, 28, horizontal, 28),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: double.infinity),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      PageHeader(
                        title: t.learnTitle,
                        subtitle: t.learnSubtitle,
                      ),
                      const SizedBox(height: 18),
                      _UnlockBanner(icon: Icons.route_rounded),
                      const SizedBox(height: 22),
                      if (wide)
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              for (final GridSize size
                                  in GridSize.all) ...<Widget>[
                                Expanded(
                                  child: _GridCard(
                                    size: size,
                                    accent: _accentOf(size),
                                    controller: controller,
                                    onOpen: () => _openGame(context, size),
                                    onBattle: battleSupported
                                        ? () => _openBattle(context, size)
                                        : null,
                                    onRestart: () =>
                                        _restartSaved(context, size),
                                    onLocked: () => _showLocked(context, size),
                                  ),
                                ),
                                if (size != GridSize.all.last)
                                  const SizedBox(width: 16),
                              ],
                            ],
                          ),
                        )
                      else
                        for (final GridSize size in GridSize.all) ...<Widget>[
                          _GridCard(
                            size: size,
                            accent: _accentOf(size),
                            controller: controller,
                            onOpen: () => _openGame(context, size),
                            onBattle: battleSupported
                                ? () => _openBattle(context, size)
                                : null,
                            onRestart: () => _restartSaved(context, size),
                            onLocked: () => _showLocked(context, size),
                          ),
                          if (size != GridSize.all.last)
                            const SizedBox(height: 14),
                        ],
                      const SizedBox(height: 24),
                      const _LearnTips(),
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

class _UnlockBanner extends StatelessWidget {
  const _UnlockBanner({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.22)),
      ),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              t.learnUnlockHint,
              style: TextStyle(
                fontSize: 13.5,
                height: 1.4,
                color: AppColors.textPrimary.withValues(alpha: 0.9),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GridCard extends StatelessWidget {
  const _GridCard({
    required this.size,
    required this.accent,
    required this.controller,
    required this.onOpen,
    required this.onBattle,
    required this.onRestart,
    required this.onLocked,
  });

  final GridSize size;
  final Color accent;
  final SettingsController controller;
  final VoidCallback onOpen;
  final VoidCallback? onBattle;
  final VoidCallback onRestart;
  final VoidCallback onLocked;

  @override
  Widget build(BuildContext context) {
    final AppData data = controller.data;
    final bool unlocked = data.isUnlocked(size);
    final GameState? saved = data.savedGame(size);
    final int wins = data.winsOf(size);
    final int? best = data.bestTime(size, controller.defaultDifficulty);
    final GridSize? next = size.next;
    final GridSize? previous = size.previous;
    final double progress = (wins / kUnlockWins).clamp(0.0, 1.0);

    final String statusLine;
    if (!unlocked && previous != null) {
      statusLine = t.unlockNeed(previous.size, kUnlockWins);
    } else if (next != null) {
      final int remaining = data.remainingToNext(size);
      statusLine = remaining > 0
          ? t.unlockRemaining(remaining, next.size)
          : t.allUnlocked;
    } else {
      statusLine = t.allUnlocked;
    }

    final Color cardAccent = unlocked ? accent : AppColors.textSecondary;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: Key('grid-card-${size.size}'),
        borderRadius: BorderRadius.circular(22),
        onTap: unlocked ? onOpen : onLocked,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                cardAccent.withValues(alpha: unlocked ? 0.16 : 0.05),
                AppColors.surface,
              ],
            ),
            border: Border.all(
              color: cardAccent.withValues(alpha: unlocked ? 0.34 : 0.18),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  _MiniGridIcon(
                    size: size.size,
                    color: cardAccent,
                    dimmed: !unlocked,
                  ),
                  const Spacer(),
                  _StatusPill(
                    label: unlocked ? t.unlockedLabel : t.lockedLabel,
                    color: unlocked
                        ? AppColors.tertiary
                        : AppColors.textSecondary,
                    icon: unlocked
                        ? Icons.lock_open_rounded
                        : Icons.lock_rounded,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                t.gridTitle(size.size),
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: unlocked
                      ? AppColors.textPrimary
                      : AppColors.textPrimary.withValues(alpha: 0.72),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                t.gridShapeHint(size.size),
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Text(
                    t.winsProgress(wins, kUnlockWins),
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: unlocked ? cardAccent : AppColors.textSecondary,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    unlocked
                        ? Icons.check_circle_outline_rounded
                        : Icons.lock_outline_rounded,
                    size: 16,
                    color: unlocked
                        ? AppColors.tertiary
                        : AppColors.textSecondary,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: AppColors.surfaceHigher,
                  valueColor: AlwaysStoppedAnimation<Color>(cardAccent),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                statusLine,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.35,
                  color: AppColors.textSecondary,
                ),
              ),
              if (unlocked) ...<Widget>[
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
                        best == null
                            ? '${t.bestLabel} ${formatBest(null)}'
                            : '${t.bestLabel} · ${t.difficultyLabel(controller.defaultDifficulty)} ${formatTime(best)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (saved != null)
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: _GridActionButton(
                          buttonKey: Key('grid-continue-${size.size}'),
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
                        child: _GridActionButton(
                          buttonKey: Key('grid-restart-${size.size}'),
                          label: t.restartLabel,
                          backgroundColor: AppColors.surfaceHigh,
                          foregroundColor: AppColors.violet,
                          onTap: onRestart,
                        ),
                      ),
                    ],
                  )
                else
                  Container(
                    height: 42,
                    decoration: BoxDecoration(
                      color: cardAccent.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      t.startLabel,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: cardAccent,
                      ),
                    ),
                  ),
                if (onBattle != null) ...<Widget>[
                  const SizedBox(height: 10),
                  BattleEntryButton(
                    buttonKey: Key('grid-battle-${size.size}'),
                    accent: cardAccent,
                    onTap: onBattle!,
                  ),
                ],
                if (saved != null) ...<Widget>[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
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
                          size: 14,
                          color: AppColors.warning,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            t.inProgress,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.warning,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ] else ...<Widget>[
                const SizedBox(height: 16),
                Container(
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceHigh,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 16,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        t.lockedLabel,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (onBattle != null && controller.battleDebugMode) ...<Widget>[
                  const SizedBox(height: 10),
                  BattleEntryButton(
                    buttonKey: Key('grid-battle-${size.size}'),
                    accent: cardAccent,
                    onTap: onBattle!,
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _GridActionButton extends StatelessWidget {
  const _GridActionButton({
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

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.color,
    required this.icon,
  });

  final String label;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// 卡片角落的迷你棋盘装饰。
class _MiniGridIcon extends StatelessWidget {
  const _MiniGridIcon({
    required this.size,
    required this.color,
    this.dimmed = false,
  });

  final int size;
  final Color color;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final Color effective = dimmed ? AppColors.textSecondary : color;
    return Container(
      width: 44,
      height: 44,
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(
        color: effective.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        children: <Widget>[
          for (int r = 0; r < size; r++)
            Expanded(
              child: Row(
                children: <Widget>[
                  for (int c = 0; c < size; c++)
                    Expanded(
                      child: Container(
                        margin: const EdgeInsets.all(0.6),
                        decoration: BoxDecoration(
                          color: (r * 3 + c * 5 + r * c) % 4 == 0
                              ? effective.withValues(alpha: 0.75)
                              : effective.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(1.5),
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _LearnTips extends StatelessWidget {
  const _LearnTips();

  @override
  Widget build(BuildContext context) {
    final List<(IconData, String, Color)> tips = <(IconData, String, Color)>[
      (Icons.touch_app_rounded, t.tipSelect, AppColors.primary),
      (Icons.edit_note_rounded, t.tipNotes, AppColors.secondary),
      (Icons.lightbulb_outline_rounded, t.tipHint, AppColors.warning),
      (Icons.undo_rounded, t.tipUndo, AppColors.violet),
      (Icons.warning_amber_rounded, t.tipConflicts, AppColors.error),
      (Icons.save_outlined, t.tipSave, AppColors.tertiary),
    ];
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.outline.withValues(alpha: 0.65)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.info_outline_rounded,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              Text(
                t.learnTipsTitle,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final bool twoColumns = constraints.maxWidth >= 620;
              final double itemWidth = twoColumns
                  ? (constraints.maxWidth - 24) / 2
                  : constraints.maxWidth;
              return Wrap(
                spacing: 24,
                runSpacing: 10,
                children: <Widget>[
                  for (final (IconData icon, String text, Color color) tip
                      in tips)
                    SizedBox(
                      width: itemWidth,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Icon(tip.$1, size: 16, color: tip.$3),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              tip.$2,
                              style: TextStyle(
                                fontSize: 13,
                                height: 1.45,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
