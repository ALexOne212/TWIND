import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_theme.dart';
import '../data/models.dart';

import '../core/l10n/l10n.dart';
/// Shows a consistent TWIND snack bar.
void showSnack(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

void popOrHome(BuildContext context) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go('/map');
  }
}

class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    this.size = 22,
    this.dotColor = AppColors.orange,
    this.markOnly = false,
  });
  final double size;
  final Color dotColor;
  final bool markOnly;

  @override
  Widget build(BuildContext context) {
    final markSize = size * 1.35;
    final mark = SizedBox(
      width: markSize,
      height: markSize,
      child: CustomPaint(painter: _TwindMarkPainter(color: dotColor)),
    );
    if (markOnly) return mark;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        SizedBox(width: size * 0.28),
        Text(
          'TWIND',
          style: AppText.display(
            size,
            weight: FontWeight.w800,
            letterSpacing: 1.6,
            height: 1.0,
          ),
        ),
      ],
    );
  }
}

/// Forward-leaning W built from one continuous rounded ribbon.
class _TwindMarkPainter extends CustomPainter {
  _TwindMarkPainter({required this.color});
  final Color color;

  static const _raw = <Offset>[
    Offset(92, 150),
    Offset(190, 360),
    Offset(256, 232),
    Offset(322, 360),
    Offset(420, 150),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    // Same forward lean as the launcher icon / SVG brand mark.
    Offset point(Offset p) {
      final x = p.dx + (256 - p.dy) * 0.08;
      return Offset(x / 512 * w, p.dy / 512 * h);
    }

    final path = Path()..moveTo(point(_raw.first).dx, point(_raw.first).dy);
    for (final p in _raw.skip(1)) {
      final q = point(p);
      path.lineTo(q.dx, q.dy);
    }
    final light = color == AppColors.orange
        ? const Color(0xFFFFB25F)
        : Color.lerp(color, Colors.white, 0.38)!;
    final deep = color == AppColors.orange
        ? const Color(0xFFE84510)
        : Color.lerp(color, Colors.black, 0.16)!;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.160
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [light, color, deep],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawPath(path, stroke);
  }

  @override
  bool shouldRepaint(covariant _TwindMarkPainter old) => old.color != color;
}

/// Flat, business-like surface used for cards and controls.
class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 14,
    this.color,
    this.border,
    this.onTap,
    this.blur = 0,
    this.opacity = 0.96,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? color;
  final BoxBorder? border;
  final VoidCallback? onTap;
  final double blur;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final appearance = TwindAppearance.maybeOf(context);
    final opacityValue = appearance?.glassOpacity ?? opacity;
    final accent = appearanceAccent(appearance?.glowColor ?? 'orange');
    final glow = appearance?.glowStrength ?? 0.5;
    final content = Container(
      padding: padding,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(color ?? AppColors.card, accent, 0.12 * glow)!
                .withValues(alpha: opacityValue),
            (color ?? AppColors.card).withValues(alpha: opacityValue),
          ],
        ),
        borderRadius: BorderRadius.circular(radius),
        border: border ?? Border.all(color: accent.withValues(alpha: 0.2 + glow * 0.35)),
      ),
      child: child,
    );
    final glass = appearance?.reduceEffects == true ? content : ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8), child: content),
    );
    final surface = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: glow > 0 && appearance?.reduceEffects != true
            ? [BoxShadow(color: accent.withValues(alpha: glow * 0.22), blurRadius: 18, spreadRadius: -3)]
            : null,
      ),
      child: glass,
    );
    if (onTap == null) return surface;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: surface,
    );
  }
}

class RiderAvatar extends StatelessWidget {
  const RiderAvatar({
    super.key,
    this.rider,
    this.initials,
    this.hue = 210,
    this.size = 44,
    this.showOnline = false,
    this.ring = false,
    this.onTap,
  });

  final Rider? rider;
  final String? initials;
  final double hue;
  final double size;
  final bool showOnline;
  final bool ring;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final h = rider?.hue ?? hue;
    final text = initials ?? rider?.initials ?? 'R';
    final online = showOnline && (rider?.online ?? false);
    final base = HSLColor.fromAHSL(1, h % 360, 0.42, 0.52).toColor();
    final second = HSLColor.fromAHSL(1, (h + 42) % 360, 0.46, 0.34).toColor();
    final avatar = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.cardHi2,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(AppColors.cardHi2, base, 0.42)!,
            Color.lerp(AppColors.card, second, 0.42)!,
          ],
        ),
        border: Border.all(
          color: ring ? AppColors.orange : AppColors.strokeStrong,
          width: ring ? 1.8 : 1,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        text,
        style: AppText.display(
          size * 0.32,
          weight: FontWeight.w700,
          color: AppColors.text,
          letterSpacing: 0,
        ),
      ),
    );

    final child = Stack(
      clipBehavior: Clip.none,
      children: [
        avatar,
        if (showOnline)
          Positioned(
            right: -1,
            bottom: -1,
            child: Container(
              width: size * 0.28,
              height: size * 0.28,
              decoration: BoxDecoration(
                color: online ? AppColors.green : AppColors.textFaint,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.bg, width: 2.2),
              ),
            ),
          ),
      ],
    );

    if (onTap == null) return child;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: child,
    );
  }
}

