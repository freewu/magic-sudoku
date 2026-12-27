import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../l10n/app_i18n.dart';
import '../state/battle_controller.dart';
import '../state/settings_controller.dart';
import '../sudoku/sudoku_data.dart';
import '../sudoku/sudoku_logic.dart';
import '../sudoku/variant_data.dart';
import '../sudoku/variant_logic.dart';
import '../theme/app_theme.dart';
import '../theme/battle_colors.dart';
import 'widgets/ambient_background.dart';
import 'widgets/confirm_dialog.dart';
import 'widgets/sudoku_board.dart';

/// 本地同屏双人对战页面：上下分区，两位玩家挑战同一道题。
class BattlePage extends StatefulWidget {
  const BattlePage({
    super.key,
    required this.controller,
    required this.size,
    required this.difficulty,
    required this.color1,
    required this.color2,
    this.variant,
    this.seed,
  });

  final SettingsController controller;
  final GridSize size;
  final Difficulty difficulty;

  /// 玩家 1（上方）的强调色 ARGB。
  final int color1;

  /// 玩家 2（下方）的强调色 ARGB。
  final int color2;

  /// 高阶变体类型；null 表示经典数独。
  final SudokuVariant? variant;

  /// 可选随机种子（测试用）。
  final int? seed;

  @override
  State<BattlePage> createState() => _BattlePageState();
}

class _BattlePageState extends State<BattlePage> {
  BattleController? _battle;
  bool _resultDialogOpen = false;

  @override
  void initState() {
    super.initState();
    unawaited(_generateInitial());
  }

  @override
  void dispose() {
    final BattleController? battle = _battle;
    if (battle != null) {
      battle.removeListener(_onBattleChanged);
      battle.dispose();
    }
    super.dispose();
  }

  Future<void> _generateInitial() async {
    await Future<void>.delayed(Duration.zero);
    if (!mounted) return;
    final BattleController battle = _createBattle();
    if (!mounted) {
      battle.dispose();
      return;
    }
    battle.addListener(_onBattleChanged);
    setState(() => _battle = battle);
  }

  BattleController _createBattle() {
    final SudokuVariant? variant = widget.variant;
    if (variant != null) {
      final VariantPuzzle puzzle = generateVariantPuzzle(
        variant,
        widget.difficulty,
        seed: widget.seed,
      );
      return BattleController.variant(
        settings: widget.controller,
        puzzle: puzzle,
      );
    }
    final Puzzle puzzle = generatePuzzle(
      widget.difficulty,
      size: widget.size,
      seed: widget.seed,
    );
    return BattleController.classic(
      settings: widget.controller,
      puzzle: puzzle,
    );
  }

