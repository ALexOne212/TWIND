import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' as ll;

import '../core/theme/app_theme.dart';
import '../core/utils/geo.dart';
import '../data/models.dart';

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

/// Interactive map backed by real OpenStreetMap tiles (CARTO dark basemap).
/// Markers, polylines and the user dot are rendered as vector overlays, so
/// every layer stays crisp at any zoom level. Tiles require network access;
/// when offline the last cached tiles and all overlays remain visible.
class RideMap extends StatefulWidget {
  const RideMap({
    super.key,
    this.markers = const [],
    this.polylines = const [],
    this.userPos,
    this.focus,
    this.bounds,
    this.fitAll = false,
    this.minZoom = 0.9,
    this.onTapGeo,
    this.showLabels = true,
    this.backgroundColor,
    this.borderRadius = 0,
    this.interactive = true,
  });

  final List<RideMarker> markers;
  final List<RidePolyline> polylines;
  final GeoPoint? userPos;
  final GeoPoint? focus;
  final GeoBounds? bounds;
  final bool fitAll;
  final double minZoom;
  final ValueChanged<GeoPoint>? onTapGeo;
  final bool showLabels;
  final Color? backgroundColor;
  final double borderRadius;
  final bool interactive;

  @override
  State<RideMap> createState() => _RideMapState();
}

class _RideMapState extends State<RideMap> {
  final MapController _map = MapController();
  bool _ready = false;
  bool _pendingFit = false;

  GeoBounds get _bounds => widget.bounds ?? GeoBounds.city();

  @override
  void didUpdateWidget(covariant RideMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.bounds != widget.bounds ||
        oldWidget.fitAll != widget.fitAll ||
        oldWidget.focus != widget.focus ||
        oldWidget.userPos != widget.userPos ||
        oldWidget.minZoom != widget.minZoom) {
      if (_ready) {
        _pendingFit = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _ready && _pendingFit) _applyView();
        });
      }
    }
  }

  void _onMapReady() {
    _ready = true;
    _applyView();
  }

  /// Centres the camera on [RideMap.focus] or fits [RideMap.bounds].
  void _applyView() {
    _pendingFit = false;
    if (!_ready) return;
    try {
      if (widget.fitAll) {
        final b = _bounds;
        final spanLat = (b.maxLat - b.minLat).abs();
        final spanLng = (b.maxLng - b.minLng).abs();
        if (spanLat < 1e-5 && spanLng < 1e-5) {
          _map.move(ll.LatLng(b.minLat, b.minLng), 13.5);
        } else {
          _map.fitCamera(
            CameraFit.bounds(
              bounds: LatLngBounds(
                ll.LatLng(b.minLat, b.minLng),
                ll.LatLng(b.maxLat, b.maxLng),
              ),
              padding: const EdgeInsets.all(18),
              maxZoom: 15.5,
            ),
          );
        }
      } else {
        final focus = widget.focus ?? widget.userPos ?? kCityCenter;
        _map.move(_toLatLng(focus), 13.5 * widget.minZoom.clamp(0.6, 1.8));
      }
    } catch (_) {
      // The map may still be settling during layout; the next frame retries.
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
          child: const Align(
            alignment: Alignment.center,
            child: IgnorePointer(child: _UserDot()),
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
                initialZoom: widget.fitAll ? 11.2 : 13.5,
                minZoom: 2,
                maxZoom: 19,
                backgroundColor: AppColors.bg,
                onMapReady: _onMapReady,
                interactionOptions: InteractionOptions(
                  flags: widget.interactive ? InteractiveFlag.all : InteractiveFlag.none,
                ),
                onTap: widget.onTapGeo == null
                    ? null
                    : (tapPosition, point) => widget.onTapGeo!(
                          GeoPoint(point.latitude, point.longitude),
                        ),
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}.png',
                  subdomains: const ['a', 'b', 'c', 'd'],
                  userAgentPackageName: 'app.rideon.mobile',
                  maxZoom: 19,
                ),
                if (polylines.isNotEmpty)
                  PolylineLayer(polylines: polylines),
                if (markers.isNotEmpty) MarkerLayer(markers: markers),
              ],
            ),
          ),
          // Required attribution for OpenStreetMap data and CARTO tiles.
          Positioned(
            right: 6,
            bottom: 4,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  child: Text(
                    '© OpenStreetMap · CARTO',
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

class _UserDot extends StatefulWidget {
  const _UserDot();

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
                  color: const Color(0xFF5AB8FF).withValues(alpha: 0.28 * (1 - t)),
                ),
              ),
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: const Color(0xFF5AB8FF),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF5AB8FF).withValues(alpha: 0.6),
                      blurRadius: 12,
                    ),
                  ],
                ),
              ),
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
