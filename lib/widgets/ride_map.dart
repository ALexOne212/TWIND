import 'dart:async';
import 'dart:math' as math;
import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' as ll;
import 'package:maplibre_gl/maplibre_gl.dart' as ml;

import '../core/services/places_service.dart';
import '../core/l10n/l10n.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/geo.dart';
import '../data/models.dart';

/// Keyless OpenStreetMap tile source used by [RideMap]. The CARTO basemap
/// started answering with "API KEY REQUIRED" placeholder tiles, so the map
/// uses the community OSM servers directly.
const String kOsmTileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

/// Second keyless OSM style, tried automatically when the primary fails.
const String kOsmFallbackTileUrl =
    'https://tile.openstreetmap.de/{z}/{x}/{y}.png';

/// Calm, schematic treatment for the OSM basemap.
///
/// OSM's standard tiles contain many small labels and building details. A
/// desaturated, low-contrast layer makes the map read like a scheme while the
/// vector overlays (route, pins and the rider) remain bright and actionable.
/// This filter is applied to tiles only, never to markers or polylines.
const ColorFilter kDarkMapFilter = ColorFilter.matrix(<double>[
  -0.27,
  -0.54,
  -0.06,
  0,
  230,
  -0.27,
  -0.54,
  -0.06,
  0,
  236,
  -0.27,
  -0.54,
  -0.06,
  0,
  244,
  0,
  0,
  0,
  1,
  0,
]);

/// Identity colour filter (used when [RideMap.darkTiles] is false).
const ColorFilter _kNoMapFilter = ColorFilter.matrix(<double>[
  1,
  0,
  0,
  0,
  0,
  0,
  1,
  0,
  0,
  0,
  0,
  0,
  1,
  0,
  0,
  0,
  0,
  0,
  1,
  0,
]);

/// Coordinate bounds shown by [RideMap]. The default covers the map centre
/// stored in [kCityCenter].
class GeoBounds {
  const GeoBounds(this.minLat, this.maxLat, this.minLng, this.maxLng);

  factory GeoBounds.city() =>
      const GeoBounds(kMinLat, kMaxLat, kMinLng, kMaxLng);

  factory GeoBounds.fromPoints(List<GeoPoint> pts, {double pad = 0.18}) {
    if (pts.isEmpty) return GeoBounds.city();
    var minLat = pts.first.lat,
        maxLat = pts.first.lat,
        minLng = pts.first.lng,
        maxLng = pts.first.lng;
    for (final p in pts) {
      minLat = math.min(minLat, p.lat);
      maxLat = math.max(maxLat, p.lat);
      minLng = math.min(minLng, p.lng);
      maxLng = math.max(maxLng, p.lng);
    }
    final dLat = math.max(maxLat - minLat, 0.012);
    final dLng = math.max(maxLng - minLng, 0.02);
    return GeoBounds(
      minLat - dLat * pad,
      maxLat + dLat * pad,
      minLng - dLng * pad,
      maxLng + dLng * pad,
    );
  }

  final double minLat;
  final double maxLat;
  final double minLng;
  final double maxLng;

  @override
  bool operator ==(Object other) =>
      other is GeoBounds &&
      other.minLat == minLat &&
      other.maxLat == maxLat &&
      other.minLng == minLng &&
      other.maxLng == maxLng;

  @override
  int get hashCode => Object.hash(minLat, maxLat, minLng, maxLng);
}

class RideMarker {
  const RideMarker({
    required this.id,
    required this.position,
    required this.child,
    this.onTap,
    this.anchor = const Offset(-0.5, -1.0),
    this.width = 64,
    this.height = 64,
  });

  final String id;
  final GeoPoint position;
  final Widget child;
  final VoidCallback? onTap;

  /// Fractional anchor: (-0.5, -1.0) points at the bottom-centre of the child,
  /// (-0.5, -0.5) centres it.
  final Offset anchor;

  /// Box size given to the map marker. The child is aligned inside this box
  /// according to [anchor], so it must be at least as large as the child.
  final double width;
  final double height;
}

