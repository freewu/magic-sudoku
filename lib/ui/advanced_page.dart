import 'package:flutter/material.dart';

import '../l10n/app_i18n.dart';
import '../theme/app_theme.dart';
import 'widgets/page_header.dart';

/// 高阶页：本期占位，后续版本再接入具体玩法。
class AdvancedPage extends StatelessWidget {
  const AdvancedPage({super.key});

  @override
  Widget build(BuildContext context) {
    final List<(IconData, String, String, Color)> features =
        <(IconData, String, String, Color)>[
          (
            Icons.auto_awesome_rounded,
            t.advancedFeature1Title,
            t.advancedFeature1Desc,
            AppColors.violet,
          ),
          (
            Icons.timer_outlined,
            t.advancedFeature2Title,
            t.advancedFeature2Desc,
            AppColors.orange,
          ),
          (
            Icons.calendar_today_rounded,
            t.advancedFeature3Title,
            t.advancedFeature3Desc,
            AppColors.tertiary,
          ),
        ];
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double horizontal = constraints.maxWidth >= 720 ? 32 : 18;
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(horizontal, 28, horizontal, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1040),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  PageHeader(
                    title: t.advancedTitle,
                    subtitle: t.advancedSubtitle,
                  ),
                  const SizedBox(height: 24),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 30,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: <Color>[
                          AppColors.violet.withValues(alpha: 0.18),
                          AppColors.surface,
                        ],
                      ),
                      border: Border.all(
                        color: AppColors.violet.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Column(
                      children: <Widget>[
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: AppColors.violet.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Icon(
                            Icons.hourglass_top_rounded,
                            size: 32,
                            color: AppColors.violet,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          t.advancedComingSoon,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          t.advancedSubtitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  for (int i = 0; i < features.length; i++) ...<Widget>[
                    Builder(
                      builder: (BuildContext context) {
                        final (
                          IconData icon,
                          String title,
                          String desc,
                          Color color,
                        ) = features[i];
                        return Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: AppColors.outline.withValues(alpha: 0.6),
                            ),
                          ),
                          child: Row(
                            children: <Widget>[
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: color.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(13),
                                ),
                                child: Icon(icon, color: color, size: 22),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      title,
                                      style: TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      desc,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.lock_outline_rounded,
                                size: 18,
                                color: AppColors.textSecondary,
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    if (i < features.length - 1) const SizedBox(height: 12),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
