import 'package:material_ui/material_ui.dart';

import '../l10n/app_i18n.dart';
import '../state/app_data.dart';
import '../state/settings_controller.dart';
import '../sudoku/sudoku_data.dart';
import '../sudoku/sudoku_logic.dart';
import '../sudoku/variant_data.dart';
import '../theme/app_theme.dart';
import 'widgets/page_header.dart';
import 'widgets/settings_card.dart';

/// 排行页：各宫格各难度的最佳用时、解锁进度与最近通关记录。
class RankingPage extends StatelessWidget {
  const RankingPage({super.key, required this.controller});

  final SettingsController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, Widget? _) {
        final AppData data = controller.data;
        return LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double horizontal = constraints.maxWidth >= 720 ? 32 : 18;
            final bool wide = constraints.maxWidth >= 900;
            final Widget bestCard = _BestTimesCard(data: data);
            final Widget progressCard = _ProgressCard(data: data);
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(horizontal, 28, horizontal, 28),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: double.infinity),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      PageHeader(
                        title: t.rankingTitle,
                        subtitle: t.rankingSubtitle,
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                Icons.emoji_events_rounded,
                                size: 16,
                                color: AppColors.warning,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                t.totalWins(data.totalWins),
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      if (wide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Expanded(child: bestCard),
                            const SizedBox(width: 16),
                            Expanded(child: progressCard),
                          ],
                        )
                      else ...<Widget>[
                        bestCard,
                        const SizedBox(height: 16),
                        progressCard,
                      ],
                      const SizedBox(height: 16),
                      _VariantStatsCard(data: data),
                      const SizedBox(height: 16),
                      _RecentCard(recent: data.recent),
                      const SizedBox(height: 16),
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
                            t.localOnlyNote,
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

class _BestTimesCard extends StatelessWidget {
  const _BestTimesCard({required this.data});

  final AppData data;

