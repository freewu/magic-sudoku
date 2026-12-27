import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../theme/battle_colors.dart';

/// 对战玩家颜色选择器：一排可点击的色块，选中项带描边与对勾。
class BattleColorPicker extends StatelessWidget {
  const BattleColorPicker({
    super.key,
    required this.selected,
    required this.onChanged,
    required this.keyPrefix,
  });

  /// 当前选中的 ARGB 颜色值。
  final int selected;
  final ValueChanged<int> onChanged;

  /// 色块 Key 前缀，实际 Key 为 `$keyPrefix-$index`。
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: <Widget>[
        for (int i = 0; i < kBattleColorValues.length; i++)
          _ColorChip(
            chipKey: Key('$keyPrefix-$i'),
            color: battleColorOf(kBattleColorValues[i]),
            selected: kBattleColorValues[i] == selected,
            onTap: () => onChanged(kBattleColorValues[i]),
          ),
      ],
    );
  }
}

class _ColorChip extends StatelessWidget {
  const _ColorChip({
    required this.chipKey,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Key chipKey;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color checkColor = color.computeLuminance() > 0.55
        ? const Color(0xFF101828)
        : Colors.white;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: chipKey,
        borderRadius: BorderRadius.circular(99),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected
                  ? AppColors.textPrimary
                  : AppColors.outline.withValues(alpha: 0.7),
              width: selected ? 3 : 1,
            ),
            boxShadow: selected
                ? <BoxShadow>[
                    BoxShadow(
                      color: color.withValues(alpha: 0.45),
                      blurRadius: 10,
                    ),
                  ]
                : null,
          ),
          child: selected
              ? Icon(Icons.check_rounded, size: 21, color: checkColor)
              : null,
        ),
      ),
    );
  }
}