class TagPill extends StatelessWidget {
  const TagPill(
    this.label, {
    super.key,
    this.color = AppColors.textDim,
    this.icon,
    this.filled = false,
    this.onTap,
  });

  final String label;
  final Color color;
  final IconData? icon;
  final bool filled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: filled
            ? color.withValues(alpha: 0.14)
            : AppColors.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: filled ? color.withValues(alpha: 0.45) : AppColors.stroke,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.body(
                12,
                weight: FontWeight.w700,
                color: filled ? color : AppColors.text,
                height: 1.1,
              ),
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return content;
    return GestureDetector(onTap: onTap, child: content);
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.gradient,
    this.height = 50,
    this.expand = true,
    this.textColor = Colors.white,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final Gradient? gradient;
  final double height;
  final bool expand;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final g = gradient ?? AppColors.orangeGradient;
    final button = Opacity(
      opacity: enabled ? 1 : 0.4,
      child: GestureDetector(
        onTap: onPressed,
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: height,
          width: expand ? double.infinity : null,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
            gradient: g,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20, color: textColor),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(
                    15,
                    weight: FontWeight.w800,
                    color: textColor,
                    letterSpacing: 0.1,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return button;
  }
}

class GhostButton extends StatelessWidget {
  const GhostButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.height = 48,
    this.expand = true,
    this.color,
    this.borderColor,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final double height;
  final bool expand;
  final Color? color;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onPressed == null ? 0.4 : 1,
      child: GestureDetector(
        onTap: onPressed,
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: height,
          width: expand ? double.infinity : null,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: borderColor ?? AppColors.strokeStrong),
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 19, color: color ?? AppColors.text),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(
                    14,
                    weight: FontWeight.w700,
                    color: color ?? AppColors.text,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    super.key,
    required this.icon,
    this.onTap,
    this.size = 42,
    this.badge,
    this.color,
    this.background = AppColors.card,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final int? badge;
  final Color? color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    final appearance = TwindAppearance.maybeOf(context);
    final accent = appearanceAccent(appearance?.glowColor ?? 'orange');
    final glow = appearance?.glowStrength ?? 0.5;
    final reduce = appearance?.reduceEffects ?? false;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.lerp(background, accent, 0.16 * glow)!
                      .withValues(alpha: appearance?.glassOpacity ?? 0.9),
                  background.withValues(alpha: appearance?.glassOpacity ?? 0.9),
                ],
              ),
              shape: BoxShape.circle,
              border: Border.all(
                color: accent.withValues(alpha: 0.2 + glow * 0.35),
              ),
              boxShadow: glow > 0 && !reduce
                  ? [
                      BoxShadow(
                        color: accent.withValues(alpha: glow * 0.18),
                        blurRadius: 12,
                        spreadRadius: -2,
                      ),
                    ]
                  : null,
            ),
            child: Icon(icon, size: size * 0.5, color: color ?? AppColors.text),
          ),
          if (badge != null && badge! > 0)
            Positioned(
              right: -2,
              top: -2,
              child: Container(
                constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: AppColors.orange,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.bg, width: 2),
                ),
                alignment: Alignment.center,
                child: Text(
                  '$badge',
                  style: AppText.body(
                    10,
                    weight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.0,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
    this.padding = const EdgeInsets.fromLTRB(20, 24, 20, 12),
    this.icon,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final EdgeInsetsGeometry padding;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: AppColors.orange),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              title,
              style: AppText.body(
                15,
                weight: FontWeight.w800,
                color: AppColors.text,
                height: 1.25,
              ),
            ),
          ),
          if (actionLabel != null)
            GestureDetector(
              onTap: onAction,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                child: Row(
                  children: [
                    Text(
                      actionLabel!,
                      style: AppText.body(
                        13,
                        weight: FontWeight.w700,
                        color: AppColors.orange,
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: AppColors.orange,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class ProgressBar extends StatelessWidget {
  const ProgressBar({
    super.key,
    this.value = 0,
    this.color = AppColors.orange,
    this.height = 6,
    this.background = AppColors.cardHi2,
  });

  final double value;
  final Color color;
  final double height;
  final Color background;

  @override
  Widget build(BuildContext context) {
    final v = value.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: SizedBox(
        height: height,
        child: Stack(
          children: [
            Container(color: background),
            FractionallySizedBox(
              widthFactor: v,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [color, color.withValues(alpha: 0.72)],
                  ),
                  borderRadius: BorderRadius.circular(height),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Flat vector header surface. Photos were removed from the interface; the
/// `asset` string only seeds a restrained tone and geometric pattern so the
/// layout stays varied without large imagery.
class CoverImage extends StatelessWidget {
  const CoverImage({
    super.key,
    required this.asset,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.radius = 0,
    this.scrim = false,
    this.alignment = Alignment.center,
  });

  final String? asset;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double radius;
  final bool scrim;
  final Alignment alignment;

  static const List<Color> _tones = [
    AppColors.orange,
    AppColors.green,
    AppColors.info,
    AppColors.purple,
    AppColors.warning,
  ];

  @override
  Widget build(BuildContext context) {
    final key = asset ?? 'twind';
    var h = 7;
    for (final c in key.codeUnits) {
      h = (h * 31 + c) & 0x7fffffff;
    }
    final tone = _tones[h % _tones.length];
    Widget surface = SizedBox(
      width: width,
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(AppColors.card, tone, 0.18)!,
              AppColors.card,
              AppColors.bg,
            ],
            stops: const [0.0, 0.55, 1.0],
          ),
        ),
        child: CustomPaint(
          painter: _CoverPatternPainter(tone: tone, seed: h),
        ),
      ),
    );
    if (scrim) {
      surface = Stack(
        fit: StackFit.passthrough,
        children: [
          surface,
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.bg.withValues(alpha: 0.0),
                    AppColors.bg.withValues(alpha: 0.25),
                    AppColors.bg.withValues(alpha: 0.88),
                  ],
                  stops: const [0.0, 0.45, 1.0],
                ),
              ),
            ),
          ),
        ],
      );
    }
    if (radius > 0) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: surface,
      );
    }
    return surface;
  }
}

