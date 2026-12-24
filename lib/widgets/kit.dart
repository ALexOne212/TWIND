import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/format.dart';
import '../core/utils/gamification.dart';
import 'common.dart';

import '../core/l10n/l10n.dart';
/// Small circular icon badge with a tinted background.
class IconOrb extends StatelessWidget {
  const IconOrb({
    super.key,
    required this.icon,
    this.color = AppColors.orange,
    this.size = 42,
    this.iconSize,
    this.filled = false,
  });

  final IconData icon;
  final Color color;
  final double size;
  final double? iconSize;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: filled ? color : color.withValues(alpha: 0.14),
        shape: BoxShape.circle,
        border: Border.all(color: color.withValues(alpha: filled ? 0.9 : 0.3)),
      ),
      alignment: Alignment.center,
      child: Icon(
        icon,
        size: iconSize ?? size * 0.5,
        color: filled ? Colors.white : color,
      ),
    );
  }
}

/// Rounded list tile used across settings, garage, help and profile hubs.
class TileCard extends StatelessWidget {
  const TileCard({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    this.highlight = false,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final content = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: highlight
            ? AppColors.orange.withValues(alpha: 0.08)
            : AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: highlight
              ? AppColors.orange.withValues(alpha: 0.35)
              : AppColors.stroke,
        ),
      ),
      child: Row(
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 12)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(14.5, weight: FontWeight.w700),
                ),
                if (subtitle != null && subtitle!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      subtitle!,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(
                        12.5,
                        color: AppColors.textDim,
                        height: 1.35,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 10),
            trailing!,
          ] else if (onTap != null)
            const Icon(Icons.chevron_right_rounded, color: AppColors.textFaint),
        ],
      ),
    );
    if (onTap == null) return content;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: content,
    );
  }
}

/// Setting row with a switch.
class SwitchTile extends StatelessWidget {
  const SwitchTile({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.icon,
    this.color = AppColors.orange,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final IconData? icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: value ? color.withValues(alpha: 0.3) : AppColors.stroke,
        ),
      ),
      child: Row(
        children: [
          if (icon != null) ...[
            IconOrb(icon: icon!, color: color, size: 38, filled: value),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.body(14.5, weight: FontWeight.w700)),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      subtitle!,
                      style: AppText.body(
                        12,
                        color: AppColors.textDim,
                        height: 1.35,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

/// Level + XP progress card, reused in profile, quests and achievements.
class LevelProgress extends StatelessWidget {
  const LevelProgress({
    super.key,
    required this.xp,
    this.title,
    this.compact = false,
  });

  final int xp;
  final String? title;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final info = levelInfo(xp);
    return Container(
      padding: EdgeInsets.all(compact ? 14 : 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF241A14), Color(0xFF17191F)],
        ),
        border: Border.all(color: AppColors.orange.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: compact ? 42 : 50,
                height: compact ? 42 : 50,
                decoration: const BoxDecoration(
                  gradient: AppColors.orangeGradient,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  '${info.level}',
                  style: AppText.display(
                    compact ? 17 : 20,
                    weight: FontWeight.w800,
                    letterSpacing: 0,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title ?? tr('Уровень {0}', [info.level]),
                      style: AppText.display(
                        compact ? 14 : 16,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tr('{0} XP всего · до следующего уровня {1} XP', [xp, info.forNext - info.inLevel]),
                      style: AppText.body(
                        12,
                        color: AppColors.textDim,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ProgressBar(value: info.progress, height: 8),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(
                tr('Ур. {0}', [info.level]),
                style: AppText.mono(
                  11,
                  color: AppColors.textDim,
                  weight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Text(
                '${info.inLevel} / ${info.forNext} XP',
                style: AppText.mono(
                  11,
                  color: AppColors.orange,
                  weight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Compact stat cell used inside cards.
class MiniStat extends StatelessWidget {
  const MiniStat({
    super.key,
    required this.value,
    required this.label,
    this.color = AppColors.text,
    this.align = CrossAxisAlignment.center,
  });
  final String value;
  final String label;
  final Color color;
  final CrossAxisAlignment align;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: align,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppText.display(
            16,
            weight: FontWeight.w700,
            color: color,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppText.body(
            11.5,
            color: AppColors.textDim,
            weight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

/// Status / info pill with an icon.
class StatusPill extends StatelessWidget {
  const StatusPill(
    this.label, {
    super.key,
    this.color = AppColors.green,
    this.icon,
  });
  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: AppText.body(
              11.5,
              weight: FontWeight.w800,
              color: color,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

/// Horizontal tag/chip picker used in filters and forms.
class ChoiceChipsRow extends StatelessWidget {
  const ChoiceChipsRow({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.multi = false,
    this.color = AppColors.orange,
    this.padding = const EdgeInsets.symmetric(horizontal: 16),
  });

  final List<String> options;
  final Set<String> selected;
  final ValueChanged<String> onSelected;
  final bool multi;
  final Color color;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: padding,
      child: Row(
        children: [
          for (final o in options)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TagPill(
                o,
                icon: multi && selected.contains(o)
                    ? Icons.check_rounded
                    : null,
                color: selected.contains(o) ? color : AppColors.textDim,
                filled: selected.contains(o),
                onTap: () => onSelected(o),
              ),
            ),
        ],
      ),
    );
  }
}

/// Formats "12.4 км" style labels with a sensible fallback.
String kmOrDash(double km) => km <= 0 ? '—' : formatKm(km);

/// Small labelled value row used for computed summaries.
class LabelValueRow extends StatelessWidget {
  const LabelValueRow({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
  });
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppText.body(
                13,
                color: AppColors.textDim,
                weight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            value,
            style: AppText.body(
              13.5,
              weight: FontWeight.w800,
              color: valueColor ?? AppColors.text,
            ),
          ),
        ],
      ),
    );
  }
}
