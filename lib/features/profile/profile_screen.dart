import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../data/models.dart';
import '../../state/app_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/kit.dart';

import '../../core/l10n/l10n.dart';
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appControllerProvider);
    final me = state.me;
    final realTrips = state.trips;
    final realKm = realTrips.fold<double>(0, (a, t) => a + t.distanceKm);
    final myRoutes = state.routes.where((r) => r.isMine).length;
    final doneQuests = state.quests.where((q) => q.isDone).length;
    final unlocked = state.achievements.where((a) => a.unlocked).length;
    final openHelp = state.helpRequests.where((h) => !h.isResolved).length;
    final myPosts = state.posts.where((p) => p.authorId == me.id).toList();
    final s = state.settings;

    final hubItems = <_HubItem>[
      _HubItem(
        Icons.two_wheeler_rounded,
        AppColors.orange,
        'TWIND GARAGE',
        '${state.bikes.length} ${plural(state.bikes.length, tr('мотоцикл'), tr('мотоцикла'), tr('мотоциклов'))}',
        () => context.go('/garage'),
      ),
      _HubItem(
        Icons.flag_rounded,
        AppColors.purple,
        'TWIND QUEST',
        tr('{0} из {1} выполнено', [doneQuests, state.quests.length]),
        () => context.go('/quests'),
      ),
      _HubItem(
        Icons.workspace_premium_outlined,
        AppColors.warning,
        'TWIND PRO',
        tr('Не подключён · платных функций нет'),
        () => showSnack(
          context,
          tr('TWIND PRO не подключён: платные функции в сборке недоступны.'),
        ),
      ),
      _HubItem(
        Icons.military_tech_rounded,
        AppColors.green,
        tr('Достижения'),
        tr('{0} из {1} открыто', [unlocked, state.achievements.length]),
        () => context.push('/achievements'),
      ),
      _HubItem(
        Icons.route_rounded,
        AppColors.info,
        tr('Маршруты'),
        '$myRoutes ${plural(myRoutes, tr('свой маршрут'), tr('своих маршрута'), tr('своих маршрутов'))}',
        () => context.push('/routes'),
      ),
      _HubItem(
        Icons.insights_rounded,
        AppColors.warning,
        'TWIND RECAP',
        '${formatKm(realKm)} · ${realTrips.length} ${plural(realTrips.length, tr('поездка'), tr('поездки'), tr('поездок'))}',
        () => context.push('/stats'),
      ),
      _HubItem(
        Icons.volunteer_activism_rounded,
        AppColors.green,
        'TWIND SOS',
        openHelp > 0 ? tr('{0} открытых просьб', [openHelp]) : tr('Открытых просьб нет'),
        () => context.push('/help'),
      ),
      _HubItem(
        Icons.auto_awesome_rounded,
        AppColors.purple,
        'TWIND AI',
        tr('Помощник · план поездки'),
        () => context.push('/assistant'),
      ),
      _HubItem(
        Icons.forum_rounded,
        AppColors.orange,
        tr('Чаты'),
        state.unreadChats > 0
            ? tr('{0} непрочитанных', [state.unreadChats])
            : tr('Личные и группы'),
        () => context.push('/chats'),
      ),
      _HubItem(
        Icons.graphic_eq_rounded,
        AppColors.green,
        'TWIND VOICE',
        '${state.rooms.length} ${plural(state.rooms.length, tr('комната'), tr('комнаты'), tr('комнат'))}',
        () => context.go('/voice'),
      ),
      _HubItem(
        Icons.music_note_rounded,
        AppColors.info,
        'TWIND WAVE',
        tr('TWIND MUSIC · 3 трека для дороги'),
        () => context.go('/music'),
      ),
    ];

    return AppPage(
      title: 'TWIND PROFILE',
      subtitle: '@${me.username} · ${me.city}',
      showBack: false,
      actions: [
        RoundIconButton(
          icon: Icons.notifications_none_rounded,
          badge: state.unreadNotifications,
          onTap: () => context.push('/notifications'),
        ),
        RoundIconButton(
          icon: Icons.settings_outlined,
          onTap: () => context.push('/settings'),
        ),
      ],
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          // ------------------------------------------------------- hero card
          Container(
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.stroke),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
                  child: Row(
                    children: [
                      const Spacer(),
                      const StatusPill(
                        'TWIND',
                        color: AppColors.orange,
                        icon: Icons.bolt_rounded,
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          RiderAvatar(
                            rider: me,
                            size: 64,
                            showOnline: true,
                            ring: true,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  me.name,
                                  style: AppText.display(
                                    20,
                                    weight: FontWeight.w800,
                                    letterSpacing: -0.4,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '@${me.username}',
                                  style: AppText.body(
                                    13,
                                    color: AppColors.orange,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  children: [
                                    _MiniMeta(
                                      icon: Icons.location_city_rounded,
                                      text: me.city,
                                    ),
                                    if (me.bike.isNotEmpty)
                                      _MiniMeta(
                                        icon: Icons.two_wheeler_rounded,
                                        text: me.bike,
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (me.bio.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(
                          me.bio,
                          style: AppText.body(
                            13.5,
                            color: AppColors.text.withValues(alpha: 0.88),
                            height: 1.48,
                          ),
                        ),
                      ],
                      if (me.tags.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final t in me.tags)
                              TagPill(
                                t,
                                color: AppColors.purple,
                                icon: Icons.sell_outlined,
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: GhostButton(
                              label: tr('Редактировать профиль'),
                              icon: Icons.edit_outlined,
                              height: 46,
                              onPressed: () => context.push('/profile/edit'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          RoundIconButton(
                            icon: Icons.shield_outlined,
                            color: s.showOnMap
                                ? AppColors.warning
                                : AppColors.green,
                            onTap: () => context.push('/settings/privacy'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          LevelProgress(xp: me.xp, compact: true),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: StatTile(
                  value: '${me.followers}',
                  label: tr('Подписчиков'),
                  icon: Icons.people_outline_rounded,
                  accent: AppColors.orange,
                  compact: true,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatTile(
                  value: '${me.following}',
                  label: tr('Подписки'),
                  icon: Icons.person_add_alt_1_outlined,
                  accent: AppColors.purple,
                  compact: true,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatTile(
                  value: formatKm(realKm),
                  label: tr('Реальный пробег'),
                  icon: Icons.route_rounded,
                  accent: AppColors.green,
                  compact: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TileCard(
            leading: IconOrb(
              icon: s.showOnMap
                  ? Icons.location_on_rounded
                  : Icons.location_off_rounded,
              color: s.showOnMap ? AppColors.warning : AppColors.green,
              size: 40,
            ),
            title: tr('Приватность и геолокация'),
            subtitle: s.showOnMap
                ? tr('Вы показываетесь на карте · дом {0}', [s.hasHome ? tr('скрыт') : tr('не задан')])
                : tr('Геопозиция скрыта по умолчанию · дом не публикуется'),
            onTap: () => context.push('/settings/privacy'),
          ),
           SectionHeader(
            title: tr('Разделы TWIND'),
            icon: Icons.grid_view_rounded,
            padding: EdgeInsets.fromLTRB(4, 22, 4, 10),
          ),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            itemCount: hubItems.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 1.9,
            ),
            itemBuilder: (context, i) => _HubCard(item: hubItems[i]),
          ),
          SectionHeader(
            title: tr('Последние поездки'),
            icon: Icons.timeline_rounded,
            actionLabel: tr('Статистика'),
            onAction: () => context.push('/stats'),
            padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
          ),
          if (state.trips.isEmpty)
            _InlineEmpty(
              icon: Icons.route_outlined,
              text: tr('Поездок пока нет. Включите TWIND RIDE, чтобы записать первую реальную поездку и получить +20 XP.'),
              actionLabel: 'TWIND RIDE',
              onAction: () => context.go('/ride'),
            )
          else
            for (final trip in state.trips.take(3)) _TripMiniTile(trip: trip),
          SectionHeader(
            title: tr('Мои публикации'),
            icon: Icons.edit_note_rounded,
            actionLabel: tr('Лента'),
            onAction: () => context.go('/feed'),
            padding: const EdgeInsets.fromLTRB(4, 12, 4, 10),
          ),
          if (myPosts.isEmpty)
            _InlineEmpty(
              icon: Icons.notes_rounded,
              text: tr('Вы ещё ничего не публиковали. Расскажите о поездке, маршруте или находке на дороге — за пост +15 XP.'),
              actionLabel: tr('Создать пост'),
              onAction: () => context.push('/compose'),
            )
          else
            for (final p in myPosts.take(2)) _MyPostTile(post: p),
          const SizedBox(height: 8),
           InfoBanner(
            icon: Icons.lock_outline_rounded,
            color: AppColors.purple,
            title: tr('Локальный профиль'),
            text: tr('Профиль, статистика и настройки сохраняются в SQLite на этом устройстве. Синхронизация между устройствами появится после подключения Supabase.'),
          ),
        ],
      ),
    );
  }
}

class _MiniMeta extends StatelessWidget {
  const _MiniMeta({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: AppColors.textFaint),
        const SizedBox(width: 4),
        Text(
          text,
          style: AppText.body(
            12,
            color: AppColors.textDim,
            weight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _HubItem {
  _HubItem(this.icon, this.color, this.title, this.subtitle, this.onTap);
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
}

class _HubCard extends StatelessWidget {
  const _HubCard({required this.item});
  final _HubItem item;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: item.onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.stroke),
        ),
        child: Row(
          children: [
            IconOrb(icon: item.icon, color: item.color, size: 38),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(13.5, weight: FontWeight.w800),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(
                      11,
                      color: AppColors.textDim,
                      weight: FontWeight.w600,
                      height: 1.25,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TripMiniTile extends StatelessWidget {
  const _TripMiniTile({required this.trip});
  final Trip trip;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: TileCard(
        padding: const EdgeInsets.all(9),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            width: 56,
            height: 56,
            child: CoverImage(asset: trip.coverAsset),
          ),
        ),
        title: trip.title,
        subtitle:
            '${dayLabel(trip.startedAt)} · ${formatDuration(trip.durationSec)}',
        trailing: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              formatKm(trip.distanceKm),
              style: AppText.mono(
                12.5,
                weight: FontWeight.w700,
                color: AppColors.green,
              ),
            ),
          ],
        ),
        onTap: () => context.push('/trip/${trip.id}'),
      ),
    );
  }
}

class _MyPostTile extends StatelessWidget {
  const _MyPostTile({required this.post});
  final Post post;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: TileCard(
        leading: post.imageAsset != null
            ? ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: CoverImage(asset: post.imageAsset),
                ),
              )
            : const IconOrb(
                icon: Icons.notes_rounded,
                color: AppColors.orange,
                size: 40,
              ),
        title: clampString(
          post.text.trim().isEmpty ? tr('Публикация без текста') : post.text.trim(),
          64,
        ),
        subtitle:
            '${timeAgo(post.createdAt)} · ${post.likes} ${plural(post.likes, tr('лайк'), tr('лайка'), tr('лайков'))}',
        onTap: () => context.push('/post/${post.id}'),
      ),
    );
  }
}

class _InlineEmpty extends StatelessWidget {
  const _InlineEmpty({
    required this.icon,
    required this.text,
    required this.actionLabel,
    required this.onAction,
  });
  final IconData icon;
  final String text;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.stroke),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconOrb(icon: icon, color: AppColors.textDim, size: 38),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: AppText.body(
                12.5,
                color: AppColors.textDim,
                height: 1.42,
                weight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          TagPill(
            actionLabel,
            icon: Icons.arrow_forward_rounded,
            color: AppColors.orange,
            onTap: onAction,
          ),
        ],
      ),
    );
  }
}
