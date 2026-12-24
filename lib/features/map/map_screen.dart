import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/geocoding_service.dart';
import '../../core/services/location_service.dart';
import '../../core/services/privacy.dart';
import '../../core/services/routing_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/utils/geo.dart';
import '../../data/models.dart';
import '../../state/app_controller.dart';
import '../../state/places_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/icons.dart';
import '../../widgets/kit.dart';
import '../../widgets/ride_map.dart';

import '../../core/l10n/l10n.dart';

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen>
    with WidgetsBindingObserver {
  bool _showMeets = true;
  bool _showRiders = true;
  bool _showPlaces = true;
  bool _showRoutes = false;
  bool _lightMap = false;

  // Location state.
  bool _locating = false;
  bool _hasFix = false;
  LocationFailure? _locFailure;
  GeoPoint? _focusPos;
  int _focusNonce = 0;
  GeoSearchResult? _searchPin;
  StreamSubscription<GpsFix>? _gpsSub;
  Timer? _speedExpiry;
  double? _speedKmh;

  // Route planner on the main map.
  bool _routeMode = false;
  bool _routing = false;
  GeoPoint? _routeStart;
  GeoPoint? _routeEnd;
  String? _routeEndName;
  RouteResult? _routeResult;
  String? _savedRouteId;
  int _routeRequestId = 0;

  bool get _routeActive => _routeMode || _routeEnd != null || _routing;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _lightMap = ref.read(appControllerProvider).settings.mapTheme == 'light';
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final pos = ref.read(appControllerProvider).me.pos;
      ref.read(placesProvider.notifier).load(pos);
      // Ask for location permission and centre the map on the rider right
      // away, so the user dot is visible without pressing anything.
      _locate(silent: true);
    });
  }

  @override
  void dispose() {
    _gpsSub?.cancel();
    _speedExpiry?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    if (state != AppLifecycleState.resumed) {
      _gpsSub?.cancel();
      _gpsSub = null;
      _speedExpiry?.cancel();
      setState(() => _speedKmh = null);
      return;
    }
    if (_hasFix && !_locating) {
      _locate(silent: true);
      return;
    }
    if (_hasFix || _locating) return;
    final failure = _locFailure;
    // Returning from the system settings (GPS / app permissions): retry.
    if (failure != null && failure != LocationFailure.permissionDenied) {
      _locate(silent: true);
    }
  }

  String _locationFailureMessage(LocationFailure? failure) {
    switch (failure) {
      case LocationFailure.serviceDisabled:
        return tr('Геолокация выключена. Включите GPS в настройках телефона.');
      case LocationFailure.permissionDenied:
        return tr(
          'Нужен доступ к геолокации. Нажмите «Повторить» и разрешите его.',
        );
      case LocationFailure.permissionDeniedForever:
        return tr(
          'Доступ к геолокации запрещён. Включите его в настройках приложения.',
        );
      case LocationFailure.timeout:
        return tr(
          'Нет сигнала GPS. Проверьте, что геолокация включена, и повторите.',
        );
      case LocationFailure.unavailable:
      case null:
        return tr('Геолокация недоступна. Проверьте настройки и повторите.');
    }
  }

  Future<void> _locate({bool silent = false}) async {
    if (_locating) return;
    setState(() => _locating = true);
    final res = await ref.read(locationServiceProvider).locate();
    if (!mounted) return;
    final pos = res.pos;
    setState(() {
      _locating = false;
      if (pos == null) {
        _locFailure = res.failure ?? LocationFailure.unavailable;
      } else {
        _locFailure = null;
        _hasFix = true;
        _focusPos = pos;
        _focusNonce++;
      }
    });
    if (pos == null) {
      await _gpsSub?.cancel();
      _gpsSub = null;
      _speedExpiry?.cancel();
      if (!mounted) return;
      setState(() => _speedKmh = null);
      if (!silent) showSnack(context, _locationFailureMessage(res.failure));
      return;
    }
    _gpsSub ??= ref
        .read(locationServiceProvider)
        .positionStream()
        .listen(
          (fix) {
            if (!mounted) return;
            setState(() {
              _speedKmh = fix.speedAvailable ? fix.speedKmh : null;
            });
            ref.read(appControllerProvider.notifier).setMyPosition(fix.pos);
            _speedExpiry?.cancel();
            _speedExpiry = Timer(const Duration(seconds: 15), () {
              if (mounted) setState(() => _speedKmh = null);
            });
          },
          onError: (Object _) {
            if (mounted) setState(() => _speedKmh = null);
          },
        );
    // The position is stored locally only (never uploaded).
    ref.read(appControllerProvider.notifier).setMyPosition(pos);
    await ref.read(placesProvider.notifier).load(pos, force: true);
    if (!mounted) return;
    if (!silent) {
      final ps = ref.read(placesProvider);
      if (ps.error != null) {
        showSnack(context, ps.error!);
      } else {
        showSnack(
          context,
          tr('Позиция обновлена · мест OpenStreetMap рядом: {0}', [
            ps.places.length,
          ]),
        );
      }
    }
  }

  Future<void> _openSettings() async {
    final loc = ref.read(locationServiceProvider);
    try {
      if (_locFailure == LocationFailure.serviceDisabled) {
        await loc.openLocationSettings();
      } else {
        await loc.openAppSettings();
      }
    } catch (_) {
      // Settings cannot be opened on this device; nothing else to do.
    }
  }

  void _openMapAppearance() {
    final settings = ref.read(appControllerProvider).settings;
    showAppSheet<void>(
      context,
      title: tr('Вид карты'),
      subtitle: tr('Настройте карту под себя'),
      builder: (sheetContext) => Column(
        children: [
          _LayerChip(
            label: tr('Тёмная'),
            icon: Icons.dark_mode_rounded,
            color: AppColors.info,
            selected: !_lightMap,
            onTap: () {
              ref
                  .read(appControllerProvider.notifier)
                  .setMapAppearance(theme: 'dark');
              setState(() => _lightMap = false);
              Navigator.pop(sheetContext);
            },
          ),
          _LayerChip(
            label: tr('Светлая'),
            icon: Icons.light_mode_rounded,
            color: AppColors.orange,
            selected: _lightMap,
            onTap: () {
              ref
                  .read(appControllerProvider.notifier)
                  .setMapAppearance(theme: 'light');
              setState(() => _lightMap = true);
              Navigator.pop(sheetContext);
            },
          ),
          const SizedBox(height: 12),
          Text(
            tr('Маркер райдера'),
            style: AppText.body(13, weight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in const [
                ('arrow', 'Стрелка', Icons.navigation_rounded),
                ('sport', 'Спорт', Icons.two_wheeler_rounded),
                ('tour', 'Тур', Icons.motorcycle_rounded),
                ('enduro', 'Эндуро', Icons.terrain_rounded),
                ('cruiser', 'Круизёр', Icons.electric_moped_rounded),
                ('naked', 'Нейкед', Icons.two_wheeler_outlined),
              ])
                ChoiceChip(
                  label: Text(tr(item.$2)),
                  avatar: Icon(item.$3, size: 17),
                  selected: settings.mapMarker == item.$1,
                  onSelected: (_) {
                    ref
                        .read(appControllerProvider.notifier)
                        .setMapAppearance(marker: item.$1);
                    Navigator.pop(sheetContext);
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------- route planner

  void _clearRoute() {
    _routeRequestId++;
    setState(() {
      _routeMode = false;
      _routing = false;
      _routeStart = null;
      _routeEnd = null;
      _routeEndName = null;
      _routeResult = null;
      _savedRouteId = null;
      _focusPos = null;
      _focusNonce++;
    });
  }

  void _toggleRouteMode() {
    if (_routeActive) {
      _clearRoute();
      return;
    }
    setState(() {
      _routeMode = true;
      _routeStart = null;
      _routeEnd = null;
      _routeEndName = null;
      _routeResult = null;
      _savedRouteId = null;
      _searchPin = null;
    });
    if (!_hasFix && !_locating) _locate(silent: true);
  }

  Future<void> _startFromMe() async {
    if (!_hasFix) {
      await _locate();
      if (!mounted || !_hasFix) return;
    }
    final me = ref.read(appControllerProvider).me.pos;
    setState(() {
      _routeMode = true;
      _routeStart = me;
      _routeEnd = null;
      _routeEndName = null;
      _routeResult = null;
      _savedRouteId = null;
    });
  }

  Future<void> _onMapTap(GeoPoint p) async {
    if (_routing) return;
    if (!_routeMode && _routeEnd == null) return;
    // No GPS fix yet: the first tap chooses the start point, the second one
    // becomes the finish (unless a destination was already picked in search).
    if (!_hasFix && _routeStart == null) {
      final end = _routeEnd;
      if (end != null) {
        await _buildRoute(p, end, endName: _routeEndName);
        return;
      }
      setState(() {
        _routeStart = p;
        _routeResult = null;
        _routeEndName = null;
        _savedRouteId = null;
      });
      return;
    }
    final start = _routeStart ?? ref.read(appControllerProvider).me.pos;
    await _buildRoute(start, p);
  }

  Future<void> _buildRoute(
    GeoPoint start,
    GeoPoint end, {
    String? endName,
  }) async {
    if (haversineKm(start, end) < 0.03) {
      showSnack(
        context,
        tr('Точки слишком близко друг к другу — выберите место подальше'),
      );
      return;
    }
    final id = ++_routeRequestId;
    setState(() {
      _routeStart = start;
      _routeEnd = end;
      _routeEndName = endName;
      _routeResult = null;
      _savedRouteId = null;
      _routing = true;
      _routeMode = true;
      _searchPin = null;
    });
    final res = await ref.read(routingServiceProvider).route([start, end]);
    if (!mounted || id != _routeRequestId) return;
    setState(() {
      _routing = false;
      _routeResult = res ?? RouteResult.estimate([start, end]);
      _routeMode = false;
    });
    if (res == null) {
      showSnack(
        context,
        tr('OSRM недоступен: показана схема по прямой. Попробуйте позже.'),
      );
    }
  }

  Future<void> _retryRoute() async {
    final start = _routeStart;
    final end = _routeEnd;
    if (start == null || end == null || _routing) return;
    await _buildRoute(start, end, endName: _routeEndName);
  }

  Future<void> _routeToSearchPin() async {
    final pin = _searchPin;
    if (pin == null) return;
    if (!_hasFix && _routeStart == null) {
      await _locate(silent: true);
      if (!mounted) return;
      if (!_hasFix && _routeStart == null) {
        showSnack(
          context,
          tr(
            'Не удалось определить вашу позицию. Постройте маршрут от точки на карте или нажмите «Я здесь».',
          ),
        );
        return;
      }
    }
    final start = _routeStart ?? ref.read(appControllerProvider).me.pos;
    await _buildRoute(start, pin.pos, endName: pin.title);
  }

  void _saveRoute({bool toRide = false}) {
    final res = _routeResult;
    final start = _routeStart;
    final end = _routeEnd;
    if (res == null || start == null || end == null) return;
    final ctrl = ref.read(appControllerProvider.notifier);
    var id = _savedRouteId;
    if (id == null) {
      final name = _routeEndName;
      final rawTitle = name != null && name.isNotEmpty
          ? tr('Маршрут до «{0}»', [name])
          : tr('Маршрут по карте');
      final title = rawTitle.length > 48 ? rawTitle.substring(0, 48) : rawTitle;
      final route = ctrl.createRoute(
        title: title,
        description: tr('Построен на карте TWIND: {0} → {1}', [
          '${start.lat.toStringAsFixed(5)}, ${start.lng.toStringAsFixed(5)}',
          '${end.lat.toStringAsFixed(5)}, ${end.lng.toStringAsFixed(5)}',
        ]),
        difficulty: 'medium',
        points: List<GeoPoint>.from(res.points),
        coverAsset: photoAsset(1 + ((end.lat.abs() * 1000).round() % 12)),
        distanceKm: res.distanceKm,
        durationMin: res.durationMin,
      );
      id = route.id;
      setState(() => _savedRouteId = id);
    }
    if (toRide) {
      ctrl.setActiveRoute(id);
      context.go('/ride');
    } else {
      context.push('/route/$id');
    }
  }

  Future<void> _openSearch() async {
    final near = _focusPos ?? ref.read(appControllerProvider).me.pos;
    await showAppSheet<void>(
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
            _focusNonce++;
          });
          if (_routeMode || _routeEnd != null) {
            _routeToSearchPin();
          }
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
                text: tr(
                  'Геолокация не отправляется на сервер. Координаты нужны только для карты и поиска мест рядом с вами; переключатели ниже управляют отображением на этом устройстве.',
                ),
              ),
              const SizedBox(height: 12),
              SwitchTile(
                icon: Icons.location_on_rounded,
                color: AppColors.green,
                title: tr('Показывать меня на карте'),
                subtitle: tr(
                  'По умолчанию выключено. Ваша точка видна только вам на этом экране.',
                ),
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
                subtitle: tr(
                  'Согласие на обмен позицией с подписанными райдерами. Отправка включится после подключения сервера.',
                ),
                value: s.shareWithFriends,
                onChanged: ctrl.setShareWithFriends,
              ),
              const SizedBox(height: 8),
              SwitchTile(
                icon: Icons.near_me_rounded,
                color: AppColors.orange,
                title: tr('Участвовать в поиске «Рядом»'),
                subtitle: tr(
                  'Показывать райдеров поблизости и находить вас в ответ.',
                ),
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
                                ? tr('Скрыта настройками · радиус {0} км', [
                                    (s.hideHomeRadiusM / 1000).toStringAsFixed(
                                      1,
                                    ),
                                  ])
                                : tr(
                                    'Не задана. Добавьте её в настройках приватности.',
                                  ),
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

  // --------------------------------------------------------------------- build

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
          child: const MapPin(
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

    // Route planned on the map is drawn on top of everything else.
    final planned = _routeResult;
    if (planned != null && planned.points.length >= 2) {
      polylines.add(
        RidePolyline(
          points: planned.points,
          color: planned.onRoads ? AppColors.info : AppColors.orange,
          width: 8,
        ),
      );
    }
    final routeStart = _routeStart ?? (_hasFix ? state.me.pos : null);
    if (_routeActive) {
      if (routeStart != null &&
          (_routeStart != null || planned != null || _routing)) {
        markers.add(
          RideMarker(
            id: 'route_start',
            position: routeStart,
            child: const MapPin(
              icon: Icons.trip_origin_rounded,
              color: AppColors.green,
              size: 34,
              selected: true,
            ),
          ),
        );
      }
      if (_routeEnd != null) {
        markers.add(
          RideMarker(
            id: 'route_end',
            position: _routeEnd!,
            child: const MapPin(
              icon: Icons.flag_rounded,
              color: AppColors.orange,
              size: 38,
              selected: true,
            ),
          ),
        );
      }
    }
    final fitPoints = <GeoPoint>[];
    if (_routeActive) {
      if (routeStart != null) fitPoints.add(routeStart);
      if (_routeEnd != null) fitPoints.add(_routeEnd!);
      if (planned != null) fitPoints.addAll(planned.points);
    }
    final routeBounds = fitPoints.length >= 2
        ? GeoBounds.fromPoints(fitPoints, pad: 0.22)
        : null;

    final subtitle = _locating
        ? tr('Определяем вашу позицию…')
        : placesState.loading
        ? tr('Загрузка мест OpenStreetMap…')
        : placesState.error != null
        ? tr('OpenStreetMap недоступен · карта работает')
        : _hasFix
        ? tr('Вы на карте · мест рядом: {0}', [state.places.length])
        : tr('OpenStreetMap · онлайн · мест: {0}', [state.places.length]);

    final showLocationNotice = _locFailure != null && !_hasFix;
    final needsSettings =
        _locFailure == LocationFailure.serviceDisabled ||
        _locFailure == LocationFailure.permissionDeniedForever;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Stack(
        children: [
          Positioned.fill(
            child: RideMap(
              vector: true,
              showZoomControls: true,
              markers: markers,
              polylines: polylines,
              // Never draw the "you are here" dot on the default city centre:
              // it appears only after a real GPS fix was received.
              userPos: _hasFix ? state.me.pos : null,
              darkTiles: !_lightMap,
              userMarker: settings.mapMarker,
              focus: _focusPos,
              focusNonce: _focusNonce,
              focusZoom: 15.5,
              bounds: routeBounds,
              fitAll: routeBounds != null,
              fitPadding: const EdgeInsets.fromLTRB(36, 176, 36, 216),
              attributionInsets: const EdgeInsets.only(right: 12, bottom: 172),
              onTapGeo: _routeActive ? _onMapTap : null,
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
                                15,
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
                      Tooltip(
                        message: tr('Найти меня на карте'),
                        child: RoundIconButton(
                          icon: Icons.my_location_rounded,
                          color: _hasFix
                              ? AppColors.green
                              : (_locFailure != null
                                    ? AppColors.warning
                                    : AppColors.text),
                          onTap: _locating ? null : () => _locate(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      RoundIconButton(
                        icon: Icons.tune_rounded,
                        color: AppColors.info,
                        onTap: _openMapAppearance,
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
                        label: tr('Маршрут'),
                        icon: Icons.alt_route_rounded,
                        color: AppColors.orange,
                        selected: _routeActive,
                        onTap: _toggleRouteMode,
                      ),
                      _LayerChip(
                        label: tr('Записать поездку'),
                        icon: Icons.fiber_manual_record_rounded,
                        color: AppColors.orange,
                        selected: false,
                        onTap: () => context.go('/ride'),
                      ),
                      _LayerChip(
                        label: tr('Пробки'),
                        icon: Icons.traffic_rounded,
                        color: AppColors.textDim,
                        selected: false,
                        onTap: () => showSnack(
                          context,
                          tr('Данные о пробках не подключены'),
                        ),
                      ),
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
                if (_searchPin != null && !_routeActive)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(12, 5, 4, 5),
                      decoration: BoxDecoration(
                        color: AppColors.card.withValues(alpha: 0.96),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.stroke),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.location_on_rounded,
                            size: 18,
                            color: AppColors.info,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _searchPin!.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.body(13, weight: FontWeight.w700),
                            ),
                          ),
                          TextButton(
                            onPressed: _routeToSearchPin,
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              minimumSize: const Size(0, 34),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Text(tr('Маршрут')),
                          ),
                          GestureDetector(
                            onTap: () => setState(() => _searchPin = null),
                            behavior: HitTestBehavior.opaque,
                            child: const Padding(
                              padding: EdgeInsets.all(6),
                              child: Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: AppColors.textDim,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (showLocationNotice)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(12, 10, 8, 4),
                      decoration: BoxDecoration(
                        color: AppColors.card.withValues(alpha: 0.96),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.orange.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(top: 1),
                                child: Icon(
                                  Icons.location_off_rounded,
                                  size: 17,
                                  color: AppColors.orange,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _locationFailureMessage(_locFailure),
                                  style: AppText.body(
                                    12.5,
                                    height: 1.35,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              if (needsSettings)
                                TextButton(
                                  onPressed: _openSettings,
                                  style: TextButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                    ),
                                    minimumSize: const Size(0, 34),
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: Text(tr('Настройки')),
                                ),
                              TextButton(
                                onPressed: _locating ? null : () => _locate(),
                                style: TextButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                  minimumSize: const Size(0, 34),
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: Text(tr('Повторить')),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.card.withValues(alpha: 0.96),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.stroke),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        child: Text(
                          _speedKmh == null
                              ? tr('Скорость: нет данных GPS')
                              : tr('Скорость: {0} км/ч', [_speedKmh!.round()]),
                          style: AppText.body(12, weight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                // ------------------------------------------- bottom overlay
                if (_routeActive)
                  _buildRoutePanel()
                else ...[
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
                              color: AppColors.card.withValues(alpha: 0.92),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: AppColors.stroke,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.location_off_rounded,
                                  size: 18,
                                  color: AppColors.textDim,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  tr('Только для меня'),
                                  style: AppText.body(
                                    13,
                                    weight: FontWeight.w800,
                                    color: AppColors.text,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (visible.isNotEmpty || hiddenByHome > 0) SizedBox(
                    height: 112,
                    child: _NearbyStrip(
                      riders: visible,
                      hiddenByHome: hiddenByHome,
                    ),
                  ),
                ],
                const SizedBox(height: 6),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoutePanel() {
    final res = _routeResult;
    final hasStart = _routeStart != null || _hasFix;
    final title =
        res != null && _routeEndName != null && _routeEndName!.isNotEmpty
        ? tr('Маршрут до «{0}»', [_routeEndName])
        : tr('Маршрут по карте');
    final hint = hasStart
        ? tr('Коснитесь карты, чтобы выбрать финиш.')
        : tr(
            'Первое нажатие на карту — старт, второе — финиш. Или нажмите «Старт от меня».',
          );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 2),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 10, 12),
        decoration: BoxDecoration(
          color: AppColors.card.withValues(alpha: 0.97),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.stroke),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.alt_route_rounded,
                  color: AppColors.orange,
                  size: 19,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(14, weight: FontWeight.w800),
                  ),
                ),
                GestureDetector(
                  onTap: _clearRoute,
                  behavior: HitTestBehavior.opaque,
                  child: const Padding(
                    padding: EdgeInsets.all(6),
                    child: Icon(
                      Icons.close_rounded,
                      size: 19,
                      color: AppColors.textDim,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (_routing)
              Padding(
                padding: const EdgeInsets.fromLTRB(0, 4, 4, 6),
                child: Row(
                  children: [
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: AppColors.orange,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        tr('Прокладываю маршрут по дорогам…'),
                        style: AppText.body(
                          13,
                          color: AppColors.textDim,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else if (res != null) ...[
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    '${formatKm(res.distanceKm)} · ~${formatMinutes(res.durationMin)}',
                    style: AppText.body(18, weight: FontWeight.w800),
                  ),
                  _RouteBadge(onRoads: res.onRoads),
                  Text(
                    tr('Без учёта пробок'),
                    style: AppText.body(11, color: AppColors.textDim),
                  ),
                ],
              ),
              if (!res.onRoads)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: _retryRoute,
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: const Size(0, 34),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(tr('Повторить по дорогам OSRM')),
                  ),
                ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    flex: 11,
                    child: PrimaryButton(
                      label: _savedRouteId == null
                          ? tr('Сохранить')
                          : tr('Открыть'),
                      icon: Icons.bookmark_add_outlined,
                      height: 42,
                      onPressed: () => _saveRoute(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 8,
                    child: GhostButton(
                      label: tr('В RIDE'),
                      icon: Icons.bolt_rounded,
                      height: 42,
                      color: AppColors.green,
                      onPressed: () => _saveRoute(toRide: true),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.only(left: 2, right: 6),
                child: Text(
                  tr('Коснитесь карты — новый финиш'),
                  style: AppText.body(
                    11,
                    color: AppColors.textDim,
                    weight: FontWeight.w600,
                  ),
                ),
              ),
            ] else ...[
              Padding(
                padding: const EdgeInsets.only(left: 2, right: 8, top: 2),
                child: Text(
                  hint,
                  style: AppText.body(
                    12.5,
                    color: AppColors.textDim,
                    weight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    flex: 11,
                    child: GhostButton(
                      label: tr('Старт от меня'),
                      icon: Icons.my_location_rounded,
                      height: 42,
                      color: AppColors.green,
                      onPressed: _startFromMe,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 6,
                    child: GhostButton(
                      label: tr('Отмена'),
                      height: 42,
                      onPressed: _clearRoute,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RouteBadge extends StatelessWidget {
  const _RouteBadge({required this.onRoads});
  final bool onRoads;

  @override
  Widget build(BuildContext context) {
    final color = onRoads ? AppColors.green : AppColors.orange;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            onRoads ? Icons.check_circle_rounded : Icons.info_outline_rounded,
            size: 13,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            onRoads ? tr('По дорогам OSRM') : tr('По прямой'),
            style: AppText.body(11, weight: FontWeight.w800, color: color),
          ),
        ],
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
                child: Text(tr('Включить')),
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
                ? tr(
                    'Райдеры поблизости скрыты правилом домашней зоны ({0}).',
                    [hiddenByHome],
                  )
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
