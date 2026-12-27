import 'package:material_ui/material_ui.dart';

import '../../core/unlock_code.dart';
import '../../l10n/app_i18n.dart';
import '../../state/settings_controller.dart';
import '../../theme/app_theme.dart';

/// 三击版本号：激活对战调试模式，并保留原有的输入口令入口。
Future<void> handleVersionTripleTap(
  BuildContext context,
  SettingsController controller,
) async {
  final bool newlyActivated = !controller.battleDebugMode;
  controller.activateBattleDebugMode();
  await showUnlockCodeDialog(context, controller);
  if (!newlyActivated || !context.mounted) return;
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(t.battleDebugEnabled)));
}

/// 输入隐藏口令后解除全部限制。
Future<void> showUnlockCodeDialog(
  BuildContext context,
  SettingsController settingsController,
) async {
  final bool? unlocked = await showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) =>
        _UnlockCodeDialog(controller: settingsController),
  );
  if (unlocked != true || !context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(t.unlockCodeSuccess)));
}

class _UnlockCodeDialog extends StatefulWidget {
  const _UnlockCodeDialog({required this.controller});

  final SettingsController controller;

  @override
  State<_UnlockCodeDialog> createState() => _UnlockCodeDialogState();
}

class _UnlockCodeDialogState extends State<_UnlockCodeDialog> {
  final TextEditingController _textController = TextEditingController();
  bool _invalid = false;
  bool _submitting = false;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (!verifyUnlockCode(_textController.text)) {
      setState(() => _invalid = true);
      return;
    }
    setState(() => _submitting = true);
    await widget.controller.unlockAllGrids();
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      key: const Key('unlock-code-dialog'),
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: AppColors.outline.withValues(alpha: 0.7)),
      ),
      title: Text(
        t.unlockCodeTitle,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: TextField(
          key: const Key('unlock-code-input'),
          controller: _textController,
          autofocus: true,
          obscureText: true,
          enableSuggestions: false,
          autocorrect: false,
          style: TextStyle(color: AppColors.textPrimary),
          decoration: InputDecoration(
            hintText: t.unlockCodeHint,
            errorText: _invalid ? t.unlockCodeInvalid : null,
            filled: true,
            fillColor: AppColors.surfaceHigh,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: AppColors.outline.withValues(alpha: 0.6),
              ),
            ),
          ),
          onChanged: (_) {
            if (_invalid) setState(() => _invalid = false);
          },
          onSubmitted: (_) => _submit(),
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      actions: <Widget>[
        TextButton(
          key: const Key('unlock-code-cancel'),
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(
            t.cancelLabel,
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
        FilledButton(
          key: const Key('unlock-code-submit'),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.onPrimary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          onPressed: _submitting ? null : _submit,
          child: Text(t.unlockCodeAction),
        ),
      ],
    );
  }
}
