import 'package:material_ui/material_ui.dart';

import '../../l10n/app_i18n.dart';
import '../../theme/app_theme.dart';

/// 首次进入时展示的玩法引导弹窗。
Future<void> showWelcomeDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext dialogContext) => const _WelcomeDialog(),
  );
}

class _WelcomeDialog extends StatelessWidget {
  const _WelcomeDialog();

  @override
  Widget build(BuildContext context) {
    final double maxHeight = MediaQuery.sizeOf(context).height * 0.86;
    final List<_WelcomeStep> steps = <_WelcomeStep>[
      _WelcomeStep(
        title: t.welcomeStep1Title,
        description: t.welcomeStep1Desc,
        leading: const _MiniBoard(),
      ),
      _WelcomeStep(
        title: t.welcomeStep2Title,
        description: t.welcomeStep2Desc,
        icon: Icons.grid_on_rounded,
        color: AppColors.error,
      ),
      _WelcomeStep(
        title: t.welcomeStep3Title,
        description: t.welcomeStep3Desc,
        icon: Icons.lightbulb_outline_rounded,
        color: AppColors.warning,
      ),
      _WelcomeStep(
        title: t.welcomeStep4Title,
        description: t.welcomeStep4Desc,
        icon: Icons.lock_open_rounded,
        color: AppColors.tertiary,
      ),
    ];

    return Dialog(
      key: const Key('welcome-dialog'),
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(20),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 560, maxHeight: maxHeight),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: AppColors.outline.withValues(alpha: 0.7)),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35),
                blurRadius: 40,
                offset: const Offset(0, 18),
              ),
            ],
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: <Color>[
                            AppColors.primary,
                            AppColors.secondary,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(
                        Icons.grid_view_rounded,
                        color: AppColors.onPrimary,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            t.welcomeTitle,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            t.welcomeSubtitle,
                            style: TextStyle(
                              fontSize: 13.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                for (final _WelcomeStep step in steps) ...<Widget>[
                  _StepRow(step: step),
                  if (step != steps.last) const SizedBox(height: 14),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  height: 50,
                  child: FilledButton(
                    key: const Key('welcome-start'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.onPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      t.welcomeGetStarted,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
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

class _WelcomeStep {
  const _WelcomeStep({
    required this.title,
    required this.description,
    this.icon,
    this.color,
    this.leading,
  });

  final String title;
  final String description;
  final IconData? icon;
  final Color? color;
  final Widget? leading;
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.step});

  final _WelcomeStep step;

  @override
  Widget build(BuildContext context) {
    final Color accent = step.color ?? AppColors.primary;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (step.leading != null)
          step.leading!
        else
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(step.icon, color: accent, size: 22),
          ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                step.title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                step.description,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 44×44 的 4×4 迷你棋盘，展示「填数」的示意。
class _MiniBoard extends StatelessWidget {
  const _MiniBoard();

  @override
  Widget build(BuildContext context) {
    const List<List<int>> values = <List<int>>[
      <int>[1, 0, 3, 4],
      <int>[0, 4, 0, 2],
      <int>[3, 1, 2, 0],
      <int>[4, 2, 0, 3],
    ];
    return Container(
      width: 44,
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(13),
      ),
      child: GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 4,
          mainAxisSpacing: 1.5,
          crossAxisSpacing: 1.5,
        ),
        itemCount: 16,
        itemBuilder: (BuildContext context, int index) {
          final int value = values[index ~/ 4][index % 4];
          final bool filled = value != 0;
          return DecoratedBox(
            decoration: BoxDecoration(
              color: filled
                  ? AppColors.primary.withValues(alpha: 0.55)
                  : AppColors.surfaceHigh,
              borderRadius: BorderRadius.circular(1.5),
            ),
          );
        },
      ),
    );
  }
}
