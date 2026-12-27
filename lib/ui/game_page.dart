import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../l10n/app_i18n.dart';
import '../state/app_data.dart';
import '../state/game_controller.dart';
import '../state/settings_controller.dart';
import '../sudoku/sudoku_data.dart';
import '../sudoku/sudoku_logic.dart';
import '../sudoku/variant_data.dart';
import '../sudoku/variant_logic.dart';
import '../theme/app_theme.dart';
import 'widgets/ambient_background.dart';
import 'widgets/confirm_dialog.dart';
import 'widgets/segmented_selector.dart';
import 'widgets/sudoku_board.dart';

/// 对局页：棋盘、计时 / 最佳 / 剩余空格、难度、操作按钮与数字键盘。
class GamePage extends StatefulWidget {
  const GamePage({
    super.key,
    required this.controller,
    required this.size,
    required this.difficulty,
    this.variant,
  });

  final SettingsController controller;
  final GridSize size;

  /// 没有未完成存档时新开一局使用的难度。
  final Difficulty difficulty;

  /// 高阶变体类型；null 表示经典数独。
  final SudokuVariant? variant;

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  final FocusNode _focusNode = FocusNode();

  GameController? _game;
  (int, int)? _selected;
  bool _notesMode = false;
  int? _hintIndex;
  Timer? _hintTimer;
  bool _winDialogOpen = false;

  @override
  void initState() {
    super.initState();
    final SudokuVariant? variant = widget.variant;
    final GameState? saved = variant != null
        ? widget.controller.savedVariantGame(variant)
        : widget.controller.savedGame(widget.size);
    if (saved != null) {
      _game = GameController(settings: widget.controller, initialState: saved);
      _selected = _firstEmpty(_game!.state);
    } else {
      _generateInitial();
    }
  }

  GameController _buildPuzzle(Difficulty difficulty) {
    final SudokuVariant? variant = widget.variant;
    if (variant != null) {
      final VariantPuzzle puzzle = generateVariantPuzzle(variant, difficulty);
      return GameController.newVariantGame(
        settings: widget.controller,
        puzzle: puzzle,
      );
    }
    final Puzzle puzzle = generatePuzzle(difficulty, size: widget.size);
    return GameController.newGame(settings: widget.controller, puzzle: puzzle);
  }

  Future<void> _generateInitial() async {
    await Future<void>.delayed(Duration.zero);
    if (!mounted) return;
    final GameController game = _buildPuzzle(widget.difficulty);
    if (!mounted) {
      game.discard();
      game.dispose();
      return;
    }
    setState(() {
      _game = game;
      _selected = _firstEmpty(game.state);
    });
  }

  String _titleFor(GameController? game) {
    final SudokuVariant? variant = widget.variant;
    if (variant != null) return t.variantName(variant);
    return t.gameTitle(game?.size.size ?? widget.size.size);
  }

  (int, int)? _firstEmpty(GameState state) {
    for (int r = 0; r < state.size.size; r++) {
      for (int c = 0; c < state.size.size; c++) {
        if (state.grid[r][c] == 0) return (r, c);
      }
    }
    return null;
  }

