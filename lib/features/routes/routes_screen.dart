import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../data/models.dart';
import '../../state/app_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/kit.dart';

import '../../core/l10n/l10n.dart';
class RoutesScreen extends ConsumerStatefulWidget {
  const RoutesScreen({super.key});

  @override
  ConsumerState<RoutesScreen> createState() => _RoutesScreenState();
}

class _RoutesScreenState extends ConsumerState<RoutesScreen> {
  int _filter = 0;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    final ctrl = ref.read(appControllerProvider.notifier);
    final routes = state.routes.where((r) {
      if (_filter == 1) return r.saved;
      if (_filter == 2) return r.isMine;
      return true;
    }).toList();

    return AppPage(
      title: tr('Маршруты'),
      subtitle: tr('Идеи для поездок и свои треки'),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(0, 4, 0, 28),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: PrimaryButton(
                    label: tr('Удиви меня'),
                    icon: Icons.auto_awesome_rounded,
                    height: 50,
                    gradient: AppColors.purpleGradient,
                    onPressed: () => context.push('/surprise'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GhostButton(
                    label: tr('Свой маршрут'),
                    icon: Icons.edit_location_alt_outlined,
                    height: 50,
                    onPressed: () => context.push('/routes/create'),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: SegmentedTabs(
              labels: [tr('Все'), tr('Сохранённые'), tr('Мои')],
              index: _filter,
              onChanged: (i) => setState(() => _filter = i),
            ),
          ),
          if (routes.isEmpty)
            AppEmpty(
              icon: Icons.route_rounded,
              title: _filter == 2
                  ? tr('Своих маршрутов пока нет')
                  : tr('Здесь пока пусто'),
              text: _filter == 2
                  ? tr('Постройте маршрут по точкам на карте или доверьтесь кнопке «Удиви меня». За создание маршрута — +20 XP.')
                  : tr('Сохраняйте понравившиеся маршруты, чтобы быстро найти их перед выездом.'),
              action: PrimaryButton(
                label: tr('Создать маршрут'),
                icon: Icons.add_rounded,
                expand: false,
                onPressed: () => context.push('/routes/create'),
              ),
            )
          else
            for (final r in routes)
              _RouteCard(
                route: r,
                onTap: () => context.push('/route/${r.id}'),
                onToggleSave: () {
                  ctrl.toggleSavedRoute(r.id);
                  showSnack(
                    context,
                    r.saved
                        ? tr('Маршрут убран из сохранённых')
                        : tr('Маршрут сохранён'),
                  );
                },
              ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
            child: Text(
              tr('Свои маршруты строятся по точкам на карте и сохраняются в локальной базе устройства.'),
              textAlign: TextAlign.center,
              style: AppText.body(
                11.5,
                color: AppColors.textFaint,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RouteCard extends StatelessWidget {
  const _RouteCard({
    required this.route,
    required this.onTap,
    required this.onToggleSave,
  });
  final RoutePlan route;
  final VoidCallback onTap;
  final VoidCallback onToggleSave;

  @override
  Widget build(BuildContext context) {
    final author = ProviderScope.containerOf(context)
        .read(appControllerProvider)
        .riderById(route.authorId);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(
            color: route.saved
                ? AppColors.orange.withValues(alpha: 0.4)
                : AppColors.stroke,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 136,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CoverImage(asset: route.coverAsset),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.1),
                          AppColors.card.withValues(alpha: 0.2),
                          AppColors.card.withValues(alpha: 0.96),
                        ],
                        stops: const [0.0, 0.5, 1.0],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 12,
                    top: 12,
                    child: Row(
                      children: [
                        if (route.isMine)
                           StatusPill(
                            tr('Мой маршрут'),
                            color: AppColors.green,
                            icon: Icons.person_rounded,
                          ),
                        if (route.isMine &&
                            route.id ==
                                ProviderScope.containerOf(context)
                                    .read(appControllerProvider)
                                    .activeRouteId) ...[
                          const SizedBox(width: 6),
                           StatusPill(
                            tr('Активен'),
                            color: AppColors.orange,
                            icon: Icons.bolt_rounded,
                          ),
                        ],
                      ],
                    ),
                  ),
                  Positioned(
                    right: 8,
                    bottom: 6,
                    child: GestureDetector(
                      onTap: onToggleSave,
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Icon(
                          route.saved
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_border_rounded,
                          color: route.saved ? AppColors.orange : Colors.white,
                          size: 26,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 16,
                    bottom: 12,
                    child: Row(
                      children: [
                        _StatChip(
                          icon: Icons.route_rounded,
                          text: formatKm(route.distanceKm),
                          color: AppColors.orange,
                        ),
                        const SizedBox(width: 6),
                        _StatChip(
                          icon: Icons.schedule_rounded,
                          text: formatMinutes(route.durationMin),
                          color: AppColors.info,
                        ),
                        const SizedBox(width: 6),
                        _StatChip(
                          icon: Icons.terrain_rounded,
                          text: difficultyLabel(route.difficulty),
                          color: AppColors.green,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    route.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.display(16, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    route.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(
                      13,
                      color: AppColors.textDim,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      RiderAvatar(rider: author, size: 22),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${author?.name ?? tr('Райдер')} · ${route.tags.map((t) => '#$t').join(' ')}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body(
                            12,
                            color: AppColors.textFaint,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.icon,
    required this.text,
    required this.color,
  });
  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            text,
            style: AppText.body(
              11.5,
              weight: FontWeight.w800,
              color: Colors.white,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}
