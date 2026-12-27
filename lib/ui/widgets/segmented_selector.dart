import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';

/// 一个选项：值、文案、可选图标与测试用 Key。
class SelectorOption<T> {
  const SelectorOption({
    required this.value,
    required this.label,
    this.icon,
    this.key,
  });

  final T value;
  final String label;
  final IconData? icon;
  final Key? key;
}

/// 分段选择器：圆角容器内横向排列选项，支持换行。
class SegmentedSelector<T> extends StatelessWidget {
  const SegmentedSelector({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.wrap = false,
  });

  final List<SelectorOption<T>> options;
  final T selected;
  final ValueChanged<T> onChanged;

  /// true 时选项宽度自适应并可换行（如 5 种语言），false 时等宽铺满。
  final bool wrap;

  Widget _buildOption(SelectorOption<T> option) {
    final bool isSelected = option.value == selected;
    final Widget content = AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isSelected
            ? AppColors.primary.withValues(alpha: 0.16)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.75)
              : Colors.transparent,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          if (option.icon != null) ...<Widget>[
            Icon(
              option.icon,
              size: 16,
              color: isSelected ? AppColors.primary : AppColors.textSecondary,
            ),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                option.label,
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected
                      ? AppColors.primary
                      : AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ],
      ),
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: option.key,
        borderRadius: BorderRadius.circular(11),
        onTap: isSelected ? null : () => onChanged(option.value),
        child: content,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget content;
    if (wrap) {
      content = Wrap(
        spacing: 8,
        runSpacing: 8,
        children: options.map(_buildOption).toList(),
      );
    } else {
      content = Row(
        children: <Widget>[
          for (final SelectorOption<T> option in options)
            Expanded(child: _buildOption(option)),
        ],
      );
    }
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.outline.withValues(alpha: 0.6)),
      ),
      child: content,
    );
  }
}
