import 'package:material_ui/material_ui.dart';

import '../../l10n/app_i18n.dart';
import '../../theme/app_theme.dart';

/// 入门 / 高阶卡片上的「对战模式」入口按钮。
class BattleEntryButton extends StatelessWidget {
  const BattleEntryButton({
    super.key,
    required this.buttonKey,
    required this.accent,
    required this.onTap,
  });

  final Key buttonKey;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: buttonKey,
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          height: 40,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: accent.withValues(alpha: 0.45)),
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(Icons.people_alt_rounded, size: 17, color: accent),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  t.battleMode,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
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