class RidePolyline {
  const RidePolyline({
    required this.points,
    this.color = AppColors.orange,
    this.width = 10,
    this.glow = true,
  });
  final List<GeoPoint> points;
  final Color color;
  final double width;
  final bool glow;
}

ll.LatLng _toLatLng(GeoPoint p) => ll.LatLng(p.lat, p.lng);

Alignment _markerAlignment(Offset anchor) {
  if (anchor.dy <= -0.99) {
    if (anchor.dx.abs() < 0.01) return Alignment.topCenter;
    if (anchor.dx < 0) return Alignment.topLeft;
    return Alignment.topRight;
  }
  if (anchor.dy >= -0.01) {
    if (anchor.dx.abs() < 0.01) return Alignment.bottomCenter;
    if (anchor.dx < 0) return Alignment.bottomLeft;
    return Alignment.bottomRight;
  }
  if ((anchor.dy + 0.5).abs() < 0.01) {
    if (anchor.dx.abs() < 0.01) return Alignment.center;
    if (anchor.dx < 0) return Alignment.centerLeft;
    return Alignment.centerRight;
  }
  return Alignment(anchor.dx * 2, anchor.dy * 2);
}

/// Interactive map backed by real OpenStreetMap tiles (keyless OSM servers,
/// dark-styled to match the app). Markers, polylines and the user dot are
/// rendered as vector overlays, so every layer stays crisp at any zoom level.
/// Tiles require network access; when offline the last cached tiles and all
/// overlays remain visible.
class RideMap extends StatefulWidget {
  const RideMap({
    super.key,
    this.markers = const [],
    this.polylines = const [],
    this.userPos,
    this.focus,
    this.focusNonce = 0,
    this.focusZoom = 15,
    this.bounds,
    this.fitAll = false,
    this.fitPadding = const EdgeInsets.all(24),
    this.minZoom = 2,
    this.maxZoom = 19,
    this.onTapGeo,
    this.showLabels = true,
    this.backgroundColor,
    this.borderRadius = 0,
    this.interactive = true,
    this.darkTiles = true,
    this.userMarker = 'arrow',
    this.attributionInsets = const EdgeInsets.only(right: 6, bottom: 4),
    this.vector = false,
    this.showZoomControls = false,
  });

  final List<RideMarker> markers;
  final List<RidePolyline> polylines;
  final GeoPoint? userPos;

  /// Explicit camera target. When it changes (or [focusNonce] is bumped) the
  /// camera moves to this point at [focusZoom].
  final GeoPoint? focus;

  /// Bump to re-centre on the same [focus] point (e.g. pressing "locate" again).
  final int focusNonce;
  final double focusZoom;

  /// Bounds used when [fitAll] is true.
  final GeoBounds? bounds;
  final bool fitAll;

  /// Padding kept free around the fitted bounds (for overlays/controls).
  final EdgeInsets fitPadding;
  final double minZoom;
  final double maxZoom;
  final ValueChanged<GeoPoint>? onTapGeo;
  final bool showLabels;
  final Color? backgroundColor;
  final double borderRadius;
  final bool interactive;
  final bool darkTiles;
  final String userMarker;
  final EdgeInsets attributionInsets;
  final bool vector;
  final bool showZoomControls;

  @override
  State<RideMap> createState() => _RideMapState();
}

class _RideMapState extends State<RideMap> {
  final MapController _map = MapController();

  /// One tile provider for the lifetime of this widget; the TileLayer
  /// disposes it together with itself.
  // A mutable map: TileLayer adds its User-Agent header in place.
  late final TileProvider _tileProvider = NetworkTileProvider(
    headers: {'User-Agent': PlacesService.userAgent},
  );

  bool _ready = false;
  bool _pendingFit = false;
  int _viewRetries = 0;

  GeoBounds get _bounds => widget.bounds ?? GeoBounds.city();

  @override
  void didUpdateWidget(covariant RideMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    final boundsChanged =
        oldWidget.bounds != widget.bounds || oldWidget.fitAll != widget.fitAll;
    final focusChanged =
        oldWidget.focus != widget.focus ||
        oldWidget.focusNonce != widget.focusNonce;
    final gotUserPos = oldWidget.userPos == null && widget.userPos != null;
    if (boundsChanged || focusChanged || gotUserPos) {
      _scheduleApplyView();
    }
  }

