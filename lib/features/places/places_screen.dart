import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/utils/geo.dart';
import '../../data/models.dart';
import '../../state/app_controller.dart';
import '../../state/places_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/icons.dart';

import '../../core/l10n/l10n.dart';
const _categories = <String>[
  'all',
  'cafe',
  'view',
  'photo',
  'nature',
  'road',
  'fuel',
  'wash',
  'service',
];

class PlacesScreen extends ConsumerStatefulWidget {
  const PlacesScreen({super.key});

  @override
  ConsumerState<PlacesScreen> createState() => _PlacesScreenState();
}

class _PlacesScreenState extends ConsumerState<PlacesScreen> {
  String _category = 'all';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final pos = ref.read(appControllerProvider).me.pos;
      ref.read(placesProvider.notifier).load(pos);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    final ps = ref.watch(placesProvider);
    final places =
        state.places
            .where((p) => _category == 'all' || p.category == _category)
            .toList()
          ..sort(
            (a, b) => haversineKm(
              state.me.pos,
              a.pos,
            ).compareTo(haversineKm(state.me.pos, b.pos)),
          );

    return AppPage(
      title: tr('Места'),
      subtitle: tr('Точки OpenStreetMap для остановок и встреч'),
      actions: [
        RoundIconButton(
          icon: Icons.refresh_rounded,
          onTap: ps.loading
              ? null
              : () => ref
                    .read(placesProvider.notifier)
                    .load(state.me.pos, force: true),
        ),
      ],
      child: ListView(
        padding: const EdgeInsets.fromLTRB(0, 4, 0, 28),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: InfoBanner(
              icon: Icons.public_rounded,
              color: ps.error != null ? AppColors.warning : AppColors.info,
              title: ps.loading
                  ? tr('Загружаем места OpenStreetMap…')
                  : ps.error != null
                  ? tr('OpenStreetMap недоступен')
                  : tr('Реальные места из OpenStreetMap'),
              text: ps.loading
                  ? tr('Запрос к Overpass API идёт с устройства без ключей и аккаунтов.')
                  : ps.error != null
                  ? ps.error!
                  : tr('Точки, адреса и часы работы приходят из OpenStreetMap. Рейтинги не выдумываются.'),
            ),
          ),
          if (ps.error != null && !ps.loading)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: GhostButton(
                label: tr('Повторить запрос'),
                icon: Icons.refresh_rounded,
                onPressed: () => ref
                    .read(placesProvider.notifier)
                    .load(state.me.pos, force: true),
              ),
            ),
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final c = _categories[i];
                final active = c == _category;
                return TagPill(
                  c == 'all' ? tr('Все') : categoryLabel(c),
                  icon: c == 'all' ? Icons.apps_rounded : placeCategoryIcon(c),
                  color: c == 'all' ? AppColors.orange : placeCategoryColor(c),
                  filled: active,
                  onTap: () => setState(() => _category = c),
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          if (ps.loading && places.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (places.isEmpty)
            AppEmpty(
              icon: Icons.place_outlined,
              title: ps.error != null
                  ? tr('Места не загрузились')
                  : tr('В этой категории пока пусто'),
              text: ps.error != null
                  ? tr('Проверьте подключение к сети и повторите запрос.')
                  : tr('Выберите другой фильтр или обновите список — точки придут из OpenStreetMap.'),
            )
          else
            for (final p in places)
              _PlaceCard(place: p, km: haversineKm(state.me.pos, p.pos)),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 10, 24, 0),
            child: Text(
              tr('Данные © OpenStreetMap contributors · Overpass API'),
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

class _PlaceCard extends StatelessWidget {
  const _PlaceCard({required this.place, required this.km});
  final Place place;
  final double km;

  @override
  Widget build(BuildContext context) {
    final color = placeCategoryColor(place.category);
    return GestureDetector(
      onTap: () => context.push('/place/${place.id}'),
      behavior: HitTestBehavior.opaque,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.stroke),
        ),
        clipBehavior: Clip.antiAlias,
        child: Row(
          children: [
            SizedBox(
              width: 108,
              height: 116,
              child: CoverImage(asset: place.photoAsset),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          placeCategoryIcon(place.category),
                          size: 15,
                          color: color,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          categoryLabel(place.category),
                          style: AppText.body(
                            11.5,
                            weight: FontWeight.w700,
                            color: color,
                          ),
                        ),
                        const Spacer(),
                        const Icon(
                          Icons.near_me_rounded,
                          size: 14,
                          color: AppColors.orange,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          formatKm(km),
                          style: AppText.body(
                            12,
                            weight: FontWeight.w800,
                            color: AppColors.orange,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      place.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.display(14.5, weight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      place.address.isEmpty
                          ? tr('Адрес не указан в OpenStreetMap')
                          : place.address,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(
                        12,
                        color: AppColors.textDim,
                        weight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.schedule_rounded,
                          size: 13,
                          color: AppColors.textFaint,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            place.openingHours.isNotEmpty
                                ? place.openingHours
                                : (place.cuisine.isNotEmpty
                                      ? place.cuisine
                                      : tr('OpenStreetMap')),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.body(
                              11.5,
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
            ),
          ],
        ),
      ),
    );
  }
}
