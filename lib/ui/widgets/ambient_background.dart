import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';

/// 页面底层的渐变背景与柔和光斑，避免大面积纯色显得单调。
class AmbientBackground extends StatelessWidget {
  const AmbientBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final bool dark = AppColors.active.isDark;
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              AppColors.background,
              Color.lerp(
                AppColors.background,
                AppColors.primary,
                dark ? 0.06 : 0.03,
              )!,
              AppColors.background,
            ],
          ),
        ),
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: <Widget>[
            Positioned(
              top: -140,
              right: -90,
              child: _Glow(
                size: 380,
                color: AppColors.primary.withValues(alpha: dark ? 0.16 : 0.10),
              ),
            ),
            Positioned(
              bottom: -170,
              left: -120,
              child: _Glow(
                size: 420,
                color: AppColors.secondary.withValues(
                  alpha: dark ? 0.10 : 0.07,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: <Color>[color, color.withValues(alpha: 0)],
        ),
      ),
    );
  }
}