  void _scheduleApplyView() {
    if (!_ready) return;
    _pendingFit = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _ready && _pendingFit) _applyView();
    });
  }

  void _onMapReady() {
    _ready = true;
    _applyView();
  }

  double get _zoom =>
      widget.focusZoom.clamp(widget.minZoom, widget.maxZoom).toDouble();

  /// Centres the camera on [RideMap.focus]/[RideMap.userPos] or fits bounds.
  void _applyView() {
    _pendingFit = false;
    if (!_ready) return;
    try {
      if (widget.fitAll) {
        final b = _bounds;
        final spanLat = (b.maxLat - b.minLat).abs();
        final spanLng = (b.maxLng - b.minLng).abs();
        if (spanLat < 1e-5 && spanLng < 1e-5) {
          _map.move(ll.LatLng(b.minLat, b.minLng), _zoom);
        } else {
          _map.fitCamera(
            CameraFit.bounds(
              bounds: LatLngBounds(
                ll.LatLng(b.minLat, b.minLng),
                ll.LatLng(b.maxLat, b.maxLng),
              ),
              padding: widget.fitPadding,
              maxZoom: 15.5,
            ),
          );
        }
      } else {
        final focus = widget.focus ?? widget.userPos ?? kCityCenter;
        _map.move(_toLatLng(focus), _zoom);
      }
      _viewRetries = 0;
    } catch (_) {
      // The map may still be settling during layout; retry on the next frame
      // a few times, then give up instead of looping forever.
      if (_viewRetries >= 6) return;
      _viewRetries++;
      _pendingFit = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _ready && _pendingFit) _applyView();
      });
    }
  }

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.vector &&
        !Platform.environment.containsKey('FLUTTER_TEST') &&
        (Platform.isAndroid || Platform.isIOS)) {
      return _VectorRideMap(map: widget);
    }
    final initial = widget.fitAll
        ? _centerOf(_bounds)
        : _toLatLng(widget.focus ?? widget.userPos ?? kCityCenter);

    final polylines = <Polyline>[];
    for (final line in widget.polylines) {
      if (line.points.length < 2) continue;
      final pts = line.points.map(_toLatLng).toList();
      if (line.glow) {
        polylines.add(
          Polyline(
            points: pts,
            strokeWidth: line.width + 10,
            color: line.color.withValues(alpha: 0.22),
            strokeCap: StrokeCap.round,
            strokeJoin: StrokeJoin.round,
          ),
        );
      }
      polylines.add(
        Polyline(
          points: pts,
          strokeWidth: line.width,
          color: line.color,
          strokeCap: StrokeCap.round,
          strokeJoin: StrokeJoin.round,
        ),
      );
    }

    final markers = <Marker>[
      ...widget.markers.map((mk) {
        final align = _markerAlignment(mk.anchor);
        return Marker(
          point: _toLatLng(mk.position),
          width: mk.width,
          height: mk.height,
          alignment: align,
          // flutter_map gives the child tight box constraints; align the
          // natural-size widget inside so the anchor stays on the point.
          child: Align(
            alignment: Alignment(-align.x, -align.y),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: mk.onTap,
              child: mk.child,
            ),
          ),
        );
      }),
      if (widget.userPos != null)
        Marker(
          point: _toLatLng(widget.userPos!),
          width: 64,
          height: 64,
          alignment: Alignment.center,
          child: Align(
            alignment: Alignment.center,
            child: IgnorePointer(child: _UserDot(marker: widget.userMarker)),
          ),
        ),
    ];

    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: Stack(
        children: [
          Positioned.fill(
            child: FlutterMap(
              mapController: _map,
              options: MapOptions(
                initialCenter: initial,
                initialZoom: widget.fitAll ? 11.2 : _zoom,
                minZoom: widget.minZoom,
                maxZoom: widget.maxZoom,
                backgroundColor: AppColors.bg,
                onMapReady: _onMapReady,
                interactionOptions: InteractionOptions(
                  flags: widget.interactive
                      ? InteractiveFlag.all
                      : InteractiveFlag.none,
                ),
                onTap: widget.onTapGeo == null
                    ? null
                    : (tapPosition, point) => widget.onTapGeo!(
                        GeoPoint(point.latitude, point.longitude),
                      ),
              ),
              children: [
                ColorFiltered(
                  colorFilter: widget.darkTiles
                      ? kDarkMapFilter
                      : _kNoMapFilter,
                  child: TileLayer(
                    urlTemplate: kOsmTileUrl,
                    fallbackUrl: kOsmFallbackTileUrl,
                    userAgentPackageName: 'app.rideon.mobile',
                    tileProvider: _tileProvider,
                    maxZoom: widget.maxZoom,
                  ),
                ),
                // A light graphite veil suppresses tiny OSM details and keeps
                // the basemap quiet. It is deliberately before the vector
                // layers, so the route and all controls stay vivid.
                if (widget.darkTiles)
                  const ColoredBox(color: Color(0x33101820)),
                if (polylines.isNotEmpty) PolylineLayer(polylines: polylines),
                if (markers.isNotEmpty) MarkerLayer(markers: markers),
              ],
            ),
          ),
          if (widget.showZoomControls && widget.interactive)
            Positioned(
              right: 16,
              top: 220,
              child: MapZoomControls(
                onZoomIn: () {
                  final cam = _map.camera;
                  _map.move(
                    cam.center,
                    (cam.zoom + 1)
                        .clamp(widget.minZoom, widget.maxZoom)
                        .toDouble(),
                  );
                },
                onZoomOut: () {
                  final cam = _map.camera;
                  _map.move(
                    cam.center,
                    (cam.zoom - 1)
                        .clamp(widget.minZoom, widget.maxZoom)
                        .toDouble(),
                  );
                },
              ),
            ),
          // Required attribution for OpenStreetMap data and tiles.
          Positioned(
            right: widget.attributionInsets.right,
            bottom: widget.attributionInsets.bottom,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  child: Text(
                    '© OpenStreetMap contributors',
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFB7BECE),
                      height: 1.2,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (widget.backgroundColor != null)
            Positioned.fill(
              child: IgnorePointer(
                child: ColoredBox(color: widget.backgroundColor!),
              ),
            ),
        ],
      ),
    );
  }

  ll.LatLng _centerOf(GeoBounds b) =>
      ll.LatLng((b.minLat + b.maxLat) / 2, (b.minLng + b.maxLng) / 2);
}

