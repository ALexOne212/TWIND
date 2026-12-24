import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../state/app_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/kit.dart';
import '../../widgets/ride_map.dart';
import '../moderation/report_sheet.dart';

import '../../core/l10n/l10n.dart';
class RouteDetailScreen extends ConsumerWidget {
  const RouteDetailScreen({super.key, required this.routeId});
  final String routeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appControllerProvider);
    final ctrl = ref.read(appControllerProvider.notifier);
    final route = state.routes.where((r) => r.id == routeId).firstOrNull;
    if (route == null) {
      return  AppPage(
        title: tr('Маршрут'),
        child: AppEmpty(
          icon: Icons.route_rounded,
          title: tr('Маршрут не найден'),
          text: tr('Возможно, он был удалён.'),
        ),
      );
    }
    final author = state.riderById(route.authorId);
    final isActive = state.activeRouteId == route.id;
    final points = route.points;

    return AppPage(
      title: tr('Маршрут'),
      subtitle: route.tags.isEmpty
          ? null
          : route.tags.map((t) => '#$t').join(' '),
      actions: [
        RoundIconButton(
          icon: route.saved
              ? Icons.bookmark_rounded
              : Icons.bookmark_border_rounded,
          color: route.saved ? AppColors.orange : AppColors.text,
          onTap: () {
            ctrl.toggleSavedRoute(route.id);
            showSnack(
              context,
              route.saved ? tr('Маршрут убран из сохранённых') : tr('Маршрут сохранён'),
            );
          },
        ),
        RoundIconButton(
          icon: Icons.ios_share_rounded,
          onTap: () {
            Clipboard.setData(
              ClipboardData(
                text:
                    '${route.title} · ${formatKm(route.distanceKm)} · ${formatMinutes(route.durationMin)} · TWIND',
              ),
            );
            showSnack(context, tr('Описание маршрута скопировано'));
          },
        ),
      ],
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: SizedBox(
              height: 190,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CoverImage(asset: route.coverAsset, scrim: true),
                  Positioned(
                    left: 14,
                    top: 14,
                    child: Row(
                      children: [
                        if (route.isMine)
                           StatusPill(
                            tr('Мой маршрут'),
                            color: AppColors.green,
                            icon: Icons.person_rounded,
                          ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 14,
                    child: Text(
                      route.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.display(
                        22,
                        weight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: StatTile(
                  value: formatKm(route.distanceKm),
                  label: tr('Дистанция'),
                  icon: Icons.route_rounded,
                  accent: AppColors.orange,
                  compact: true,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatTile(
                  value: formatMinutes(route.durationMin),
                  label: tr('Ориентир. время'),
                  icon: Icons.schedule_rounded,
                  accent: AppColors.info,
                  compact: true,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatTile(
                  value: difficultyLabel(route.difficulty),
                  label: tr('Сложность'),
                  icon: Icons.terrain_rounded,
                  accent: AppColors.green,
                  compact: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              RiderAvatar(
                rider: author,
                size: 40,
                onTap: author == null
                    ? null
                    : () => context.push('/user/${author.id}'),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            author?.name ?? tr('Райдер'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.body(14, weight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      tr('Автор маршрута · {0}', [formatDate(route.createdAt)]),
                      style: AppText.body(
                        12,
                        color: AppColors.textDim,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (!route.isMine)
                TextButton(
                  onPressed: () => showReportSheet(
                    context,
                    targetType: 'route',
                    targetId: route.id,
                    targetLabel: route.title,
                  ),
                  child:  Text(
                    tr('Жалоба'),
                    style: TextStyle(color: AppColors.textDim),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            route.description.isEmpty
                ? tr('Описание маршрута не заполнено.')
                : route.description,
            style: AppText.body(
              14,
              height: 1.5,
              color: AppColors.text.withValues(alpha: 0.9),
            ),
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: Container(
              height: 250,
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(26),
                border: Border.all(color: AppColors.stroke),
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: RideMap(
                      bounds: points.length >= 2
                          ? GeoBounds.fromPoints(points, pad: 0.16)
                          : null,
                      fitAll: true,
                      interactive: false,
                      polylines: [
                        if (points.length >= 2)
                          RidePolyline(
                            points: points,
                            color: AppColors.orange,
                            width: 8,
                          ),
                      ],
                      markers: [
                        if (points.isNotEmpty)
                          RideMarker(
                            id: 'start',
                            position: points.first,
                            child: const MapPin(
                              icon: Icons.flag_rounded,
                              color: AppColors.green,
                              size: 34,
                              selected: true,
                            ),
                          ),
                        if (points.length > 1)
                          RideMarker(
                            id: 'finish',
                            position: points.last,
                            child: const MapPin(
                              icon: Icons.sports_score_rounded,
                              color: AppColors.orange,
                              size: 32,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 12,
                    bottom: 12,
                    child: StatusPill(
                      tr('{0} точек трека', [points.length]),
                      color: AppColors.text,
                      icon: Icons.timeline_rounded,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (isActive) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.green.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppColors.green.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  const IconOrb(
                    icon: Icons.bolt_rounded,
                    color: AppColors.green,
                    size: 40,
                    filled: true,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr('Маршрут активен'),
                          style: AppText.body(
                            14,
                            weight: FontWeight.w800,
                            color: AppColors.green,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          tr('Он откроется в TWIND RIDE как подсказка на карте.'),
                          style: AppText.body(12, color: AppColors.textDim),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            PrimaryButton(
              label: tr('Открыть TWIND RIDE'),
              icon: Icons.bolt_rounded,
              gradient: AppColors.greenGradient,
              textColor: AppColors.bg,
              onPressed: () => context.go('/ride'),
            ),
          ] else
            PrimaryButton(
              label: tr('Выбрать для TWIND RIDE'),
              icon: Icons.bolt_rounded,
              onPressed: () {
                if (points.length < 2) {
                  showSnack(context, tr('В маршруте нет трека для отображения'));
                  return;
                }
                ctrl.setActiveRoute(route.id);
                showSnack(
                  context,
                  tr('Маршрут «{0}» выбран для поездки', [route.title]),
                );
              },
            ),
          const SizedBox(height: 10),
          GhostButton(
            label: route.saved ? tr('Убрать из сохранённых') : tr('Сохранить маршрут'),
            icon: route.saved
                ? Icons.bookmark_remove_outlined
                : Icons.bookmark_add_outlined,
            onPressed: () {
              ctrl.toggleSavedRoute(route.id);
              showSnack(
                context,
                route.saved
                    ? tr('Маршрут убран из сохранённых')
                    : tr('Маршрут сохранён'),
              );
            },
          ),
          if (route.isMine) ...[
            const SizedBox(height: 10),
            GhostButton(
              label: tr('Удалить маршрут'),
              icon: Icons.delete_outline_rounded,
              color: AppColors.danger,
              borderColor: AppColors.danger.withValues(alpha: 0.35),
              onPressed: () async {
                final ok = await showConfirm(
                  context,
                  title: tr('Удалить маршрут?'),
                  message:
                      tr('Маршрут «{0}» будет удалён с устройства.', [route.title]),
                  confirmLabel: tr('Удалить'),
                  destructive: true,
                );
                if (ok) {
                  ctrl.deleteRoute(route.id);
                  if (context.mounted) context.pop();
                }
              },
            ),
          ],
          const SizedBox(height: 14),
           InfoBanner(
            icon: Icons.safety_check_rounded,
            color: AppColors.green,
            title: tr('Перед выездом'),
            text: tr('Проверьте покрытие, погоду и свой уровень. Езжайте в комфортном темпе, соблюдайте ПДД и не пытайтесь «успеть» по расчётному времени.'),
          ),
        ],
      ),
    );
  }
}
