import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/trip_planner.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../data/models.dart';
import '../../state/app_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/kit.dart';

import '../../core/l10n/l10n.dart';
class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  static List<String> get _weekdays => <String>[tr('пн'), tr('вт'), tr('ср'), tr('чт'), tr('пт'), tr('сб'), tr('вс')];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appControllerProvider);
    final real = state.trips;
    final totalKm = real.fold<double>(0, (a, t) => a + t.distanceKm);
    final totalSec = real.fold<int>(0, (a, t) => a + t.durationSec);
    final week = weeklyKm(real);
    final weekMax = niceMax(week);
    final weekTotal = week.fold<double>(0, (a, b) => a + b);
    final now = DateTime.now();

    return AppPage(
      title: 'TWIND RECAP',
      subtitle: tr('Пробег и поездки · только реальные данные'),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
           InfoBanner(
            icon: Icons.insights_rounded,
            color: AppColors.orange,
            title: tr('Ваши поездки'),
            text: tr('В пробег, время в седле и график попадают поездки, записанные в TWIND RIDE по GPS.'),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: StatTile(
                  value: formatKm(totalKm),
                  label: tr('Пробег'),
                  icon: Icons.route_rounded,
                  accent: AppColors.orange,
                  compact: true,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatTile(
                  value: '${real.length}',
                  label: tr('Поездок'),
                  icon: Icons.two_wheeler_rounded,
                  accent: AppColors.green,
                  compact: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: StatTile(
                  value: formatDuration(totalSec),
                  label: tr('Время в седле'),
                  icon: Icons.schedule_rounded,
                  accent: AppColors.info,
                  compact: true,
                ),
              ),
            ],
          ),

          // ------------------------------------------------------- week chart
           SectionHeader(
            title: tr('Последние 7 дней'),
            icon: Icons.bar_chart_rounded,
            padding: EdgeInsets.fromLTRB(4, 22, 4, 10),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: AppColors.stroke),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tr('Пробег по дням'),
                            style: AppText.display(16, weight: FontWeight.w700),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            tr('{0} за неделю · шкала до {1} км', [formatKm(weekTotal), weekMax.round()]),
                            style: AppText.body(
                              12,
                              color: AppColors.textDim,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    StatusPill(
                      tr('км'),
                      color: AppColors.orange,
                      icon: Icons.straighten_rounded,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                SizedBox(
                  height: 150,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var i = 0; i < week.length; i++)
                        Expanded(
                          child: _DayBar(
                            value: week[i],
                            maxValue: weekMax,
                            dayLabel:
                                _weekdays[now
                                        .subtract(Duration(days: 6 - i))
                                        .weekday -
                                    1],
                            isToday: i == week.length - 1,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            tr('Если за день не было реальных поездок, столбик остаётся пустым. Дистанция берётся из GPS-трека TWIND RIDE.'),
            style: AppText.body(12, color: AppColors.textFaint, height: 1.4),
          ),

          // ------------------------------------------------------ trip history
          SectionHeader(
            title: tr('История поездок'),
            icon: Icons.history_rounded,
            actionLabel: 'TWIND RIDE',
            onAction: () => context.go('/ride'),
            padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
          ),
          if (state.trips.isEmpty)
            AppEmpty(
              icon: Icons.route_outlined,
              title: tr('Поездок пока нет'),
              text: tr('Запишите первую поездку в TWIND RIDE: приложение сохранит трек, дистанцию и время в седле. За реальную поездку +20 XP.'),
              action: PrimaryButton(
                label: tr('Открыть TWIND RIDE'),
                icon: Icons.navigation_rounded,
                expand: false,
                onPressed: () => context.go('/ride'),
              ),
            )
          else
            for (final trip in state.trips) _TripHistoryTile(trip: trip),
          const SizedBox(height: 12),
           InfoBanner(
            icon: Icons.safety_check_rounded,
            color: AppColors.green,
            title: tr('Без гонки за скоростью'),
            text: tr('TWIND считает дистанцию, время и число поездок, но не награждает за скорость и не сравнивает райдеров по максимальной скорости. Ваша статистика — только для вас.'),
          ),
        ],
      ),
    );
  }
}

class _DayBar extends StatelessWidget {
  const _DayBar({
    required this.value,
    required this.maxValue,
    required this.dayLabel,
    required this.isToday,
  });
  final double value;
  final double maxValue;
  final String dayLabel;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final ratio = maxValue <= 0 ? 0.0 : (value / maxValue).clamp(0.0, 1.0);
    final barHeight = value <= 0 ? 3.0 : math.max(7.0, ratio * 96);
    final kmLabel = value <= 0
        ? ''
        : (value >= 100
              ? value.round().toString()
              : (value == value.roundToDouble()
                    ? value.round().toString()
                    : value.toStringAsFixed(1).replaceAll('.', ',')));

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        SizedBox(
          height: 16,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              kmLabel,
              style: AppText.mono(
                10,
                weight: FontWeight.w700,
                color: value > 0 ? AppColors.text : AppColors.textFaint,
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Container(
          height: barHeight,
          margin: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(8),
              bottom: Radius.circular(3),
            ),
            gradient: value <= 0
                ? null
                : (isToday
                      ? AppColors.orangeGradient
                      : const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFFB398FF), Color(0xFF7A5BD6)],
                        )),
            color: value <= 0 ? AppColors.cardHi2 : null,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          dayLabel,
          style: AppText.body(
            11.5,
            weight: isToday ? FontWeight.w800 : FontWeight.w600,
            color: isToday ? AppColors.orange : AppColors.textDim,
          ),
        ),
      ],
    );
  }
}

class _TripHistoryTile extends StatelessWidget {
  const _TripHistoryTile({required this.trip});
  final Trip trip;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/trip/${trip.id}'),
      behavior: HitTestBehavior.opaque,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.stroke),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                width: 64,
                height: 64,
                child: CoverImage(asset: trip.coverAsset),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          trip.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body(14, weight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${formatDateFull(trip.startedAt)} · ${formatTime(trip.startedAt)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(
                      12,
                      color: AppColors.textDim,
                      weight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      const Icon(
                        Icons.schedule_rounded,
                        size: 13,
                        color: AppColors.textFaint,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        formatDuration(trip.durationSec),
                        style: AppText.body(
                          11.5,
                          color: AppColors.textDim,
                          weight: FontWeight.w600,
                        ),
                      ),
                      if (trip.xpEarned > 0) ...[
                        const SizedBox(width: 8),
                        Text(
                          '+${trip.xpEarned} XP',
                          style: AppText.body(
                            11.5,
                            color: AppColors.green,
                            weight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  formatKm(trip.distanceKm),
                  style: AppText.mono(
                    13,
                    weight: FontWeight.w700,
                    color: AppColors.green,
                  ),
                ),
                const SizedBox(height: 4),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: AppColors.textFaint,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