const String _vectorDarkStyleUrl = 'https://tiles.openfreemap.org/styles/dark';
const String _vectorLightStyleUrl =
    'https://tiles.openfreemap.org/styles/positron';

/// OpenFreeMap vector style used by the native map. The native renderer
/// fetches the style, its TileJSON and vector tiles itself, so the phone keeps
/// the full dark vector look instead of falling back to the old raster map.
String openFreeMapStyleUrl({required bool dark}) =>
    dark ? _vectorDarkStyleUrl : _vectorLightStyleUrl;

/// Native vector basemap with Flutter overlays, retaining the existing marker UI.
class _VectorRideMap extends StatefulWidget {
  const _VectorRideMap({required this.map});
  final RideMap map;
  @override
  State<_VectorRideMap> createState() => _VectorRideMapState();
}

class _VectorRideMapState extends State<_VectorRideMap> {
  static const Duration _loadTimeout = Duration(seconds: 25);

  ml.MapLibreMapController? _controller;
  bool _styleReady = false;
  bool _loadError = false;
  int _lineRevision = 0;
  int _mapKey = 0;
  Timer? _loadTimer;
  late final ValueNotifier<ml.CameraPosition?> _camera;

  @override
  void initState() {
    super.initState();
    _camera = ValueNotifier<ml.CameraPosition?>(_initialCamera(widget.map));
    _startLoadTimer();
  }

  ml.CameraPosition _initialCamera(RideMap map) {
    final focus = map.focus ?? map.userPos ?? kCityCenter;
    return ml.CameraPosition(target: _latLng(focus), zoom: map.focusZoom);
  }

