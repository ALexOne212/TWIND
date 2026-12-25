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
  _ShellTab(path: '/map', label: 'Карта', icon: Icons.explore_outlined, activeIcon: Icons.explore_rounded),
  _ShellTab(path: '/chats', label: 'Общение', icon: Icons.forum_outlined, activeIcon: Icons.forum_rounded),
  _ShellTab(path: '/profile', label: 'Профиль', icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded),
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
            backgroundColor: TwindAppearance.maybeOf(context)?.backgroundTone == 'graphite' ? AppColors.cardHi : AppColors.bg,
            body: Row(
              children: [
                _SideRail(location: location),
                Expanded(child: content),
              ],
            ),
          );
        }
        return Scaffold(
          backgroundColor: TwindAppearance.maybeOf(context)?.backgroundTone == 'graphite' ? AppColors.cardHi : AppColors.bg,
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
    location == tab.path || location.startsWith('${tab.path}/') ||
    (tab.path == '/map' && (location == '/ride' || location == '/who-rides')) ||
    (tab.path == '/chats' && location == '/clubs') ||
    (tab.path == '/profile' && location == '/garage');

/// Bottom dock for phones: only the three primary TWIND destinations stay on
/// the bar, while the remaining sections live in a "Меню" sheet so the bar
/// stays light and readable on narrow screens.
class _BottomDock extends StatelessWidget {
  const _BottomDock({required this.location});
  final String location;

  @override
  Widget build(BuildContext context) {
    final appearance = TwindAppearance.maybeOf(context);
    final accent = appearanceAccent(appearance?.glowColor ?? 'orange');
    final glow = appearance?.glowStrength ?? 0.5;
    final reduce = appearance?.reduceEffects ?? false;
    final base = appearance?.backgroundTone == 'graphite'
        ? AppColors.cardHi
        : AppColors.bgSoft;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(base, accent, 0.10 * glow)!,
            base,
          ],
        ),
        border: Border(
          top: BorderSide(
            color: accent.withValues(alpha: 0.2 + glow * 0.35),
          ),
        ),
        boxShadow: glow > 0 && !reduce
            ? [
                BoxShadow(
                  color: accent.withValues(alpha: glow * 0.18),
                  blurRadius: 18,
                  offset: const Offset(0, -4),
                ),
              ]
            : null,
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Row(
            children: [
              for (final tab in _tabs)
                Expanded(
                  child: _DockItem(
                    tab: tab,
                    active: _isActive(location, tab),
                  ),
                ),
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
    final accent = appearanceAccent(TwindAppearance.maybeOf(context)?.glowColor ?? 'orange');
    final tint = active || isRide ? accent : AppColors.textDim;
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
              ? accent.withValues(alpha: 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(active ? tab.activeIcon : tab.icon, size: 19, color: tint),
            const SizedBox(height: 2),
            Text(
              tr(tab.label),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.body(
                9.5,
                weight: active ? FontWeight.w800 : FontWeight.w600,
                color: active ? accent : AppColors.textDim,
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
    final appearance = TwindAppearance.maybeOf(context);
    final accent = appearanceAccent(appearance?.glowColor ?? 'orange');
    final glow = appearance?.glowStrength ?? 0.5;
    final reduce = appearance?.reduceEffects ?? false;
    final base = appearance?.backgroundTone == 'graphite'
        ? AppColors.cardHi
        : const Color(0xFF0E1015);
    return Container(
      width: 96,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(base, accent, 0.10 * glow)!,
            base,
          ],
        ),
        border: Border(
          right: BorderSide(
            color: accent.withValues(alpha: 0.2 + glow * 0.35),
          ),
        ),
        boxShadow: glow > 0 && !reduce
            ? [
                BoxShadow(
                  color: accent.withValues(alpha: glow * 0.16),
                  blurRadius: 18,
                  offset: const Offset(4, 0),
                ),
              ]
            : null,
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
    final accent = appearanceAccent(
      TwindAppearance.maybeOf(context)?.glowColor ?? 'orange',
    );
    final tint = active || isRide ? accent : AppColors.textDim;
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
              ? accent.withValues(alpha: 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(active ? tab.activeIcon : tab.icon, size: 20, color: tint),
            const SizedBox(height: 2),
            Text(
              tr(tab.label),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.body(
                9.5,
                weight: active ? FontWeight.w800 : FontWeight.w600,
                color: active ? accent : AppColors.textDim,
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
