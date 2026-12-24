import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/common.dart';

class _ShellTab {
  const _ShellTab({
    required this.path,
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  final String path;
  final String label;
  final IconData icon;
  final IconData activeIcon;
}

const _tabs = <_ShellTab>[
  _ShellTab(
    path: '/feed',
    label: 'HOME',
    icon: Icons.dynamic_feed_outlined,
    activeIcon: Icons.dynamic_feed_rounded,
  ),
  _ShellTab(
    path: '/map',
    label: 'MAPS',
    icon: Icons.explore_outlined,
    activeIcon: Icons.explore_rounded,
  ),
  _ShellTab(
    path: '/ride',
    label: 'RIDE',
    icon: Icons.bolt_outlined,
    activeIcon: Icons.bolt_rounded,
  ),
  _ShellTab(
    path: '/quests',
    label: 'QUEST',
    icon: Icons.flag_outlined,
    activeIcon: Icons.flag_rounded,
  ),
  _ShellTab(
    path: '/voice',
    label: 'VOICE',
    icon: Icons.graphic_eq_outlined,
    activeIcon: Icons.graphic_eq_rounded,
  ),
  _ShellTab(
    path: '/garage',
    label: 'GARAGE',
    icon: Icons.two_wheeler_outlined,
    activeIcon: Icons.two_wheeler_rounded,
  ),
  _ShellTab(
    path: '/who-rides',
    label: 'CREW',
    icon: Icons.diversity_3_outlined,
    activeIcon: Icons.diversity_3_rounded,
  ),
  _ShellTab(
    path: '/clubs',
    label: 'CLUBS',
    icon: Icons.groups_2_outlined,
    activeIcon: Icons.groups_2_rounded,
  ),
  _ShellTab(
    path: '/music',
    label: 'WAVE',
    icon: Icons.music_note_outlined,
    activeIcon: Icons.music_note_rounded,
  ),
  _ShellTab(
    path: '/profile',
    label: 'PROFILE',
    icon: Icons.person_outline_rounded,
    activeIcon: Icons.person_rounded,
  ),
];

/// Root shell for the ten TWIND screens. Phones get a compact two-row dock,
/// wide screens get a side rail. Screen switches animate without rebuilding
/// the router navigator (so navigation state is preserved).
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final content = _AnimatedContent(location: location, child: child);
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 840) {
          return Scaffold(
            backgroundColor: AppColors.bg,
            body: Row(
              children: [
                _SideRail(location: location),
                Expanded(child: content),
              ],
            ),
          );
        }
        return Scaffold(
          backgroundColor: AppColors.bg,
          body: content,
          bottomNavigationBar: _BottomDock(location: location),
        );
      },
    );
  }
}

class _AnimatedContent extends StatefulWidget {
  const _AnimatedContent({required this.location, required this.child});

  final String location;
  final Widget child;

  @override
  State<_AnimatedContent> createState() => _AnimatedContentState();
}

class _AnimatedContentState extends State<_AnimatedContent>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
    value: 1,
  );

  @override
  void didUpdateWidget(covariant _AnimatedContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.location != widget.location) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curve = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    return FadeTransition(
      opacity: Tween<double>(begin: 0.35, end: 1).animate(curve),
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.025, 0),
          end: Offset.zero,
        ).animate(curve),
        child: widget.child,
      ),
    );
  }
}

bool _isActive(String location, _ShellTab tab) =>
    location == tab.path || location.startsWith('${tab.path}/');

/// Bottom dock for phones: only the three primary TWIND destinations stay on
/// the bar, while the remaining sections live in a "Меню" sheet so the bar
/// stays light and readable on narrow screens.
class _BottomDock extends StatelessWidget {
  const _BottomDock({required this.location});
  final String location;

  static const _primaryCount = 3;