class _CoverPatternPainter extends CustomPainter {
  _CoverPatternPainter({required this.tone, required this.seed});
  final Color tone;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final line = Paint()
      ..color = tone.withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    const step = 26.0;
    for (double x = -size.height; x < size.width + size.height; x += step) {
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height, 0),
        line,
      );
    }
    // Subtle brand chevron (two converging streams) on the right side.
    final mark = Paint()
      ..color = tone.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final s = math.min(size.width, size.height) * 0.34;
    final cx = size.width - s * 0.85;
    final cy = size.height * (seed.isEven ? 0.5 : 0.56);
    final path = Path()
      ..moveTo(cx - s, cy - s * 0.42)
      ..lineTo(cx - s * 0.42, cy + s * 0.42)
      ..lineTo(cx, cy - s * 0.12)
      ..lineTo(cx + s * 0.42, cy + s * 0.42)
      ..lineTo(cx + s, cy - s * 0.42);
    canvas.drawPath(path, mark);
  }

  @override
  bool shouldRepaint(covariant _CoverPatternPainter old) =>
      old.tone != tone || old.seed != seed;
}

/// Standard page scaffold with a consistent glass header.
class AppPage extends StatelessWidget {
  const AppPage({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
    this.body,
    this.child,
    this.padding = EdgeInsets.zero,
    this.showBack = true,
    this.bottom,
    this.resizeToAvoidBottomInset = true,
    this.backgroundColor,
  }) : assert(body != null || child != null);

  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final Widget? body;
  final Widget? child;
  final EdgeInsetsGeometry padding;
  final bool showBack;
  final Widget? bottom;
  final bool resizeToAvoidBottomInset;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor ??
          (TwindAppearance.maybeOf(context)?.backgroundTone == 'graphite'
              ? AppColors.cardHi
              : AppColors.bg),
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(
                children: [
                  if (showBack) ...[
                    RoundIconButton(
                      icon: Icons.arrow_back_rounded,
                      onTap: () => popOrHome(context),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.display(20, weight: FontWeight.w700),
                        ),
                        if (subtitle != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              subtitle!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.body(
                                12.5,
                                color: AppColors.textDim,
                                weight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  for (final a in actions)
                    Padding(padding: const EdgeInsets.only(left: 8), child: a),
                ],
              ),
            ),
            Expanded(
              child: Padding(padding: padding, child: body ?? child!),
            ),
            ?bottom,
          ],
        ),
      ),
    );
  }
}

class AppEmpty extends StatelessWidget {
  const AppEmpty({
    super.key,
    required this.icon,
    required this.title,
    this.text = '',
    this.action,
  });

  final IconData icon;
  final String title;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: AppColors.card,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.stroke),
              ),
              child: Icon(icon, size: 34, color: AppColors.orange),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppText.display(17, weight: FontWeight.w600),
            ),
            if (text.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                text,
                textAlign: TextAlign.center,
                style: AppText.body(14, color: AppColors.textDim),
              ),
            ],
            if (action != null) ...[const SizedBox(height: 20), action!],
          ],
        ),
      ),
    );
  }
}