  void _setCamera(ml.CameraPosition? position) {
    if (position == null) return;
    final old = _camera.value;
    if (old != null &&
        old.target.latitude == position.target.latitude &&
        old.target.longitude == position.target.longitude &&
        old.zoom == position.zoom &&
        old.bearing == position.bearing &&
        old.tilt == position.tilt) {
      return;
    }
    _camera.value = position;
  }

  void _onCameraIdle() {
    _setCamera(_controller?.cameraPosition);
  }

  void _startLoadTimer() {
    _loadTimer?.cancel();
    _loadTimer = Timer(_loadTimeout, () {
      if (!mounted || _styleReady) return;
      setState(() => _loadError = true);
    });
  }

  void _retry() {
    _loadTimer?.cancel();
    _camera.value = _initialCamera(widget.map);
    setState(() {
      _controller = null;
      _styleReady = false;
      _loadError = false;
      _mapKey++;
    });
    _startLoadTimer();
  }

  @override
  void dispose() {
    _loadTimer?.cancel();
    _camera.dispose();
    super.dispose();
  }

  ml.LatLng _latLng(GeoPoint p) => ml.LatLng(p.lat, p.lng);

  @override
  void didUpdateWidget(covariant _VectorRideMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.map.darkTiles != widget.map.darkTiles) {
      _loadTimer?.cancel();
      _camera.value = _initialCamera(widget.map);
      setState(() {
        _styleReady = false;
        _loadError = false;
        _mapKey++;
      });
      _startLoadTimer();
    }
    final a = oldWidget.map, b = widget.map;
    if (a.focus != b.focus ||
        a.focusNonce != b.focusNonce ||
        a.bounds != b.bounds ||
        a.fitAll != b.fitAll ||
        (a.userPos == null && b.userPos != null)) {
      _applyCamera();
    }
    if (a.polylines != b.polylines) _drawLines();
  }

  Future<void> _applyCamera() async {
    final c = _controller;
    if (c == null) return;
    final map = widget.map;
    try {
      if (map.fitAll && map.bounds != null) {
        final b = map.bounds!;
        await c.moveCamera(
          ml.CameraUpdate.newLatLngBounds(
            ml.LatLngBounds(
              southwest: ml.LatLng(b.minLat, b.minLng),
              northeast: ml.LatLng(b.maxLat, b.maxLng),
            ),
            left: map.fitPadding.left,
            right: map.fitPadding.right,
            top: map.fitPadding.top,
            bottom: map.fitPadding.bottom,
          ),
        );
      } else {
        await c.moveCamera(
          ml.CameraUpdate.newLatLngZoom(
            _latLng(map.focus ?? map.userPos ?? kCityCenter),
            map.focusZoom.clamp(map.minZoom, map.maxZoom),
          ),
        );
      }
      _setCamera(c.cameraPosition);
    } catch (_) {
      /* Native map may still be initialising. */
    }
  }

  Future<void> _drawLines() async {
    final c = _controller;
    if (c == null || !_styleReady) return;
    final revision = ++_lineRevision;
    try {
      await c.clearLines();
      if (revision != _lineRevision || !mounted) return;
      final options = [
        for (final line in widget.map.polylines)
          if (line.points.length >= 2)
            ml.LineOptions(
              geometry: line.points.map(_latLng).toList(),
              lineColor:
                  '#${line.color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}',
              lineOpacity: line.color.a,
              lineWidth: line.width,
              lineJoin: 'round',
            ),
      ];
      if (options.isNotEmpty) await c.addLines(options);
    } catch (_) {
      /* The style may be changing. */
    }
  }

  @override
  Widget build(BuildContext context) {
    final map = widget.map;
    final focus = map.focus ?? map.userPos ?? kCityCenter;
    return ClipRRect(
      borderRadius: BorderRadius.circular(map.borderRadius),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final viewport = constraints.biggest;
          return Stack(
            children: [
              const Positioned.fill(child: ColoredBox(color: AppColors.bg)),
              Positioned.fill(
                child: ml.MapLibreMap(
                  key: ValueKey('${map.darkTiles}-$_mapKey'),
                  styleString: openFreeMapStyleUrl(dark: map.darkTiles),
                  initialCameraPosition: ml.CameraPosition(
                    target: _latLng(focus),
                    zoom: map.focusZoom,
                  ),
                  minMaxZoomPreference: ml.MinMaxZoomPreference(
                    map.minZoom,
                    map.maxZoom,
                  ),
                  scrollGesturesEnabled: map.interactive,
                  zoomGesturesEnabled: map.interactive,
                  rotateGesturesEnabled: false,
                  tiltGesturesEnabled: false,
                  compassEnabled: false,
                  attributionEnabled: false,
                  trackCameraPosition: true,
                  onMapCreated: (controller) {
                    _controller = controller;
                    _styleReady = false;
                  },
                  onStyleLoadedCallback: () {
                    _loadTimer?.cancel();
                    if (!mounted) return;
                    _setCamera(_controller?.cameraPosition);
                    setState(() {
                      _styleReady = true;
                      _loadError = false;
                    });
                    _applyCamera();
                    _drawLines();
                  },
                  onCameraMove: _setCamera,
                  onCameraIdle: _onCameraIdle,
                  onMapClick: (_, point) => map.onTapGeo?.call(
                    GeoPoint(point.latitude, point.longitude),
                  ),
                ),
              ),
              Positioned.fill(
                child: ValueListenableBuilder<ml.CameraPosition?>(
                  valueListenable: _camera,
                  builder: (context, camera, _) => _VectorMarkerOverlay(
                    map: map,
                    camera: camera,
                    viewport: viewport,
                  ),
                ),
              ),
              if (map.showZoomControls && map.interactive)
                Positioned(
                  right: 16,
                  top: 220,
                  child: MapZoomControls(
                    onZoomIn: () =>
                        _controller?.animateCamera(ml.CameraUpdate.zoomIn()),
                    onZoomOut: () =>
                        _controller?.animateCamera(ml.CameraUpdate.zoomOut()),
                  ),
                ),
              if (!_styleReady && !_loadError)
                Positioned.fill(
                  child: ColoredBox(
                    color: AppColors.bg,
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(
                            width: 26,
                            height: 26,
                            child: CircularProgressIndicator(strokeWidth: 2.4),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            tr('Загружаем карту…'),
                            style: AppText.body(13, color: AppColors.textDim),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              if (_loadError)
                Positioned.fill(
                  child: ColoredBox(
                    color: AppColors.bg.withValues(alpha: 0.72),
                    child: Center(
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 28),
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: AppColors.card,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: AppColors.stroke),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.cloud_off_rounded,
                              size: 30,
                              color: AppColors.textDim,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              tr(
                                'Карта не загрузилась. Проверьте интернет и повторите.',
                              ),
                              textAlign: TextAlign.center,
                              style: AppText.body(
                                13.5,
                                weight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 12),
                            FilledButton(
                              onPressed: _retry,
                              child: Text(tr('Повторить')),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              Positioned(
                right: map.attributionInsets.right,
                bottom: map.attributionInsets.bottom,
                child: const DecoratedBox(
                  decoration: BoxDecoration(color: AppColors.card),
                  child: Padding(
                    padding: EdgeInsets.all(4),
                    child: Text(
                      '© OpenStreetMap contributors · OpenFreeMap · OpenMapTiles',
                      style: TextStyle(fontSize: 9, color: AppColors.textDim),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Draws the Flutter markers on top of the native MapLibre view.
///
/// Positions are derived synchronously from the latest camera reported by
/// [MapLibreMap.onCameraMove] instead of calling `toScreenLocationBatch`,
/// which crosses the platform channel asynchronously and therefore lags
/// behind the native map while the user pans or zooms.
class _VectorMarkerOverlay extends StatelessWidget {
  const _VectorMarkerOverlay({
    required this.map,
    required this.camera,
    required this.viewport,
  });

  final RideMap map;
  final ml.CameraPosition? camera;
  final Size viewport;

  @override
  Widget build(BuildContext context) {
    final cam = camera;
    if (cam == null || viewport.isEmpty) return const SizedBox.shrink();
    final target = cam.target;
    Offset project(GeoPoint point) {
      final projected = projectGeoPointToScreen(
        point: point,
        centerLat: target.latitude,
        centerLng: target.longitude,
        zoom: cam.zoom,
        width: viewport.width,
        height: viewport.height,
        bearing: cam.bearing,
      );
      return Offset(projected.x, projected.y);
    }

    final children = <Widget>[];
    for (var i = 0; i < map.markers.length; i++) {
      final marker = map.markers[i];
      final pos = project(marker.position);
      children.add(
        Positioned(
          key: ValueKey('vector_marker_${marker.id}'),
          left: pos.dx - marker.width / 2,
          top: pos.dy - marker.height / 2,
          width: marker.width,
          height: marker.height,
          child: GestureDetector(
            onTap: marker.onTap,
            child: Center(child: marker.child),
          ),
        ),
      );
    }
    final userPos = map.userPos;
    if (userPos != null) {
      final pos = project(userPos);
      children.add(
        Positioned(
          key: const ValueKey('vector_user_dot'),
          left: pos.dx - 22,
          top: pos.dy - 22,
          width: 44,
          height: 44,
          child: IgnorePointer(child: _UserDot(marker: map.userMarker)),
        ),
      );
    }
    return Stack(clipBehavior: Clip.none, children: children);
  }
}

class MapZoomControls extends StatelessWidget {
  const MapZoomControls({
    super.key,
    required this.onZoomIn,
    required this.onZoomOut,
  });
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.card,
    borderRadius: BorderRadius.circular(18),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: tr('Приблизить карту'),
          onPressed: onZoomIn,
          icon: const Icon(Icons.add_rounded),
        ),
        IconButton(
          tooltip: tr('Отдалить карту'),
          onPressed: onZoomOut,
          icon: const Icon(Icons.remove_rounded),
        ),
      ],
    ),
  );
}

class _UserDot extends StatefulWidget {
  const _UserDot({this.marker = 'arrow'});

  final String marker;

  @override
  State<_UserDot> createState() => _UserDotState();
}

class _UserDotState extends State<_UserDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..repeat();

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, _) {
        final t = _pulse.value;
        return SizedBox(
          width: 44,
          height: 44,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 22 + 22 * t,
                height: 22 + 22 * t,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF5AB8FF)
                      .withValues(alpha: 0.28 * (1 - t)),
                ),
              ),
              RiderMapMarker(kind: widget.marker),
            ],
          ),
        );
      },
    );
  }
}

