import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/utils/gamification.dart';
import '../../data/models.dart';
import '../../state/app_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/kit.dart';
import '../moderation/report_sheet.dart';

import '../../core/l10n/l10n.dart';
class UserProfileScreen extends ConsumerWidget {
  const UserProfileScreen({super.key, required this.riderId});
  final String riderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appControllerProvider);
    final ctrl = ref.read(appControllerProvider.notifier);
    final rider = state.riderById(riderId);
    if (rider == null) {
      return  AppPage(
        title: tr('Профиль райдера'),
        child: AppEmpty(
          icon: Icons.person_off_outlined,
          title: tr('Райдер не найден'),
          text: tr('Возможно, профиль был удалён или ссылка устарела.'),
        ),
      );
    }
    final me = state.me;
    final isMe = rider.isMe || rider.id == me.id;
    final info = levelInfo(rider.xp);
    final posts = state.posts.where((p) => p.authorId == rider.id).toList();

    return AppPage(
      title: tr('Профиль райдера'),
      subtitle: '@${rider.username} · ${rider.city}',
      actions: [
        if (!isMe)
          RoundIconButton(
            icon: Icons.flag_outlined,
            onTap: () => showReportSheet(
              context,
              targetType: 'rider',
              targetId: rider.id,
              targetLabel: rider.name,
            ),
          ),
      ],
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          // ------------------------------------------------------------- hero
          ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.card,
                border: Border.all(color: AppColors.stroke),
                borderRadius: BorderRadius.circular(28),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: 188,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CoverImage(asset: rider.coverAsset),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black.withValues(alpha: 0.08),
                                Colors.transparent,
                                AppColors.card.withValues(alpha: 0.97),
                              ],
                              stops: const [0.0, 0.38, 1.0],
                            ),
                          ),
                        ),
                        Positioned(
                          left: 12,
                          top: 12,
                          child: Row(
                            children: [
                              if (rider.online) ...[
                                 StatusPill(
                                  tr('В сети'),
                                  color: AppColors.green,
                                  icon: Icons.circle,
                                ),
                                const SizedBox(width: 6),
                              ],
                              if (rider.isFriend)
                                 StatusPill(
                                  tr('В друзьях'),
                                  color: AppColors.info,
                                  icon: Icons.handshake_outlined,
                                ),
                            ],
                          ),
                        ),
                        Positioned(
                          left: 14,
                          right: 14,
                          bottom: 12,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              RiderAvatar(
                                rider: rider,
                                size: 64,
                                showOnline: true,
                                ring: true,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      rider.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppText.display(
                                        20,
                                        weight: FontWeight.w800,
                                        letterSpacing: -0.4,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '@${rider.username}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppText.body(
                                        12.5,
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
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            TagPill(
                              rider.city,
                              icon: Icons.location_city_rounded,
                              color: AppColors.purple,
                            ),
                            if (rider.bike.isNotEmpty)
                              TagPill(
                                rider.bike,
                                icon: Icons.two_wheeler_rounded,
                                color: AppColors.orange,
                              ),
                            StatusPill(
                              tr('Ур. {0}', [info.level]),
                              color: AppColors.orange,
                              icon: Icons.workspace_premium_rounded,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          rider.bio.isEmpty
                              ? (isMe
                                    ? tr('Вы пока не рассказали о себе.')
                                    : tr('Райдер пока не рассказал о себе.'))
                              : rider.bio,
                          style: AppText.body(
                            13.5,
                            color: AppColors.text.withValues(alpha: 0.9),
                            height: 1.5,
                          ),
                        ),
                        if (rider.tags.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final t in rider.tags)
                                TagPill(
                                  t,
                                  color: AppColors.purple,
                                  icon: Icons.sell_outlined,
                                ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 14),
                        if (isMe)
                          PrimaryButton(
                            label: tr('Редактировать профиль'),
                            icon: Icons.edit_outlined,
                            height: 50,
                            onPressed: () => context.push('/profile/edit'),
                          )
                        else
                          Row(
                            children: [
                              Expanded(
                                child: PrimaryButton(
                                  label: rider.isFollowing
                                      ? tr('Вы подписаны')
                                      : tr('Подписаться'),
                                  icon: rider.isFollowing
                                      ? Icons.check_rounded
                                      : Icons.person_add_alt_1_rounded,
                                  gradient: rider.isFollowing
                                      ? null
                                      : AppColors.orangeGradient,
                                  height: 50,
                                  onPressed: () {
                                    final was = rider.isFollowing;
                                    ctrl.toggleFollow(rider.id);
                                    showSnack(
                                      context,
                                      was
                                          ? tr('Вы отписались от {0}', [rider.name])
                                          : tr('Вы подписались на {0}', [rider.name]),
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(width: 8),
                              GhostButton(
                                label: tr('Написать'),
                                icon: Icons.forum_outlined,
                                height: 50,
                                expand: false,
                                onPressed: () {
                                  final chat = ctrl.startDirectChat(rider.id);
                                  context.push('/chat/${chat.id}');
                                },
                              ),
                            ],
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
                  value: '${rider.followers}',
                  label: tr('Подписчиков'),
                  icon: Icons.people_outline_rounded,
                  accent: AppColors.orange,
                  compact: true,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatTile(
                  value: '${rider.following}',
                  label: tr('Подписки'),
                  icon: Icons.person_add_alt_1_outlined,
                  accent: AppColors.purple,
                  compact: true,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatTile(
                  value: '${rider.xp}',
                  label: tr('Опыт XP'),
                  icon: Icons.bolt_rounded,
                  accent: AppColors.green,
                  compact: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LevelProgress(
            xp: rider.xp,
            title: tr('Уровень {0} · {1}', [info.level, rider.name]),
            compact: true,
          ),
          if (isMe) ...[
            const SizedBox(height: 12),
             InfoBanner(
              icon: Icons.info_outline_rounded,
              color: AppColors.info,
              title: tr('Это вы'),
              text: tr('Так ваш профиль видят другие райдеры после подключения сервера. Сейчас данные хранятся только на устройстве.'),
            ),
          ],
          SectionHeader(
            title: isMe ? tr('Мои публикации') : tr('Публикации райдера'),
            icon: Icons.article_outlined,
            padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
          ),
          if (posts.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.stroke),
              ),
              child: Row(
                children: [
                  const IconOrb(
                    icon: Icons.notes_rounded,
                    color: AppColors.textDim,
                    size: 40,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      isMe
                          ? tr('Вы пока ничего не публиковали.')
                          : tr('{0} пока ничего не публикует.', [rider.name]),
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
          else
            for (final p in posts.take(3)) _RiderPostTile(post: p),
          const SizedBox(height: 12),
           InfoBanner(
            icon: Icons.shield_outlined,
            color: AppColors.green,
            title: tr('Уважение в сообществе'),
            text: tr('Если профиль или публикация нарушают правила, нажмите флажок. Жалоба сохранится на устройстве и будет передана модератору после подключения сервера. Экстренные ситуации — 112.'),
          ),
        ],
      ),
    );
  }
}

class _RiderPostTile extends StatelessWidget {
  const _RiderPostTile({required this.post});
  final Post post;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/post/${post.id}'),
      behavior: HitTestBehavior.opaque,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.stroke),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (post.imageAsset != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  width: 58,
                  height: 58,
                  child: CoverImage(asset: post.imageAsset),
                ),
              )
            else
              const IconOrb(
                icon: Icons.notes_rounded,
                color: AppColors.orange,
                size: 42,
              ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    post.text.trim().isEmpty
                        ? tr('Публикация без текста')
                        : post.text.trim(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(
                      13.5,
                      weight: FontWeight.w600,
                      height: 1.38,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text(
                        timeAgo(post.createdAt),
                        style: AppText.body(
                          11.5,
                          color: AppColors.textFaint,
                          weight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        Icons.favorite_rounded,
                        size: 13,
                        color: AppColors.orange,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        '${post.likes}',
                        style: AppText.body(
                          11.5,
                          color: AppColors.textDim,
                          weight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: AppColors.textFaint,
                      ),
                    ],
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