  void _onBattleChanged() {
    final BattleController? battle = _battle;
    if (!mounted || battle == null || !battle.finished || _resultDialogOpen) {
      return;
    }
    _resultDialogOpen = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_showResultDialog(battle));
    });
  }

  Future<void> _showResultDialog(BattleController battle) async {
    if (!mounted || battle != _battle) return;
    final BattleOutcome? outcome = battle.outcome;
    if (outcome == null) {
      _resultDialogOpen = false;
      return;
    }
    final _BattleResultAction? action = await showDialog<_BattleResultAction>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) => _BattleResultDialog(
        outcome: outcome,
        color1: widget.color1,
        color2: widget.color2,
      ),
    );
    if (!mounted) return;
    switch (action) {
      case _BattleResultAction.again:
        _resultDialogOpen = false;
        await _restartBattle();
      case _BattleResultAction.back:
        Navigator.of(context).pop();
      case null:
        _resultDialogOpen = false;
    }
  }

  Future<void> _restartBattle() async {
    final BattleController? old = _battle;
    if (old != null) {
      old.removeListener(_onBattleChanged);
      old.dispose();
    }
    if (!mounted) return;
    setState(() {
      _battle = null;
      _resultDialogOpen = false;
    });
    await Future<void>.delayed(Duration.zero);
    if (!mounted) return;
    final BattleController battle = _createBattle();
    if (!mounted) {
      battle.dispose();
      return;
    }
    battle.addListener(_onBattleChanged);
    setState(() => _battle = battle);
  }

  Future<void> _handleBack() async {
    final BattleController? battle = _battle;
    if (battle == null || battle.finished) {
      if (mounted) Navigator.of(context).pop();
      return;
    }
    final bool ok = await showConfirmDialog(
      context,
      title: t.battleExitTitle,
      body: t.battleExitBody,
      cancelLabel: t.cancelLabel,
      confirmLabel: t.battleExitAction,
      destructive: true,
    );
    if (!ok || !mounted) return;
    Navigator.of(context).pop();
  }

  String get _title {
    final SudokuVariant? variant = widget.variant;
    if (variant != null) return t.variantName(variant);
    return t.gameTitle(widget.size.size);
  }

  @override
  Widget build(BuildContext context) {
    final BattleController? battle = _battle;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: <Widget>[
          const Positioned.fill(child: AmbientBackground()),
          SafeArea(
            child: battle == null
                ? _buildLoading()
                : ListenableBuilder(
                    listenable: battle,
                    builder: (BuildContext context, Widget? _) =>
                        _buildBattle(battle),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoading() {
    return Stack(
      children: <Widget>[
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              CircularProgressIndicator(
                key: const Key('battle-loading'),
                color: AppColors.primary,
              ),
              const SizedBox(height: 16),
              Text(
                t.battleLoading,
                style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
        Positioned(
          top: 4,
          left: 4,
          child: IconButton(
            key: const Key('battle-back'),
            tooltip: t.backLabel,
            onPressed: () => Navigator.of(context).pop(),
            icon: Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
          ),
        ),
      ],
    );
  }

  Widget _buildBattle(BattleController battle) {
    return Column(
      children: <Widget>[
        Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            children: <Widget>[
              IconButton(
                key: const Key('battle-back'),
                tooltip: t.backLabel,
                onPressed: () => unawaited(_handleBack()),
                icon: Icon(
                  Icons.arrow_back_rounded,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(width: 2),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      _title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${t.battleMode} · ${t.difficultyLabel(widget.difficulty)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Divider(height: 1, color: AppColors.outline.withValues(alpha: 0.6)),
        Expanded(
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final bool portrait =
                  constraints.maxHeight >= constraints.maxWidth;
              final Color dividerColor = AppColors.outline.withValues(
                alpha: 0.7,
              );
              if (portrait) {
                return Column(
                  key: const Key('battle-layout-portrait'),
                  children: <Widget>[
                    Expanded(
                      child: RotatedBox(
                        key: const Key('battle-p1-rotated'),
                        quarterTurns: 2,
                        child: _BattlePane(
                          battle: battle,
                          player: 1,
                          color: battleColorOf(widget.color1),
                        ),
                      ),
                    ),
                    Divider(height: 2, color: dividerColor),
                    Expanded(
                      child: _BattlePane(
                        battle: battle,
                        player: 2,
                        color: battleColorOf(widget.color2),
                      ),
                    ),
                  ],
                );
              }
              return Row(
                key: const Key('battle-layout-landscape'),
                children: <Widget>[
                  Expanded(
                    child: RotatedBox(
                      key: const Key('battle-p1-rotated'),
                      quarterTurns: 2,
                      child: _BattlePane(
                        battle: battle,
                        player: 1,
                        color: battleColorOf(widget.color1),
                      ),
                    ),
                  ),
                  VerticalDivider(width: 2, color: dividerColor),
                  Expanded(
                    child: _BattlePane(
                      battle: battle,
                      player: 2,
                      color: battleColorOf(widget.color2),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _BattlePane extends StatelessWidget {
  const _BattlePane({
    required this.battle,
    required this.player,
    required this.color,
  });

  final BattleController battle;
  final int player;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final BattleSide side = battle.sideOf(player);
    return Container(
      key: Key('battle-pane-$player'),
      decoration: BoxDecoration(
        color: color.withValues(alpha: side.solved ? 0.10 : 0.045),
      ),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double padding = constraints.maxHeight < 310 ? 8 : 12;
          final double gap = constraints.maxWidth >= 720 ? 16 : 10;
          final double availableHeight = constraints.maxHeight - padding * 2;
          final double boardSide = math.max(
            120,
            math.min(availableHeight, constraints.maxWidth * 0.5),
          );
          return Padding(
            padding: EdgeInsets.all(padding),
            child: Row(
              children: <Widget>[
                SizedBox(
                  width: boardSide,
                  height: boardSide,
                  child: SudokuBoard(
                    state: side.state,
                    selected: side.selected,
                    conflicts: battle.conflictsOf(player),
                    highlightSame: battle.highlightSame,
                    highlightPeers: battle.highlightPeers,
                    accent: color,
                    onTapCell: (int r, int c) => battle.select(player, r, c),
                  ),
                ),
                SizedBox(width: gap),
                Expanded(
                  child: _BattleControls(
                    battle: battle,
                    side: side,
                    player: player,
                    color: color,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _BattleControls extends StatelessWidget {
  const _BattleControls({
    required this.battle,
    required this.side,
    required this.player,
    required this.color,
  });

  final BattleController battle;
  final BattleSide side;
  final int player;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final int n = side.state.size.size;
    final int selectedValue = side.selected == null
        ? 0
        : side.state.grid[side.selected!.$1][side.selected!.$2];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SizedBox(
          height: 24,
          child: Row(
            children: <Widget>[
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  t.battlePlayer(player),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '${t.timeLabel} ${formatTime(side.elapsed)}',
                key: Key('battle-p$player-time'),
                maxLines: 1,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${t.battleStepsLabel} ${side.steps}',
                key: Key('battle-p$player-steps'),
                maxLines: 1,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              if (side.solved) ...<Widget>[
                const SizedBox(width: 6),
                Tooltip(
                  message: t.battleCompletedWaiting,
                  child: Icon(
                    Icons.check_circle_rounded,
                    key: Key('battle-p$player-done'),
                    size: 18,
                    color: AppColors.tertiary,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final int cols = switch (n) {
                4 => 4,
                6 => constraints.maxWidth >= 420 ? 6 : 3,
                9 => constraints.maxWidth >= 500 ? 9 : 3,
                _ => n,
              };
              final int rows = (n / cols).ceil();
              const double spacing = 6;
              final double maxHeight = 64 * rows + spacing * (rows - 1);
              final double gridHeight = math.min(
                constraints.maxHeight,
                maxHeight,
              );
              return Center(
                child: SizedBox(
                  height: gridHeight,
                  child: Column(
                    children: <Widget>[
                      for (int row = 0; row < rows; row++) ...<Widget>[
                        if (row > 0) const SizedBox(height: spacing),
                        Expanded(
                          child: Row(
                            children: <Widget>[
                              for (int col = 0; col < cols; col++) ...<Widget>[
                                if (col > 0) const SizedBox(width: spacing),
                                Expanded(
                                  child: _buildDigit(
                                    row * cols + col + 1,
                                    n,
                                    selectedValue,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 40,
          child: Row(
            children: <Widget>[
              Expanded(
                child: _BattleActionButton(
                  buttonKey: Key('battle-p$player-notes'),
                  icon: side.notesMode
                      ? Icons.edit_note_rounded
                      : Icons.edit_outlined,
                  label: t.notesLabel,
                  active: side.notesMode,
                  color: color,
                  onPressed: side.solved
                      ? null
                      : () => battle.toggleNotes(player),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _BattleActionButton(
                  buttonKey: Key('battle-p$player-erase'),
                  icon: Icons.backspace_outlined,
                  label: t.eraseLabel,
                  color: color,
                  onPressed: side.solved ? null : () => battle.erase(player),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _BattleActionButton(
                  buttonKey: Key('battle-p$player-undo'),
                  icon: Icons.undo_rounded,
                  label: t.undoLabel,
                  color: color,
                  onPressed: side.canUndo ? () => battle.undo(player) : null,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDigit(int value, int n, int selectedValue) {
    final int remaining = (n - countValue(side.state.grid, value)).clamp(0, n);
    final bool enabled = !side.solved && (remaining > 0 || side.notesMode);
    return _BattleDigitButton(
      buttonKey: Key('battle-p$player-digit-$value'),
      value: value,
      remaining: remaining,
      enabled: enabled,
      active: selectedValue == value,
      notesMode: side.notesMode,
      color: color,
      onPressed: enabled ? () => battle.enterDigit(player, value) : null,
    );
  }
}

class _BattleDigitButton extends StatelessWidget {
  const _BattleDigitButton({
    required this.buttonKey,
    required this.value,
    required this.remaining,
    required this.enabled,
    required this.active,
    required this.notesMode,
    required this.color,
    required this.onPressed,
  });

  final Key buttonKey;
  final int value;
  final int remaining;
  final bool enabled;
  final bool active;
  final bool notesMode;
  final Color color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final Color digitColor = active
        ? color
        : enabled
        ? AppColors.textPrimary
        : AppColors.textSecondary.withValues(alpha: 0.4);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: buttonKey,
        borderRadius: BorderRadius.circular(11),
        onTap: onPressed,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          decoration: BoxDecoration(
            color: active
                ? color.withValues(alpha: 0.18)
                : AppColors.surface.withValues(alpha: enabled ? 0.9 : 0.45),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: active
                  ? color.withValues(alpha: 0.8)
                  : AppColors.outline.withValues(alpha: enabled ? 0.65 : 0.28),
            ),
          ),
          child: Stack(
            children: <Widget>[
              Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '$value',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      color: digitColor,
                      height: 1,
                    ),
                  ),
                ),
              ),
              if (!notesMode)
                Positioned(
                  top: 3,
                  right: 5,
                  child: Text(
                    '$remaining',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary.withValues(
                        alpha: enabled ? 0.9 : 0.4,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BattleActionButton extends StatelessWidget {
  const _BattleActionButton({
    required this.buttonKey,
    required this.icon,
    required this.label,
    required this.color,
    required this.onPressed,
    this.active = false,
  });

  final Key buttonKey;
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onPressed;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null;
    final Color foreground = active
        ? color
        : enabled
        ? AppColors.textPrimary
        : AppColors.textSecondary.withValues(alpha: 0.42);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: buttonKey,
        borderRadius: BorderRadius.circular(11),
        onTap: onPressed,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: active
                ? color.withValues(alpha: 0.16)
                : AppColors.surface.withValues(alpha: enabled ? 0.9 : 0.45),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: active
                  ? color.withValues(alpha: 0.7)
                  : AppColors.outline.withValues(alpha: enabled ? 0.6 : 0.28),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(icon, size: 16, color: foreground),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    color: foreground,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _BattleResultAction { again, back }

class _BattleResultDialog extends StatelessWidget {
  const _BattleResultDialog({
    required this.outcome,
    required this.color1,
    required this.color2,
  });

  final BattleOutcome outcome;
  final int color1;
  final int color2;

  @override
  Widget build(BuildContext context) {
    final Color accent = outcome.winnerPlayer == 1
        ? battleColorOf(color1)
        : battleColorOf(color2);
    final String headline = t.battleWinner(
      t.battlePlayer(outcome.winnerPlayer),
    );
    final String reason = t.battleWinReasonFirst;
    return Dialog(
      key: const Key('battle-result-dialog'),
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
          decoration: BoxDecoration(
            color: Color.alphaBlend(
              accent.withValues(alpha: 0.10),
              AppColors.surface,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: accent.withValues(alpha: 0.75),
              width: 1.5,
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.32),
                blurRadius: 32,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      Icons.emoji_events_rounded,
                      color: accent,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      t.battleResultTitle,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Container(
                    key: const Key('battle-result-winner-color'),
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Flexible(
                    child: Text(
                      headline,
                      key: const Key('battle-result-headline'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: accent,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                reason,
                key: const Key('battle-result-reason'),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 18),
              _ResultPlayerRow(
                player: 1,
                color: battleColorOf(color1),
                time: outcome.player1Time,
                steps: outcome.player1Steps,
                highlighted: outcome.winnerPlayer == 1,
              ),
              const SizedBox(height: 10),
              _ResultPlayerRow(
                player: 2,
                color: battleColorOf(color2),
                time: outcome.player2Time,
                steps: outcome.player2Steps,
                highlighted: outcome.winnerPlayer == 2,
              ),
              const SizedBox(height: 20),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 250),
                  child: Column(
                    key: const Key('battle-result-actions'),
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      OutlinedButton(
                        key: const Key('battle-result-back'),
                        onPressed: () =>
                            Navigator.of(context).pop(_BattleResultAction.back),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textSecondary,
                          side: BorderSide(color: AppColors.outline),
                          minimumSize: const Size.fromHeight(46),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        child: Text(t.battleExitAction),
                      ),
                      const SizedBox(height: 10),
                      FilledButton.icon(
                        key: const Key('battle-result-again'),
                        onPressed: () =>
                            Navigator.of(context)
                                .pop(_BattleResultAction.again),
                        style: FilledButton.styleFrom(
                          backgroundColor: accent,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(46),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        icon: const Icon(Icons.replay_rounded, size: 18),
                        label: Text(
                          t.restartLabel,
                          style: const TextStyle(fontWeight: FontWeight.w700),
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
    );
  }
}

class _ResultPlayerRow extends StatelessWidget {
  const _ResultPlayerRow({
    required this.player,
    required this.color,
    required this.time,
    required this.steps,
    required this.highlighted,
  });

  final int player;
  final Color color;
  final int time;
  final int steps;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: Key('battle-result-p$player'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: highlighted
            ? color.withValues(alpha: 0.12)
            : AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: highlighted
              ? color.withValues(alpha: 0.7)
              : AppColors.outline.withValues(alpha: 0.55),
        ),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              t.battlePlayer(player),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          Text(
            t.battleStatLine(formatTime(time), steps),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