class SegmentedTabs extends StatelessWidget {
  const SegmentedTabs({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
    this.accent = AppColors.orange,
    this.padding = EdgeInsets.zero,
  });

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;
  final Color accent;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.stroke),
        ),
        child: Row(
          children: [
            for (var i = 0; i < labels.length; i++)
              Expanded(
                child: GestureDetector(
                  onTap: () => onChanged(i),
                  behavior: HitTestBehavior.opaque,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i == index ? accent : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      labels[i],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(
                        13,
                        weight: FontWeight.w800,
                        color: i == index
                            ? (accent == AppColors.orange ||
                                      accent == AppColors.purple ||
                                      accent == AppColors.danger
                                  ? Colors.white
                                  : AppColors.bg)
                            : AppColors.textDim,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.value,
    required this.label,
    this.icon,
    this.accent = AppColors.orange,
    this.compact = false,
  });

  final String value;
  final String label;
  final IconData? icon;
  final Color accent;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(compact ? 12 : 16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.stroke),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: accent),
            const SizedBox(height: 8),
          ],
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.display(
              compact ? 16 : 19,
              weight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.body(
              12,
              color: AppColors.textDim,
              weight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key, this.hint});
  final String text;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 14),
      child: Row(
        children: [
          Text(
            text,
            style: AppText.body(
              13,
              weight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
          if (hint != null) ...[
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                hint!,
                style: AppText.body(12, color: AppColors.textFaint),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class InfoBanner extends StatelessWidget {
  const InfoBanner({
    super.key,
    required this.text,
    this.icon = Icons.info_outline_rounded,
    this.color = AppColors.purple,
    this.title,
  });

  final String text;
  final IconData icon;
  final Color color;
  final String? title;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 19, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) ...[
                  Text(
                    title!,
                    style: AppText.body(
                      13,
                      weight: FontWeight.w800,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 3),
                ],
                Text(
                  text,
                  style: AppText.body(
                    12.5,
                    color: AppColors.text.withValues(alpha: 0.86),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class GradientRing extends CustomPainter {
  GradientRing({required this.progress, required this.colors, this.stroke = 6});
  final double progress;
  final List<Color> colors;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final bgPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = AppColors.cardHi2;
    canvas.drawArc(rect.deflate(stroke / 2), -1.5708, 6.2832, false, bgPaint);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        colors: colors,
        transform: const GradientRotation(-1.5708),
      ).createShader(rect);
    canvas.drawArc(
      rect.deflate(stroke / 2),
      -1.5708,
      6.2832 * progress.clamp(0.0, 1.0) * 0.999,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant GradientRing old) => old.progress != progress;
}

/// Consistent bottom sheet with title, drag handle and keyboard-safe scroll.
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required String title,
  String? subtitle,
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.62),
    builder: (sheetContext) {
      final mq = MediaQuery.of(sheetContext);
      return Padding(
        padding: EdgeInsets.only(bottom: mq.viewInsets.bottom),
        child: Container(
          constraints: BoxConstraints(maxHeight: mq.size.height * 0.9),
          decoration: const BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
            border: Border(top: BorderSide(color: AppColors.stroke)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.cardHi2,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 10, 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: AppText.display(18, weight: FontWeight.w700),
                          ),
                          if (subtitle != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                subtitle,
                                style: AppText.body(
                                  12.5,
                                  color: AppColors.textDim,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: AppColors.textDim,
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    6,
                    20,
                    24 + mq.viewPadding.bottom,
                  ),
                  child: builder(sheetContext),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Confirmation dialog in the TWIND style.
Future<bool> showConfirm(
  BuildContext context, {
  required String title,
  required String message,
  String? confirmLabel,
  String? cancelLabel,
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
        side: const BorderSide(color: AppColors.stroke),
      ),
      backgroundColor: AppColors.card,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppText.display(18, weight: FontWeight.w700)),
            const SizedBox(height: 10),
            Text(
              message,
              style: AppText.body(14, color: AppColors.textDim, height: 1.45),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: GhostButton(
                    label: cancelLabel ?? tr('Отмена'),
                    onPressed: () => Navigator.of(ctx).pop(false),
                    height: 46,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: PrimaryButton(
                    label: confirmLabel ?? tr('Подтвердить'),
                    height: 46,
                    gradient: destructive
                        ? const LinearGradient(
                            colors: [Color(0xFFFF6B7A), Color(0xFFE0364A)],
                          )
                        : null,
                    onPressed: () => Navigator.of(ctx).pop(true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  return result ?? false;
}

/// Enables light status-bar icons for pages with dark backgrounds.
class DarkStatusBar extends StatelessWidget {
  const DarkStatusBar({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: AppColors.bg,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: child,
    );
  }
}