  Future<void> _openMenu(
    BuildContext context,
    List<_ShellTab> tabs,
  ) async {
    await showAppSheet<void>(
      context,
      title: tr('Меню'),
      subtitle: tr('Остальные разделы TWIND'),
      builder: (sheetContext) => Column(
        children: [
          for (final t in tabs)
            _MenuTile(
              tab: t,
              active: _isActive(location, t),
              onTap: () {
                Navigator.of(sheetContext).pop();
                context.go(t.path);
              },
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final primary = _tabs.take(_primaryCount).toList();
    final secondary = _tabs.skip(_primaryCount).toList();
    final secondaryActive = secondary.any((t) => _isActive(location, t));
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF0E1015),
        border: Border(top: BorderSide(color: AppColors.stroke)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 4, 4),
          child: Row(
            children: [
              for (final t in primary)
                Expanded(
                  child: _DockItem(tab: t, active: _isActive(location, t)),
                ),
              Expanded(
                child: _MenuDockItem(
                  active: secondaryActive,
                  onTap: () => _openMenu(context, secondary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuDockItem extends StatelessWidget {
  const _MenuDockItem({required this.active, required this.onTap});
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tint = active ? AppColors.orange : AppColors.textDim;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        height: 46,
        margin: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          color: active
              ? AppColors.orange.withValues(alpha: 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.menu_rounded, size: 19, color: tint),
            const SizedBox(height: 2),
            Text(
              tr('Меню'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.body(
                9.5,
                weight: active ? FontWeight.w800 : FontWeight.w600,
                color: active ? AppColors.orange : AppColors.textDim,
                letterSpacing: 0.3,
                height: 1.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.tab,
    required this.active,
    required this.onTap,
  });
  final _ShellTab tab;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tint = active ? AppColors.orange : AppColors.textDim;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: active
                ? AppColors.orange.withValues(alpha: 0.12)
                : AppColors.cardHi,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: active ? AppColors.orange : AppColors.stroke,
            ),
          ),
          child: Row(
            children: [
              Icon(
                active ? tab.activeIcon : tab.icon,
                size: 22,
                color: active ? AppColors.orange : AppColors.text,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  tab.label,
                  style: AppText.body(
                    13,
                    weight: FontWeight.w700,
                    color: active ? AppColors.orange : AppColors.text,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              Icon(Icons.chevron_right_rounded, size: 20, color: tint),
            ],
          ),
        ),
      ),
    );
  }
}

class _DockItem extends StatelessWidget {
  const _DockItem({required this.tab, required this.active});
  final _ShellTab tab;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final isRide = tab.path == '/ride';
    final tint = active || isRide ? AppColors.orange : AppColors.textDim;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => context.go(tab.path),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        height: 46,
        margin: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          color: active
              ? AppColors.orange.withValues(alpha: 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(active ? tab.activeIcon : tab.icon, size: 19, color: tint),
            const SizedBox(height: 2),
            Text(
              tab.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.body(
                9.5,
                weight: active ? FontWeight.w800 : FontWeight.w600,
                color: active ? AppColors.orange : AppColors.textDim,
                letterSpacing: 0.5,
                height: 1.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SideRail extends StatelessWidget {
  const _SideRail({required this.location});
  final String location;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 96,
      decoration: const BoxDecoration(
        color: Color(0xFF0E1015),
        border: Border(right: BorderSide(color: AppColors.stroke)),
      ),
      child: SafeArea(
        right: false,
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(0, 16, 0, 12),
              child: AppLogo(size: 13),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  children: [
                    for (final t in _tabs)
                      _RailItem(tab: t, active: _isActive(location, t)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({required this.tab, required this.active});
  final _ShellTab tab;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final isRide = tab.path == '/ride';
    final tint = active || isRide ? AppColors.orange : AppColors.textDim;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => context.go(tab.path),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        height: 50,
        margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        decoration: BoxDecoration(
          color: active
              ? AppColors.orange.withValues(alpha: 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(active ? tab.activeIcon : tab.icon, size: 20, color: tint),
            const SizedBox(height: 2),
            Text(
              tab.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.body(
                9.5,
                weight: active ? FontWeight.w800 : FontWeight.w600,
                color: active ? AppColors.orange : AppColors.textDim,
                letterSpacing: 0.5,
                height: 1.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