  @override
  void dispose() {
    _hintTimer?.cancel();
    _game?.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _toast(String message, {Duration? duration}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          duration: duration ?? const Duration(milliseconds: 1100),
        ),
      );
  }

  // ==================== 操作 ====================

  void _onTapCell(int r, int c) {
    _focusNode.requestFocus();
    setState(() => _selected = (r, c));
  }

  Future<void> _handleDigit(int value) async {
    final GameController? game = _game;
    final (int, int)? selected = _selected;
    if (game == null || selected == null) return;
    _focusNode.requestFocus();
    if (_notesMode) {
      game.inputNote(selected.$1, selected.$2, value);
      return;
    }
    await game.enterDigit(selected.$1, selected.$2, value);
    if (!mounted) return;
    if (game.solved) await _showWinDialog(game);
  }

  void _handleErase() {
    final GameController? game = _game;
    final (int, int)? selected = _selected;
    if (game == null || selected == null) return;
    game.erase(selected.$1, selected.$2);
  }

  Future<void> _handleHint() async {
    final GameController? game = _game;
    if (game == null) return;
    final bool applied = await game.hint();
    if (!mounted) return;
    if (!applied) {
      _toast(t.nothingToHint, duration: const Duration(milliseconds: 1400));
      return;
    }
    final (int, int)? cell = game.lastHintCell;
    _hintTimer?.cancel();
    setState(() {
      _hintIndex = cell == null ? null : cell.$1 * game.size.size + cell.$2;
      if (cell != null) _selected = cell;
    });
    _hintTimer = Timer(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => _hintIndex = null);
    });
    if (game.solved) await _showWinDialog(game);
  }

  void _handleUndo() {
    final GameController? game = _game;
    if (game == null) return;
    final bool undone = game.undo();
    if (!undone) return;
    _hintTimer?.cancel();
    setState(() => _hintIndex = null);
    _toast(t.undoDone, duration: const Duration(milliseconds: 800));
  }

  Future<void> _handleRestart() async {
    final GameController? game = _game;
    if (game == null) return;
    if (!game.solved && hasPlayerProgress(game.state)) {
      final bool ok = await showConfirmDialog(
        context,
        title: t.confirmRestartTitle,
        body: t.confirmRestartBody,
        cancelLabel: t.cancelLabel,
        confirmLabel: t.confirmRestartAction,
        destructive: true,
      );
      if (!ok || !mounted) return;
    }
    game.restart();
    _afterRestart(game);
  }

  Future<void> _handleDifficultyChanged(Difficulty difficulty) async {
    final GameController? game = _game;
    if (game == null || game.solved || difficulty == game.difficulty) return;
    final bool ok = await showConfirmDialog(
      context,
      title: t.confirmRestartTitle,
      body: t.confirmRestartBody,
      cancelLabel: t.cancelLabel,
      confirmLabel: t.confirmRestartAction,
      destructive: true,
    );
    if (!ok || !mounted) return;
    game.setDifficulty(difficulty);
    game.restart();
    _afterRestart(game);
  }

  void _afterRestart(GameController game) {
    _hintTimer?.cancel();
    setState(() {
      _selected = _firstEmpty(game.state);
      _notesMode = false;
      _hintIndex = null;
      _winDialogOpen = false;
    });
    _toast(t.restartDone, duration: const Duration(milliseconds: 900));
  }

  Future<void> _startNewGame({Difficulty? difficulty}) async {
    final GameController? game = _game;
    if (game != null && !game.solved && hasPlayerProgress(game.state)) {
      final bool ok = await showConfirmDialog(
        context,
        title: t.confirmNewTitle,
        body: t.confirmNewBody,
        cancelLabel: t.cancelLabel,
        confirmLabel: t.confirmNewAction,
        destructive: true,
      );
      if (!ok || !mounted) return;
    }
    await _discardAndGenerate(
      difficulty ?? game?.difficulty ?? widget.difficulty,
    );
  }

  Future<void> _discardAndGenerate(Difficulty difficulty) async {
    final GameController? old = _game;
    if (old != null) {
      old.discard();
      old.dispose();
    }
    _hintTimer?.cancel();
    setState(() {
      _game = null;
      _selected = null;
      _notesMode = false;
      _hintIndex = null;
      _winDialogOpen = false;
    });
    final SudokuVariant? variant = widget.variant;
    if (variant != null) {
      await widget.controller.clearVariantGame(variant);
    } else {
      await widget.controller.clearGame(widget.size);
    }
    await Future<void>.delayed(Duration.zero);
    if (!mounted) return;
    final GameController game = _buildPuzzle(difficulty);
    if (!mounted) {
      game.discard();
      game.dispose();
      return;
    }
    setState(() {
      _game = game;
      _selected = _firstEmpty(game.state);
    });
  }

  Future<void> _showWinDialog(GameController game) async {
    if (_winDialogOpen || !mounted) return;
    final WinResult? result = game.winResult;
    if (result == null) return;
    _winDialogOpen = true;
    final _WinAction? action = await showDialog<_WinAction>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) =>
          _WinDialog(game: game, result: result),
    );
    if (!mounted) return;
    switch (action) {
      case _WinAction.again:
        await _discardAndGenerate(game.difficulty);
      case _WinAction.learn:
        Navigator.of(context).pop();
      case null:
        break;
    }
  }

  // ==================== 键盘 ====================

  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final GameController? game = _game;
    if (game == null) return KeyEventResult.ignored;
    final LogicalKeyboardKey key = event.logicalKey;
    final int n = game.size.size;

    (int, int) move((int, int) current, int dr, int dc) {
      final int r = (current.$1 + dr).clamp(0, n - 1);
      final int c = (current.$2 + dc).clamp(0, n - 1);
      return (r, c);
    }

    if (key == LogicalKeyboardKey.arrowUp ||
        key == LogicalKeyboardKey.arrowDown ||
        key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.arrowRight) {
      final (int, int) current = _selected ?? _firstEmpty(game.state) ?? (0, 0);
      final (int, int) next = switch (key) {
        LogicalKeyboardKey.arrowUp => move(current, -1, 0),
        LogicalKeyboardKey.arrowDown => move(current, 1, 0),
        LogicalKeyboardKey.arrowLeft => move(current, 0, -1),
        _ => move(current, 0, 1),
      };
      setState(() => _selected = next);
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.backspace ||
        key == LogicalKeyboardKey.delete) {
      _handleErase();
      return KeyEventResult.handled;
    }

    final int? digit = _digitForKey(key);
    if (digit != null) {
      if (digit == 0) {
        _handleErase();
      } else {
        unawaited(_handleDigit(digit));
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.keyN) {
      setState(() => _notesMode = !_notesMode);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyH) {
      unawaited(_handleHint());
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyU) {
      _handleUndo();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyZ &&
        (HardwareKeyboard.instance.isControlPressed ||
            HardwareKeyboard.instance.isMetaPressed)) {
      _handleUndo();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  int? _digitForKey(LogicalKeyboardKey key) {
    final Map<LogicalKeyboardKey, int> map = <LogicalKeyboardKey, int>{
      LogicalKeyboardKey.digit0: 0,
      LogicalKeyboardKey.digit1: 1,
      LogicalKeyboardKey.digit2: 2,
      LogicalKeyboardKey.digit3: 3,
      LogicalKeyboardKey.digit4: 4,
      LogicalKeyboardKey.digit5: 5,
      LogicalKeyboardKey.digit6: 6,
      LogicalKeyboardKey.digit7: 7,
      LogicalKeyboardKey.digit8: 8,
      LogicalKeyboardKey.digit9: 9,
      LogicalKeyboardKey.numpad0: 0,
      LogicalKeyboardKey.numpad1: 1,
      LogicalKeyboardKey.numpad2: 2,
      LogicalKeyboardKey.numpad3: 3,
      LogicalKeyboardKey.numpad4: 4,
      LogicalKeyboardKey.numpad5: 5,
      LogicalKeyboardKey.numpad6: 6,
      LogicalKeyboardKey.numpad7: 7,
      LogicalKeyboardKey.numpad8: 8,
      LogicalKeyboardKey.numpad9: 9,
    };
    return map[key];
  }

  // ==================== 构建 ====================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: <Widget>[
          const Positioned.fill(child: AmbientBackground()),
          SafeArea(
            child: Focus(
              focusNode: _focusNode,
              autofocus: true,
              onKeyEvent: _onKeyEvent,
              child: _game == null
                  ? _buildLoading()
                  : ListenableBuilder(
                      listenable: _game!,
                      builder: (BuildContext context, Widget? _) {
                        return _buildGame(context, _game!);
                      },
                    ),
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
                key: const Key('game-loading'),
                color: AppColors.primary,
              ),
              const SizedBox(height: 16),
              Text(
                _titleFor(null),
                style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
        Positioned(
          top: 4,
          left: 4,
          child: IconButton(
            key: const Key('game-back'),
            tooltip: t.backLabel,
            onPressed: () => Navigator.of(context).pop(),
            icon: Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
          ),
        ),
      ],
    );
  }

  Widget _buildGame(BuildContext context, GameController game) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool wide = constraints.maxWidth >= 980;
        final double horizontal = constraints.maxWidth >= 720 ? 24 : 14;
        final GameState state = game.state;
        final VariantSpec? spec = state.spec;
        final Set<int> conflicts = state.variant != null && spec != null
            ? variantConflictSet(state.grid, spec)
            : conflictSet(state.grid);
        final SudokuBoard board = SudokuBoard(
          state: state,
          selected: _selected,
          conflicts: conflicts,
          hintIndex: _hintIndex,
          highlightSame: game.highlightSame,
          highlightPeers: game.highlightPeers,
          onTapCell: _onTapCell,
        );
        final Widget header = _buildHeader(context, game);
        final Widget stats = _StatsRow(game: game);
        final Widget controls = _buildControls(game, state);

        if (wide) {
          return Column(
            children: <Widget>[
              header,
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1180),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        horizontal,
                        0,
                        horizontal,
                        20,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: <Widget>[
                          Expanded(
                            child: Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 640,
                                ),
                                child: board,
                              ),
                            ),
                          ),
                          const SizedBox(width: 26),
                          SizedBox(
                            width: 356,
                            child: SingleChildScrollView(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: <Widget>[
                                  stats,
                                  const SizedBox(height: 14),
                                  controls,
                                  const SizedBox(height: 12),
                                  _KeyboardHintCard(text: t.keyboardHint),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        }

        return Column(
          children: <Widget>[
            header,
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(horizontal, 2, horizontal, 22),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 620),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        stats,
                        const SizedBox(height: 12),
                        _BoardSlot(child: board),
                        const SizedBox(height: 14),
                        controls,
                        if (constraints.maxWidth >= 700) ...<Widget>[
                          const SizedBox(height: 12),
                          _KeyboardHintCard(text: t.keyboardHint),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, GameController game) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1180),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
          child: Row(
            children: <Widget>[
              IconButton(
                key: const Key('game-back'),
                tooltip: t.backLabel,
                onPressed: () => Navigator.of(context).pop(),
                icon: Icon(
                  Icons.arrow_back_rounded,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      _titleFor(game),
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      widget.variant != null
                          ? '${t.difficultyLabel(game.difficulty)} · 9×9'
                          : t.difficultyLabel(game.difficulty),
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                key: const Key('game-new'),
                onPressed: () => _startNewGame(),
                icon: Icon(
                  Icons.add_circle_outline_rounded,
                  size: 18,
                  color: AppColors.primary,
                ),
                label: Text(
                  t.newGameLabel,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildControls(GameController game, GameState state) {
    final int n = state.size.size;
    final int selectedValue = _selected == null
        ? 0
        : state.grid[_selected!.$1][_selected!.$2];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SegmentedSelector<Difficulty>(
          selected: game.difficulty,
          onChanged: _handleDifficultyChanged,
          options: <SelectorOption<Difficulty>>[
            for (final Difficulty difficulty in Difficulty.all)
              SelectorOption<Difficulty>(
                value: difficulty,
                label: t.difficultyLabel(difficulty),
                key: Key('game-difficulty-${difficulty.code}'),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: <Widget>[
            Expanded(
              child: _ActionButton(
                buttonKey: const Key('game-action-notes'),
                icon: _notesMode
                    ? Icons.edit_note_rounded
                    : Icons.edit_outlined,
                label: t.notesLabel,
                active: _notesMode,
                tooltip: _notesMode ? t.notesModeOn : t.notesModeOff,
                onPressed: () => setState(() => _notesMode = !_notesMode),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _ActionButton(
                buttonKey: const Key('game-action-erase'),
                icon: Icons.backspace_outlined,
                label: t.eraseLabel,
                onPressed: _handleErase,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _ActionButton(
                buttonKey: const Key('game-action-hint'),
                icon: Icons.lightbulb_outline_rounded,
                label: t.hintLabel,
                onPressed: () => unawaited(_handleHint()),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _ActionButton(
                buttonKey: const Key('game-action-undo'),
                icon: Icons.undo_rounded,
                label: t.undoLabel,
                onPressed: game.canUndo ? _handleUndo : null,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _ActionButton(
                buttonKey: const Key('game-action-restart'),
                icon: Icons.restart_alt_rounded,
                label: t.restartLabel,
                onPressed: () => unawaited(_handleRestart()),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: n == 4 ? 4 : (n == 6 ? 6 : 5),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: n == 6 ? 1.0 : 1.15,
          ),
          itemCount: n,
          itemBuilder: (BuildContext context, int index) {
            final int value = index + 1;
            final int remaining = (n - countValue(state.grid, value)).clamp(
              0,
              n,
            );
            final bool enabled = remaining > 0 || _notesMode;
            return _NumberButton(
              key: Key('game-num-$value'),
              value: value,
              remaining: remaining,
              enabled: enabled,
              active: selectedValue == value,
              notesMode: _notesMode,
              onPressed: enabled ? () => unawaited(_handleDigit(value)) : null,
            );
          },
        ),
      ],
    );
  }
}

/// 窄屏时给棋盘留出最大宽度并居中。
class _BoardSlot extends StatelessWidget {
  const _BoardSlot({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: child,
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.game});

  final GameController game;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: _StatTile(
            icon: Icons.timer_outlined,
            color: AppColors.primary,
            label: t.timeLabel,
            valueKey: const Key('stat-time'),
            value: formatTime(game.elapsed),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _StatTile(
            icon: Icons.emoji_events_outlined,
            color: AppColors.warning,
            label: t.bestLabelShort,
            valueKey: const Key('stat-best'),
            value: formatBest(game.bestTime),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _StatTile(
            icon: Icons.crop_square_rounded,
            color: AppColors.secondary,
            label: t.emptyLabel,
            valueKey: const Key('stat-empty'),
            value: '${emptyCount(game.state)}',
          ),
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
    required this.valueKey,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String value;
  final Key valueKey;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.outline.withValues(alpha: 0.6)),
      ),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 17, color: color),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  key: valueKey,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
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

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.buttonKey,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.active = false,
    this.tooltip,
  });

  final Key buttonKey;
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool active;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null;
    final Color foreground = active
        ? AppColors.primary
        : enabled
        ? AppColors.textPrimary
        : AppColors.textSecondary.withValues(alpha: 0.45);
    final Widget button = Material(
      color: Colors.transparent,
      child: InkWell(
        key: buttonKey,
        borderRadius: BorderRadius.circular(13),
        onTap: onPressed,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 2),
          decoration: BoxDecoration(
            color: active
                ? AppColors.primary.withValues(alpha: 0.16)
                : AppColors.surface,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: active
                  ? AppColors.primary.withValues(alpha: 0.65)
                  : AppColors.outline.withValues(alpha: enabled ? 0.6 : 0.3),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 20, color: foreground),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: foreground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}

class _NumberButton extends StatelessWidget {
  const _NumberButton({
    super.key,
    required this.value,
    required this.remaining,
    required this.enabled,
    required this.active,
    required this.notesMode,
    required this.onPressed,
  });

  final int value;
  final int remaining;
  final bool enabled;
  final bool active;
  final bool notesMode;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final Color digitColor = active
        ? AppColors.primary
        : enabled
        ? AppColors.textPrimary
        : AppColors.textSecondary.withValues(alpha: 0.4);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: onPressed,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          decoration: BoxDecoration(
            color: active
                ? AppColors.primary.withValues(alpha: 0.18)
                : AppColors.surface,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: active
                  ? AppColors.primary.withValues(alpha: 0.8)
                  : AppColors.outline.withValues(alpha: enabled ? 0.6 : 0.28),
            ),
          ),
          child: Stack(
            children: <Widget>[
              Center(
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
              if (!notesMode)
                Positioned(
                  top: 4,
                  right: 6,
                  child: Text(
                    '$remaining',
                    style: TextStyle(
                      fontSize: 9.5,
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

class _KeyboardHintCard extends StatelessWidget {
  const _KeyboardHintCard({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.outline.withValues(alpha: 0.55)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            Icons.keyboard_outlined,
            size: 16,
            color: AppColors.textSecondary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 11.5,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum _WinAction { again, learn }

class _WinDialog extends StatelessWidget {
  const _WinDialog({required this.game, required this.result});

  final GameController game;
  final WinResult result;

  @override
  Widget build(BuildContext context) {
    final GridSize? unlocked = result.newlyUnlocked;
    return Dialog(
      key: const Key('win-dialog'),
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 430),
        child: Container(
          padding: const EdgeInsets.fromLTRB(24, 26, 24, 20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: AppColors.outline.withValues(alpha: 0.7)),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35),
                blurRadius: 36,
                offset: const Offset(0, 16),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: <Color>[AppColors.primary, AppColors.secondary],
                  ),
                ),
                child: Icon(
                  Icons.emoji_events_rounded,
                  size: 34,
                  color: AppColors.onPrimary,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                t.solvedTitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                t.solvedTime(formatTime(game.elapsed)),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 8),
              if (result.isNewBest)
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
                        Icons.star_rounded,
                        size: 15,
                        color: AppColors.warning,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          t.solvedNewRecord,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.warning,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 6),
              Text(
                t.solvedCurrentBest(formatBest(game.bestTime)),
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                ),
              ),
              if (unlocked != null) ...<Widget>[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.tertiary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.tertiary.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.lock_open_rounded,
                        size: 17,
                        color: AppColors.tertiary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          t.solvedUnlock(unlocked.size),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.tertiary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  key: const Key('win-play-again'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.onPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  onPressed: () => Navigator.of(context).pop(_WinAction.again),
                  child: Text(
                    t.playAgain,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 9),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: OutlinedButton(
                  key: const Key('win-back'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textSecondary,
                    side: BorderSide(
                      color: AppColors.outline.withValues(alpha: 0.8),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  onPressed: () => Navigator.of(context).pop(_WinAction.learn),
                  child: Text(
                    game.variant != null ? t.backLabel : t.backToLearn,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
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
