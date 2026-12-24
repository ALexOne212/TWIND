import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/places_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/utils/geo.dart';
import '../../state/app_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/icons.dart';
import '../../widgets/kit.dart';
import '../../widgets/ride_map.dart';

import '../../core/l10n/l10n.dart';
class PlaceDetailScreen extends ConsumerWidget {
  const PlaceDetailScreen({super.key, required this.placeId});
  final String placeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appControllerProvider);
    final place =
        state.placeById(placeId) ?? PlacesService.cached(placeId);
    if (place == null) {
      return AppPage(
        title: tr('Место'),
        child: AppEmpty(
          icon: Icons.place_outlined,
          title: tr('Место не найдено'),
          text: tr('Точка не загружена. Откройте карту — места придут из OpenStreetMap.'),
        ),
      );
    }
    final km = haversineKm(state.me.pos, place.pos);
    final color = placeCategoryColor(place.category);
    final questsHere = state.quests
        .where(
          (q) =>
              q.type == 'photo' &&
              q.pos != null &&
              haversineKm(q.pos!, place.pos) < 0.25,
        )
        .toList();

    return AppPage(
      title: tr('Место'),
      subtitle: null,
      actions: [
        RoundIconButton(
          icon: Icons.ios_share_rounded,
          onTap: () {
            Clipboard.setData(
              ClipboardData(text: '${place.name} · ${place.address} · TWIND'),
            );
            showSnack(context, tr('Название и адрес скопированы'));
          },
        ),
      ],
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: SizedBox(
              height: 210,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CoverImage(asset: place.photoAsset),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.1),
                          Colors.transparent,
                          AppColors.bg.withValues(alpha: 0.9),
                        ],
                        stops: const [0.0, 0.45, 1.0],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 14,
                    top: 14,
                    child: Row(
                      children: [
                        StatusPill(
                          categoryLabel(place.category),
                          color: color,
                          icon: placeCategoryIcon(place.category),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 14,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          place.name,
                          style: AppText.display(22, weight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          place.address.isEmpty
                              ? tr('Адрес не указан в OpenStreetMap')
                              : place.address,
                          style: AppText.body(
                            13,
                            color: AppColors.textDim,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ],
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
                  value: categoryLabel(place.category),
                  label: tr('Категория'),
                  icon: placeCategoryIcon(place.category),
                  accent: color,
                  compact: true,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatTile(
                  value: formatKm(km),
                  label: tr('От вас по прямой'),
                  icon: Icons.near_me_rounded,
                  accent: AppColors.orange,
                  compact: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(tr('О месте'), style: AppText.display(16, weight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(
            place.description.isNotEmpty
                ? place.description
                : (place.note.isNotEmpty
                      ? place.note
                      : tr('Описание не указано в OpenStreetMap.')),
            style: AppText.body(
              14,
              height: 1.5,
              color: AppColors.text.withValues(alpha: 0.9),
            ),
          ),
          if (place.openingHours.isNotEmpty ||
              place.phone.isNotEmpty ||
              place.website.isNotEmpty ||
              place.cuisine.isNotEmpty) ...[
            const SizedBox(height: 12),
            if (place.openingHours.isNotEmpty)
              _PlaceInfoRow(
                icon: Icons.schedule_rounded,
                label: tr('Часы работы'),
                value: place.openingHours,
              ),
            if (place.cuisine.isNotEmpty)
              _PlaceInfoRow(
                icon: Icons.local_cafe_outlined,
                label: tr('Кухня'),
                value: place.cuisine,
              ),
            if (place.phone.isNotEmpty)
              _PlaceInfoRow(
                icon: Icons.phone_outlined,
                label: tr('Телефон'),
                value: place.phone,
              ),
            if (place.website.isNotEmpty)
              _PlaceInfoRow(
                icon: Icons.link_rounded,
                label: tr('Сайт'),
                value: place.website,
              ),
          ],
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: Container(
              height: 210,
              decoration: BoxDecoration(
                color: AppColors.card,
                border: Border.all(color: AppColors.stroke),
                borderRadius: BorderRadius.circular(26),
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: RideMap(
                      bounds: GeoBounds.fromPoints([
                        place.pos,
                        state.me.pos,
                      ], pad: 0.5),
                      fitAll: true,
                      interactive: false,
                      markers: [
                        RideMarker(
                          id: 'place',
                          position: place.pos,
                          child: MapPin(
                            icon: placeCategoryIcon(place.category),
                            color: color,
                            size: 44,
                            selected: true,
                          ),
                        ),
                        RideMarker(
                          id: 'me',
                          position: state.me.pos,
                          anchor: const Offset(-0.5, -0.5),
                          child: Container(
                            width: 18,
                            height: 18,
                            decoration: BoxDecoration(
                              color: AppColors.orange,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 12,
                    bottom: 12,
                    child: StatusPill(
                      tr('{0} км по прямой', [km.toStringAsFixed(1).replaceAll('.', ',')]),
                      color: AppColors.orange,
                      icon: Icons.timeline_rounded,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (questsHere.isNotEmpty) ...[
            const SizedBox(height: 16),
            for (final q in questsHere)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: TileCard(
                  leading: IconOrb(
                    icon: questIcon(q.iconKey),
                    color: AppColors.purple,
                  ),
                  title: tr('Фото-квест: {0}', [q.title]),
                  subtitle: q.isDone
                      ? tr('Выполнен')
                      : tr('Радиус {0} м · +{1} XP · только после остановки', [q.radiusM.round(), q.xp]),
                  highlight: !q.isDone,
                  trailing: Icon(
                    q.isDone
                        ? Icons.check_circle_rounded
                        : Icons.chevron_right_rounded,
                    color: q.isDone ? AppColors.green : AppColors.purple,
                  ),
                  onTap: () => context.push('/quests'),
                ),
              ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: PrimaryButton(
                  label: tr('Открыть на карте'),
                  icon: Icons.map_rounded,
                  height: 50,
                  onPressed: () => context.go('/map'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GhostButton(
                  label: tr('К маршрутам'),
                  icon: Icons.route_rounded,
                  height: 50,
                  onPressed: () => context.push('/routes'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            tr('Данные точки — OpenStreetMap. Уточняйте часы работы и режим перед выездом.'),
            textAlign: TextAlign.center,
            style: AppText.body(11.5, color: AppColors.textFaint, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _PlaceInfoRow extends StatelessWidget {
  const _PlaceInfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.textDim),
          const SizedBox(width: 8),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: AppText.body(13, color: AppColors.text),
                children: [
                  TextSpan(
                    text: '$label: ',
                    style: AppText.body(
                      13,
                      color: AppColors.textDim,
                      weight: FontWeight.w700,
                    ),
                  ),
                  TextSpan(text: value),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