/// Ready-made marker widgets used across the app.
class MapPin extends StatelessWidget {
  const MapPin({
    super.key,
    required this.icon,
    this.color = AppColors.orange,
    this.selected = false,
    this.size = 38,
  });
  final IconData icon;
  final Color color;
  final bool selected;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: selected ? color : AppColors.card,
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 2),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: selected ? 0.55 : 0.3),
                blurRadius: selected ? 18 : 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(
            icon,
            size: size * 0.5,
            color: selected
                ? (color == AppColors.orange || color == AppColors.purple
                      ? Colors.white
                      : AppColors.bg)
                : color,
          ),
        ),
        CustomPaint(size: const Size(10, 7), painter: _PinTipPainter(color)),
      ],
    );
  }
}

class RiderMapMarker extends StatelessWidget {
  const RiderMapMarker({
    super.key,
    this.kind = 'arrow',
    this.color = AppColors.orange,
  });

  final String kind;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final icon = switch (kind) {
      'sport' => Icons.two_wheeler_rounded,
      'tour' => Icons.motorcycle_rounded,
      'enduro' => Icons.terrain_rounded,
      'cruiser' => Icons.electric_moped_rounded,
      'naked' => Icons.two_wheeler_outlined,
      _ => Icons.navigation_rounded,
    };
    return Transform.rotate(
      angle: kind == 'arrow' ? 0 : 0,
      child: Icon(
        icon,
        color: color,
        size: 42,
        shadows: const [Shadow(color: Colors.black, blurRadius: 8)],
      ),
    );
  }
}

class _PinTipPainter extends CustomPainter {
  _PinTipPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(p, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _PinTipPainter old) => old.color != color;
}