  @override
  Widget build(BuildContext context) {
    return SettingsCard(
      title: t.bestTimesTitle,
      icon: Icons.timer_outlined,
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              const SizedBox(width: 48),
              for (final Difficulty difficulty in Difficulty.all)
                Expanded(
                  child: Center(
                    child: Text(
                      t.difficultyLabel(difficulty),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          for (final GridSize size in GridSize.all) ...<Widget>[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: <Widget>[
                  SizedBox(
                    width: 48,
                    child: Text(
                      '${size.size}×${size.size}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: data.isUnlocked(size)
                            ? AppColors.textPrimary
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                  for (final Difficulty difficulty in Difficulty.all)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: _BestCell(
                          key: Key('best-${size.size}-${difficulty.code}'),
                          seconds: data.isUnlocked(size)
                              ? data.bestTime(size, difficulty)
                              : null,
                          locked: !data.isUnlocked(size),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BestCell extends StatelessWidget {
  const _BestCell({
    super.key,
    required this.seconds,
    required this.locked,
    this.compact = false,
  });

  final int? seconds;
  final bool locked;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 8, horizontal: compact ? 2 : 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(9),
      ),
      alignment: Alignment.center,
      child: locked
          ? Icon(
              Icons.lock_outline_rounded,
              size: 14,
              color: AppColors.textSecondary,
            )
          : Text(
              formatBest(seconds),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: compact ? 11.5 : 12.5,
                fontWeight: seconds == null ? FontWeight.w400 : FontWeight.w700,
                color: seconds == null
                    ? AppColors.textSecondary
                    : AppColors.textPrimary,
              ),
            ),
    );
  }
}

class _VariantStatsCard extends StatelessWidget {
  const _VariantStatsCard({required this.data});

  final AppData data;

  @override
  Widget build(BuildContext context) {
    return SettingsCard(
      title: t.variantBestTimesTitle,
      icon: Icons.auto_awesome_rounded,
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              const Expanded(flex: 4, child: SizedBox()),
              for (final Difficulty difficulty in Difficulty.all)
                Expanded(
                  flex: 2,
                  child: Center(
                    child: Text(
                      t.difficultyLabel(difficulty),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          for (int i = 0; i < SudokuVariant.all.length; i++) ...<Widget>[
            if (i > 0)
              Divider(
                height: 10,
                color: AppColors.outline.withValues(alpha: 0.4),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: <Widget>[
                  Expanded(
                    flex: 4,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            t.variantName(SudokuVariant.all[i]),
                            key: Key(
                              'variant-stat-name-${SudokuVariant.all[i].code}',
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              height: 1.25,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            t.winsCount(
                              data.variantWinsOf(SudokuVariant.all[i]),
                            ),
                            key: Key(
                              'variant-stat-wins-${SudokuVariant.all[i].code}',
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  for (final Difficulty difficulty in Difficulty.all)
                    Expanded(
                      flex: 2,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: _BestCell(
                          key: Key(
                            'variant-best-${SudokuVariant.all[i].code}-${difficulty.code}',
                          ),
                          seconds: data.variantBestTime(
                            SudokuVariant.all[i],
                            difficulty,
                          ),
                          locked: false,
                          compact: true,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.data});

  final AppData data;

  @override
  Widget build(BuildContext context) {
    return SettingsCard(
      title: t.progressTitle,
      icon: Icons.lock_open_rounded,
      child: Column(
        children: <Widget>[
          for (final GridSize size in GridSize.all) ...<Widget>[
            _ProgressRow(size: size, data: data),
            if (size != GridSize.all.last) const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _ProgressRow extends StatelessWidget {
  const _ProgressRow({required this.size, required this.data});

  final GridSize size;
  final AppData data;

  @override
  Widget build(BuildContext context) {
    final bool unlocked = data.isUnlocked(size);
    final int wins = data.winsOf(size);
    final double progress = (wins / kUnlockWins).clamp(0.0, 1.0);
    final GridSize? next = size.next;
    final String subtitle;
    if (!unlocked && size.previous != null) {
      subtitle = t.unlockNeed(size.previous!.size, kUnlockWins);
    } else if (next != null) {
      final int remaining = data.remainingToNext(size);
      subtitle = remaining > 0
          ? t.unlockRemaining(remaining, next.size)
          : t.allUnlocked;
    } else {
      subtitle = t.allUnlocked;
    }
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                t.gridTitle(size.size),
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: unlocked
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                ),
              ),
              const Spacer(),
              Icon(
                unlocked ? Icons.check_circle_rounded : Icons.lock_rounded,
                size: 14,
                color: unlocked ? AppColors.tertiary : AppColors.textSecondary,
              ),
              const SizedBox(width: 4),
              Text(
                unlocked ? t.unlockedLabel : t.lockedLabel,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: unlocked
                      ? AppColors.tertiary
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 5,
                    backgroundColor: AppColors.surfaceHigher,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      unlocked ? AppColors.primary : AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                t.winsProgress(wins, kUnlockWins),
                style: TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _RecentCard extends StatelessWidget {
  const _RecentCard({required this.recent});

  final List<RecentRecord> recent;

  Color _difficultyColor(Difficulty difficulty) => switch (difficulty) {
    Difficulty.easy => AppColors.tertiary,
    Difficulty.medium => AppColors.primary,
    Difficulty.hard => AppColors.warning,
    Difficulty.expert => AppColors.error,
  };

  String _formatDate(DateTime date) {
    String pad(int n) => n.toString().padLeft(2, '0');
    return '${pad(date.month)}-${pad(date.day)} ${pad(date.hour)}:${pad(date.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    return SettingsCard(
      title: t.recentTitle,
      icon: Icons.history_rounded,
      child: recent.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 22),
              child: Column(
                children: <Widget>[
                  Icon(
                    Icons.emoji_events_outlined,
                    size: 34,
                    color: AppColors.textSecondary.withValues(alpha: 0.6),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    t.noRecords,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            )
          : Column(
              children: <Widget>[
                for (int i = 0; i < recent.length; i++) ...<Widget>[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: <Widget>[
                        Container(
                          width: 44,
                          height: 32,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Text(
                            '${recent[i].size.size}×${recent[i].size.size}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  if (recent[i].variant != null) ...<Widget>[
                                    Flexible(
                                      child: Text(
                                        t.variantName(recent[i].variant!),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                  ],
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _difficultyColor(
                                        recent[i].difficulty,
                                      ).withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      t.difficultyLabel(recent[i].difficulty),
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: _difficultyColor(
                                          recent[i].difficulty,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                formatTime(recent[i].seconds),
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _formatDate(recent[i].dateTime),
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (i < recent.length - 1)
                    Divider(
                      height: 1,
                      color: AppColors.outline.withValues(alpha: 0.5),
                    ),
                ],
              ],
            ),
    );
  }
}
