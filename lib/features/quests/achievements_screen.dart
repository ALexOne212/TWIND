import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/gamification.dart';
import '../../data/models.dart';
import '../../state/app_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/icons.dart';
import '../../widgets/kit.dart';

import '../../core/l10n/l10n.dart';
class AchievementsScreen extends ConsumerWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appControllerProvider);
    final achievements = state.achievements;
    final unlocked = achievements.where((a) => a.unlocked).length;
    final totalXp = achievements
        .where((a) => a.unlocked)
        .fold<int>(0, (a, e) => a + e.xp);
    final info = levelInfo(state.me.xp);

    return AppPage(
      title: tr('Достижения'),
      subtitle: tr('Уровень {0} · {1} XP', [info.level, state.me.xp]),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          LevelProgress(
            xp: state.me.xp,
            title: tr('Уровень {0} · {1}', [info.level, state.me.name]),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: StatTile(
                  value: tr('{0} из {1}', [unlocked, achievements.length]),
                  label: tr('Достижений открыто'),
                  icon: Icons.emoji_events_rounded,
                  accent: AppColors.orange,
                  compact: true,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatTile(
                  value: '$totalXp XP',
                  label: tr('Бонус за достижения'),
                  icon: Icons.bolt_rounded,
                  accent: AppColors.purple,
                  compact: true,
                ),
              ),
            ],
          ),
           SectionHeader(
            title: tr('Коллекция'),
            icon: Icons.military_tech_outlined,
            padding: EdgeInsets.fromLTRB(4, 22, 4, 10),
          ),
          for (final a in achievements) _AchievementTile(achievement: a),
          const SizedBox(height: 8),
           InfoBanner(
            icon: Icons.safety_check_rounded,
            color: AppColors.green,
            title: tr('Как растёт уровень'),
            text: tr('Опыт даётся за публикации, комментарии, свои маршруты, поездки в TWIND RIDE, заботу о мотоцикле, клубы, сборы и взаимопомощь. Скорость не влияет на уровень.'),
          ),
        ],
      ),
    );
  }
}

class _AchievementTile extends StatelessWidget {
  const _AchievementTile({required this.achievement});
  final Achievement achievement;

  @override
  Widget build(BuildContext context) {
    final unlocked = achievement.unlocked;
    final progress = achievement.progress;
    final target = achievement.target;
    final color = unlocked ? AppColors.orange : AppColors.textDim;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: unlocked
              ? AppColors.orange.withValues(alpha: 0.42)
              : AppColors.stroke,
        ),
        gradient: unlocked
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF221912), Color(0xFF17191F)],
              )
            : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconOrb(
            icon: achievementIcon(achievement.iconKey),
            color: color,
            size: 48,
            filled: unlocked,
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
                        achievement.title,
                        style: AppText.body(
                          14.5,
                          weight: FontWeight.w800,
                          color: unlocked
                              ? AppColors.text
                              : AppColors.text.withValues(alpha: 0.8),
                        ),
                      ),
                    ),
                    if (unlocked)
                      const Icon(
                        Icons.verified_rounded,
                        size: 19,
                        color: AppColors.orange,
                      )
                    else
                      StatusPill(
                        '+${achievement.xp} XP',
                        color: AppColors.textDim,
                        icon: Icons.bolt_rounded,
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  achievement.description,
                  style: AppText.body(
                    12.5,
                    color: AppColors.textDim,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: ProgressBar(
                        value: target <= 0 ? 0 : progress / target,
                        color: unlocked ? AppColors.orange : AppColors.purple,
                        height: 5,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '$progress / $target',
                      style: AppText.mono(
                        11.5,
                        weight: FontWeight.w700,
                        color: unlocked ? AppColors.orange : AppColors.textDim,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
