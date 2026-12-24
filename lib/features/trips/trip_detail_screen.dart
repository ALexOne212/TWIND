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

import '../../core/l10n/l10n.dart';
class TripDetailScreen extends ConsumerWidget {
  const TripDetailScreen({super.key, required this.tripId});
  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appControllerProvider);
    final ctrl = ref.read(appControllerProvider.notifier);
    final trip = state.trips.where((t) => t.id == tripId).firstOrNull;
    if (trip == null) {
      return  AppPage(
        title: tr('Поездка'),
        child: AppEmpty(
          icon: Icons.route_rounded,
          title: tr('Поездка не найдена'),
          text: tr('Возможно, запись была удалена.'),
        ),
      );
    }
    final points = trip.points;
    final hasTrack = points.length >= 2;
    return AppPage(
      title: tr('Поездка'),
      subtitle:
          '${formatDateFull(trip.startedAt)} · ${formatTime(trip.startedAt)}',
      actions: [
        RoundIconButton(
          icon: Icons.ios_share_rounded,
          onTap: () {
            final text =
                '${trip.title} · ${formatKm(trip.distanceKm)} · ${formatDuration(trip.durationSec)} · TWIND';
            Clipboard.setData(ClipboardData(text: text));
            showSnack(context, tr('Описание поездки скопировано'));
          },
        ),
      ],
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: Container(
              height: 250,
              decoration: BoxDecoration(
                color: AppColors.card,
                border: Border.all(color: AppColors.stroke),
                borderRadius: BorderRadius.circular(26),
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: RideMap(
                      bounds: hasTrack
                          ? GeoBounds.fromPoints(points, pad: 0.14)
                          : null,
                      fitAll: true,
                      interactive: false,
                      userPos: points.isNotEmpty ? points.first : null,
                      polylines: [
                        if (hasTrack)
                          RidePolyline(
                            points: points,
                            color: AppColors.orange,
                            width: 7,
                          ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 12,
                    top: 12,
                    child: StatusPill(
                      trip.xpEarned > 0 ? '+${trip.xpEarned} XP' : tr('GPS-запись'),
                      color: AppColors.green,
                      icon: Icons.gps_fixed_rounded,
                    ),
                  ),
                  if (!hasTrack)
                     Positioned(
                      left: 16,
                      right: 16,
                      bottom: 14,
                      child: Text(
                        tr('Трек недоступен: поездка была записана без координат.'),
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontSize: 12,
                          color: AppColors.textDim,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            trip.title,
            style: AppText.display(
              22,
              weight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            tr('{0}, старт в {1}', [formatDateFull(trip.startedAt), formatTime(trip.startedAt)]),
            style: AppText.body(
              13,
              color: AppColors.textDim,
              weight: FontWeight.w600,
            ),
          ),
          if (trip.note.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.stroke),
              ),
              child: Text(
                trip.note,
                style: AppText.body(
                  13.5,
                  color: AppColors.text.withValues(alpha: 0.88),
                  height: 1.45,
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.9,
            children: [
              StatTile(
                value: formatKm(trip.distanceKm),
                label: tr('Дистанция'),
                icon: Icons.route_rounded,
                accent: AppColors.orange,
              ),
              StatTile(
                value: formatDuration(trip.durationSec),
                label: tr('Время в седле'),
                icon: Icons.timer_outlined,
                accent: AppColors.info,
              ),
              StatTile(
                value: formatKmh(trip.avgSpeedKmh),
                label: tr('Средняя скорость'),
                icon: Icons.speed_rounded,
                accent: AppColors.green,
              ),
              StatTile(
                value: formatKmh(trip.maxSpeedKmh),
                label: tr('Максимум (для информации)'),
                icon: Icons.show_chart_rounded,
                accent: AppColors.purple,
              ),
            ],
          ),
          const SizedBox(height: 16),
           InfoBanner(
            icon: Icons.safety_check_rounded,
            color: AppColors.green,
            title: tr('Безопасность'),
            text: tr('Максимальная скорость показывается только для личной статистики. TWIND не даёт наград и не строит рейтинги по скорости.'),
          ),
          const SizedBox(height: 16),
          GhostButton(
              label: tr('Удалить запись'),
              icon: Icons.delete_outline_rounded,
              color: AppColors.danger,
              borderColor: AppColors.danger.withValues(alpha: 0.35),
              onPressed: () async {
                final ok = await showConfirm(
                  context,
                  title: tr('Удалить поездку?'),
                  message:
                      tr('Запись «{0}» будет удалена с устройства. Начисленный XP останется в профиле.', [trip.title]),
                  confirmLabel: tr('Удалить'),
                  destructive: true,
                );
                if (ok) {
                  ctrl.deleteTrip(trip.id);
                  if (context.mounted) context.pop();
                }
              },
            ),
          const SizedBox(height: 10),
          GhostButton(
            label: tr('Вся статистика поездок'),
            icon: Icons.bar_chart_rounded,
            onPressed: () => context.push('/stats'),
          ),
        ],
      ),
    );
  }
}
