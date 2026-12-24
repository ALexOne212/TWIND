import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/geocoding_service.dart';
import '../../core/services/location_service.dart';
import '../../core/services/privacy.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/utils/geo.dart';
import '../../data/models.dart';
import '../../state/app_controller.dart';
import '../../state/places_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/icons.dart';
import '../../widgets/ride_map.dart';
import '../../widgets/kit.dart';

import '../../core/l10n/l10n.dart';
class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  bool _showMeets = true;
  bool _showRiders = true;
  bool _showPlaces = true;
  bool _showRoutes = false;
  int _mapEpoch = 0;
  GeoPoint? _focusPos;
  GeoSearchResult? _searchPin;
  bool _locating = false;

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
    final placesState = ref.watch(placesProvider);
    final settings = state.settings;
    final visible = nearbyRiders(state);
    final hiddenByHome = state.riders
        .where((r) => !r.isMe && isHiddenByHome(settings, r.pos))
        .length;

    final markers = <RideMarker>[];
    final polylines = <RidePolyline>[];

    if (_searchPin != null) {
      markers.add(
        RideMarker(
          id: 'search_pin',
          position: _searchPin!.pos,
          child: MapPin(
            icon: Icons.search_rounded,
            color: AppColors.info,
            size: 42,
            selected: true,
          ),
        ),
      );
    }
    if (_showPlaces) {
      for (final p in state.places) {
        markers.add(
          RideMarker(
            id: 'place_${p.id}',
            position: p.pos,
            child: MapPin(
              icon: placeCategoryIcon(p.category),
              color: placeCategoryColor(p.category),
              size: 34,
            ),
            onTap: () => context.push('/place/${p.id}'),
          ),
        );
      }
    }
    if (_showMeets) {
      for (final m in state.meets) {
        markers.add(
          RideMarker(
            id: 'meet_${m.id}',
            position: m.pos,
            child: MapPin(
              icon: Icons.flag_rounded,
              color: AppColors.orange,
              size: 36,
              selected: m.joinedIds.contains(state.me.id),
            ),
            onTap: () => context.go('/who-rides'),
          ),
        );
      }
    }
    if (_showRiders) {
      for (final r in visible) {
        markers.add(
          RideMarker(
            id: 'rider_${r.id}',
            position: r.pos,
            anchor: const Offset(-0.5, -0.5),
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: r.online ? AppColors.green : AppColors.card,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.5),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: RiderAvatar(rider: r, size: 30),
            ),
            onTap: () => context.push('/user/${r.id}'),
          ),
        );
      }
    }
    if (_showRoutes) {
      final active = state.routeById(state.activeRouteId);
      final list = active != null
          ? [active]
          : state.routes.where((r) => r.saved || r.isMine).take(3).toList();
      for (final r in list) {
        polylines.add(
          RidePolyline(
            points: r.points,
            color: r.id == state.activeRouteId
                ? AppColors.green
                : AppColors.orange,
            width: 7,
          ),
        );
      }
    }

    final focus = _focusPos ?? state.me.pos;
    final subtitle = placesState.loading
        ? tr('Загрузка мест OpenStreetMap…')
        : placesState.error != null
        ? tr('OpenStreetMap недоступен · карта работает')
        : tr('OpenStreetMap · онлайн · мест: {0}', [state.places.length]);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Stack(
        children: [
          Positioned.fill(
            child: RideMap(
              key: ValueKey('map-$_mapEpoch'),
              markers: markers,
              polylines: polylines,
              userPos: state.me.pos,
              focus: focus,
              minZoom: 0.9,
            ),
          ),
          // Soft top gradient to keep controls readable over the map.
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 170,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      AppColors.bg.withValues(alpha: 0.92),
                      AppColors.bg.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 16, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'TWIND MAPS',
                              style: AppText.display(
                                20,
                                weight: FontWeight.w800,
                                letterSpacing: 0.2,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.body(
                                12,
                                color: placesState.error != null
                                    ? AppColors.warning
                                    : AppColors.textDim,
                                weight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      RoundIconButton(
                        icon: Icons.search_rounded,
                        onTap: _openSearch,
                      ),
                      const SizedBox(width: 8),
                      RoundIconButton(
                        icon: Icons.my_location_rounded,
                        onTap: _locating ? null : _locate,
                      ),
                      const SizedBox(width: 8),
                      RoundIconButton(
                        icon: Icons.shield_outlined,
                        color: AppColors.green,
                        onTap: _openPrivacySheet,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 34,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      _LayerChip(
                        label: tr('Сборы'),
                        icon: Icons.flag_rounded,
                        color: AppColors.orange,
                        selected: _showMeets,
                        onTap: () => setState(() => _showMeets = !_showMeets),
                      ),
                      _LayerChip(
                        label: tr('Места'),
                        icon: Icons.place_rounded,
                        color: AppColors.green,
                        selected: _showPlaces,
                        onTap: () => setState(() => _showPlaces = !_showPlaces),
                      ),
                      _LayerChip(
                        label: tr('Райдеры'),
                        icon: Icons.people_alt_rounded,
                        color: AppColors.info,
                        selected: _showRiders,
                        onTap: () => setState(() => _showRiders = !_showRiders),
                      ),
                      _LayerChip(
                        label: tr('Маршруты'),
                        icon: Icons.route_rounded,
                        color: AppColors.purple,
                        selected: _showRoutes,
                        onTap: () => setState(() => _showRoutes = !_showRoutes),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                // ------------------------------------------- bottom overlay
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => context.go('/who-rides'),
                          behavior: HitTestBehavior.opaque,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 11,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.card.withValues(alpha: 0.92),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: AppColors.stroke),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.bolt_rounded,
                                  color: AppColors.orange,
                                  size: 18,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'TWIND CREW · ${state.meets.length}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppText.body(
                                      13,
                                      weight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  size: 18,
                                  color: AppColors.textDim,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: _openPrivacySheet,
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 11,
                          ),
                          decoration: BoxDecoration(
                            color: settings.showOnMap
                                ? AppColors.green.withValues(alpha: 0.2)
                                : AppColors.card.withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: settings.showOnMap
                                  ? AppColors.green.withValues(alpha: 0.6)
                                  : AppColors.stroke,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                settings.showOnMap
                                    ? Icons.location_on_rounded
                                    : Icons.location_off_rounded,
                                size: 18,
                                color: settings.showOnMap
                                    ? AppColors.green
                                    : AppColors.textDim,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                settings.showOnMap ? tr('Я на карте') : tr('Я скрыт'),
                                style: AppText.body(
                                  13,
                                  weight: FontWeight.w800,
                                  color: settings.showOnMap
                                      ? AppColors.green
                                      : AppColors.text,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: 112,
                  child: _NearbyStrip(
                    riders: visible,
                    hiddenByHome: hiddenByHome,
                  ),
                ),
                const SizedBox(height: 6),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _locate() async {
    if (_locating) return;
    setState(() => _locating = true);
    final pos = await const LocationService().currentPosition();
    if (!mounted) return;
    setState(() => _locating = false);
    if (pos == null) {
      showSnack(
        context,
        tr('GPS недоступен: нет разрешения или сигнала. Показана сохранённая точка.'),
      );
      return;
    }
    ref.read(appControllerProvider.notifier).setMyPosition(pos);
    setState(() {
      _focusPos = pos;
      _searchPin = null;
      _mapEpoch++;
    });
    await ref.read(placesProvider.notifier).load(pos, force: true);
    if (!mounted) return;
    final ps = ref.read(placesProvider);
    if (ps.error != null) {
      showSnack(context, ps.error!);
    } else {
      showSnack(
        context,
        tr('Позиция обновлена · мест OpenStreetMap рядом: {0}', [ps.places.length]),
      );
    }
  }

  void _openSearch() {
    final near = _focusPos ?? ref.read(appControllerProvider).me.pos;
    showAppSheet<void>(
      context,
      title: tr('Поиск на карте'),
      subtitle: tr('Адреса и места из OpenStreetMap · Nominatim'),
      builder: (sheetCtx) => _MapSearchSheet(
        near: near,
        onPick: (r) {
          Navigator.of(sheetCtx).pop();
          setState(() {
            _searchPin = r;
            _focusPos = r.pos;
            _mapEpoch++;
          });
        },
      ),
    );
  }

  void _openPrivacySheet() {
    showAppSheet<void>(
      context,
      title: tr('Геолокация'),
      subtitle: tr('Согласие и видимость'),
      builder: (sheetCtx) => Consumer(
        builder: (context, ref, _) {
          final state = ref.watch(appControllerProvider);
          final ctrl = ref.read(appControllerProvider.notifier);
          final s = state.settings;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
               InfoBanner(
                icon: Icons.cloud_off_rounded,
                color: AppColors.purple,
                title: tr('Сервер не подключён — данные не передаются'),
                text: tr('Геолокация не отправляется на сервер. Координаты нужны только для карты и поиска мест рядом с вами; переключатели ниже управляют отображением на этом устройстве.'),
              ),
              const SizedBox(height: 12),
              SwitchTile(
                icon: Icons.location_on_rounded,
                color: AppColors.green,
                title: tr('Показывать меня на карте'),
                subtitle: tr('По умолчанию выключено. Ваша точка видна только вам на этом экране.'),
                value: s.showOnMap,
                onChanged: (v) {
                  ctrl.setShowOnMap(v);
                  showSnack(
                    context,
                    v
                        ? tr('Точка показывается только на этом устройстве')
                        : tr('Вы скрыты с карты'),
                  );
                },
              ),
              const SizedBox(height: 8),
              SwitchTile(
                icon: Icons.people_alt_rounded,
                color: AppColors.info,
                title: tr('Делиться с друзьями'),
                subtitle: tr('Согласие на обмен позицией с подписанными райдерами. Отправка включится после подключения сервера.'),
                value: s.shareWithFriends,
                onChanged: ctrl.setShareWithFriends,
              ),
              const SizedBox(height: 8),
              SwitchTile(
                icon: Icons.near_me_rounded,
                color: AppColors.orange,
                title: tr('Участвовать в поиске «Рядом»'),
                subtitle:
                    tr('Показывать райдеров поблизости и находить вас в ответ.'),
                value: s.nearbyEnabled,
                onChanged: ctrl.setNearbyEnabled,
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.cardHi,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.stroke),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.home_outlined,
                      color: AppColors.green,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tr('Домашняя точка'),
                            style: AppText.body(13, weight: FontWeight.w700),
                          ),
                          Text(
                            state.settings.hasHome
                                ? tr('Скрыта настройками · радиус {0} км', [(s.hideHomeRadiusM / 1000).toStringAsFixed(1)])
                                : tr('Не задана. Добавьте её в настройках приватности.'),
                            style: AppText.body(12, color: AppColors.textDim),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              GhostButton(
                label: tr('Все настройки приватности'),
                icon: Icons.shield_outlined,
                onPressed: () {
                  Navigator.of(sheetCtx).pop();
                  context.push('/settings/privacy');
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Bottom-sheet address search backed by the public Nominatim API.
class _MapSearchSheet extends StatefulWidget {
  const _MapSearchSheet({required this.near, required this.onPick});

  final GeoPoint near;
  final ValueChanged<GeoSearchResult> onPick;

  @override
  State<_MapSearchSheet> createState() => _MapSearchSheetState();
}

class _MapSearchSheetState extends State<_MapSearchSheet> {
  final _query = TextEditingController();
  final _geocoder = const GeocodingService();
  Timer? _debounce;
  List<GeoSearchResult> _results = const [];
  bool _loading = false;
  bool _searched = false;
  int _requestId = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    if (value.trim().length < 2) {
      setState(() {
        _results = const [];
        _searched = false;
        _loading = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 450), _run);
  }

  Future<void> _run() async {
    _debounce?.cancel();
    final q = _query.text.trim();
    if (q.length < 2) return;
    final id = ++_requestId;
    setState(() {
      _loading = true;
      _searched = false;
    });
    final res = await _geocoder.search(q, near: widget.near, limit: 8);
    if (!mounted || id != _requestId) return;
    setState(() {
      _results = res;
      _loading = false;
      _searched = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _query,
          autofocus: true,
          textInputAction: TextInputAction.search,
          onChanged: _onChanged,
          onSubmitted: (_) => _run(),
          decoration: InputDecoration(
            hintText: tr('Город, улица или место'),
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: IconButton(
              icon: const Icon(Icons.arrow_forward_rounded),
              onPressed: _run,
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (_loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_searched && _results.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              tr('Ничего не найдено. Проверьте запрос или подключение к сети.'),
              style: AppText.body(13, color: AppColors.textDim),
            ),
          )
        else
          for (final r in _results)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(
                Icons.location_on_outlined,
                color: AppColors.orange,
              ),
              title: Text(
                r.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.body(14, weight: FontWeight.w700),
              ),
              subtitle: r.subtitle.isEmpty
                  ? null
                  : Text(
                      r.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(12, color: AppColors.textDim),
                    ),
              onTap: () => widget.onPick(r),
            ),
        Text(
          tr('Поиск работает через открытый сервис Nominatim (OpenStreetMap).'),
          style: AppText.body(11, color: AppColors.textFaint, height: 1.4),
        ),
      ],
    );
  }
}

class _LayerChip extends StatelessWidget {
  const _LayerChip({
    required this.label,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: selected
                ? color.withValues(alpha: 0.2)
                : AppColors.card.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected
                  ? color.withValues(alpha: 0.65)
                  : AppColors.stroke,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: selected ? color : AppColors.textDim),
              const SizedBox(width: 5),
              Text(
                label,
                style: AppText.body(
                  12.5,
                  weight: FontWeight.w700,
                  color: selected ? color : AppColors.textDim,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NearbyStrip extends ConsumerWidget {
  const _NearbyStrip({required this.riders, required this.hiddenByHome});
  final List<Rider> riders;
  final int hiddenByHome;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appControllerProvider);
    final ctrl = ref.read(appControllerProvider.notifier);
    final settings = state.settings;

    if (!settings.nearbyEnabled) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.card.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.stroke),
          ),
          child: Row(
            children: [
              const IconOrb(
                icon: Icons.location_off_rounded,
                color: AppColors.textDim,
                size: 38,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('Поиск «Рядом» выключен'),
                      style: AppText.body(13.5, weight: FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tr('Включите, чтобы видеть райдеров поблизости.'),
                      style: AppText.body(12, color: AppColors.textDim),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () {
                  ctrl.setNearbyEnabled(true);
                  showSnack(
                    context,
                    tr('Поиск «Рядом» включён (только на этом устройстве)'),
                  );
                },
                child:  Text(tr('Включить')),
              ),
            ],
          ),
        ),
      );
    }

    if (riders.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Container(
          padding: const EdgeInsets.all(14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.card.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.stroke),
          ),
          child: Text(
            hiddenByHome > 0
                ? tr('Райдеры поблизости скрыты правилом домашней зоны ({0}).', [hiddenByHome])
                : tr('Рядом пока никого. Загляните в «Кто катает?»'),
            textAlign: TextAlign.center,
            style: AppText.body(
              13,
              color: AppColors.textDim,
              weight: FontWeight.w600,
            ),
          ),
        ),
      );
    }

    final me = state.me;
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: riders.length,
      separatorBuilder: (_, _) => const SizedBox(width: 10),
      itemBuilder: (context, i) {
        final r = riders[i];
        final km = haversineKm(me.pos, r.pos);
        return GestureDetector(
          onTap: () => context.push('/user/${r.id}'),
          child: Container(
            width: 236,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.card.withValues(alpha: 0.95),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: r.isFollowing
                    ? AppColors.green.withValues(alpha: 0.45)
                    : AppColors.stroke,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    RiderAvatar(rider: r, size: 38, showOnline: true),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            r.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.body(13.5, weight: FontWeight.w800),
                          ),
                          const SizedBox(height: 1),
                          Row(
                            children: [
                              Text(
                                formatKm(km),
                                style: AppText.body(
                                  12,
                                  color: AppColors.orange,
                                  weight: FontWeight.w700,
                                ),
                              ),
                              if (r.isFollowing) ...[
                                const SizedBox(width: 6),
                                Text(
                                  tr('· вы подписаны'),
                                  style: AppText.body(
                                    11,
                                    color: AppColors.green,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        r.bike.isEmpty ? tr('на двух колёсах') : r.bike,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body(
                          11.5,
                          color: AppColors.textDim,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        final chat = ctrl.startDirectChat(r.id);
                        context.push('/chat/${chat.id}');
                      },
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.orange.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: AppColors.orange.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.chat_bubble_outline_rounded,
                              size: 13,
                              color: AppColors.orange,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              tr('Чат'),
                              style: AppText.body(
                                11.5,
                                weight: FontWeight.w800,
                                color: AppColors.orange,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
