import 'package:flutter/material.dart';

import '../l10n/app_i18n.dart';
import '../state/settings_controller.dart';
import '../theme/app_theme.dart';
import 'advanced_page.dart';
import 'learn_page.dart';
import 'ranking_page.dart';
import 'settings_page.dart';
import 'widgets/ambient_background.dart';
import 'widgets/welcome_dialog.dart';

/// 应用主页：宽屏用左侧导航栏，窄屏用底部导航栏，四个页面用 IndexedStack 保活。
class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.controller});

  final SettingsController controller;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybeShowWelcome();
    });
  }

  Future<void> _maybeShowWelcome() async {
    if (!mounted || widget.controller.welcomed) return;
    await showWelcomeDialog(context);
    if (!mounted) return;
    await widget.controller.markWelcomed();
  }

  void _select(int index) {
    if (index == _index) return;
    setState(() => _index = index);
  }

  List<_NavEntry> _entries() => <_NavEntry>[
    _NavEntry('learn', t.navLearn, Icons.grid_view_rounded),
    _NavEntry('advanced', t.navAdvanced, Icons.auto_awesome_rounded),
    _NavEntry('ranking', t.navRanking, Icons.leaderboard_rounded),
    _NavEntry('settings', t.navSettings, Icons.settings_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final SettingsController controller = widget.controller;
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, Widget? _) {
        final List<_NavEntry> entries = _entries();
        final Widget content = IndexedStack(
          index: _index,
          children: <Widget>[
            LearnPage(controller: controller),
            AdvancedPage(controller: controller),
            RankingPage(controller: controller),
            SettingsPage(controller: controller),
          ],
        );
        return Scaffold(
          backgroundColor: AppColors.background,
          body: Stack(
            children: <Widget>[
              const Positioned.fill(child: AmbientBackground()),
              LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  final bool wide = constraints.maxWidth >= 940;
                  if (wide) {
                    return SafeArea(
                      child: Row(
                        children: <Widget>[
                          _SideNav(
                            entries: entries,
                            selected: _index,
                            onSelect: _select,
                          ),
                          Expanded(child: content),
                        ],
                      ),
                    );
                  }
                  return SafeArea(
                    bottom: false,
                    child: Column(
                      children: <Widget>[
                        Expanded(child: content),
                        _BottomNav(
                          entries: entries,
                          selected: _index,
                          onSelect: _select,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class _NavEntry {
  const _NavEntry(this.id, this.label, this.icon);

  final String id;
  final String label;
  final IconData icon;
}

class _SideNav extends StatelessWidget {
  const _SideNav({
    required this.entries,
    required this.selected,
    required this.onSelect,
  });

  final List<_NavEntry> entries;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 232,
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.82),
        border: Border(
          right: BorderSide(color: AppColors.outline.withValues(alpha: 0.55)),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: <Widget>[
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: <Color>[AppColors.primary, AppColors.secondary],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.grid_view_rounded,
                    size: 22,
                    color: AppColors.onPrimary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    t.appTitle,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          for (int i = 0; i < entries.length; i++) ...<Widget>[
            _SideNavItem(
              entry: entries[i],
              selected: i == selected,
              onTap: () => onSelect(i),
            ),
            if (i < entries.length - 1) const SizedBox(height: 6),
          ],
          const Spacer(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              '4×4 · 6×6 · 9×9',
              style: TextStyle(
                fontSize: 11.5,
                letterSpacing: 0.4,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SideNavItem extends StatelessWidget {
  const _SideNavItem({
    required this.entry,
    required this.selected,
    required this.onTap,
  });

  final _NavEntry entry;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color foreground = selected
        ? AppColors.primary
        : AppColors.textSecondary;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: Key('nav-${entry.id}'),
        borderRadius: BorderRadius.circular(13),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primary.withValues(alpha: 0.13)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: selected
                  ? AppColors.primary.withValues(alpha: 0.3)
                  : Colors.transparent,
            ),
          ),
          child: Row(
            children: <Widget>[
              Icon(entry.icon, size: 20, color: foreground),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  entry.label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? AppColors.primary : AppColors.textPrimary,
                  ),
                ),
              ),
              if (selected)
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({
    required this.entries,
    required this.selected,
    required this.onSelect,
  });

  final List<_NavEntry> entries;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.96),
        border: Border(
          top: BorderSide(color: AppColors.outline.withValues(alpha: 0.55)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
          child: Row(
            children: <Widget>[
              for (int i = 0; i < entries.length; i++)
                Expanded(
                  child: _BottomNavItem(
                    entry: entries[i],
                    selected: i == selected,
                    onTap: () => onSelect(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  const _BottomNavItem({
    required this.entry,
    required this.selected,
    required this.onTap,
  });

  final _NavEntry entry;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color foreground = selected
        ? AppColors.primary
        : AppColors.textSecondary;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: Key('nav-${entry.id}'),
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.primary.withValues(alpha: 0.14)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Icon(entry.icon, size: 22, color: foreground),
              ),
              const SizedBox(height: 3),
              Text(
                entry.label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: foreground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
