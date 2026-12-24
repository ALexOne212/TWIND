import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../data/models.dart';
import '../../state/app_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/post_card.dart';

class FeedScreen extends ConsumerStatefulWidget {
  const FeedScreen({super.key});

  @override
  ConsumerState<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends ConsumerState<FeedScreen> {
  int _filter = 0;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    final ctrl = ref.read(appControllerProvider.notifier);
    final me = state.me;
    final meets = state.meets.take(6).toList();

    final posts = state.posts.where((p) {
      if (_filter == 1) {
        if (p.authorId == me.id) return true;
        return state.riderById(p.authorId)?.isFollowing ?? false;
      }
      if (_filter == 2) return p.placeName.isNotEmpty;
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 120),
          children: [
            // ------------------------------------------------------ header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 14, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'TWIND HOME',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.display(
                            20,
                            weight: FontWeight.w800,
                            letterSpacing: 0.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          tr('Лента · Москва'),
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
                  ),
                  const SizedBox(width: 8),
                  RoundIconButton(
                    icon: Icons.chat_bubble_outline_rounded,
                    badge: state.unreadChats,
                    size: 38,
                    onTap: () => context.push('/chats'),
                  ),
                  const SizedBox(width: 8),
                  RoundIconButton(
                    icon: Icons.notifications_none_rounded,
                    badge: state.unreadNotifications,
                    size: 38,
                    onTap: () => context.push('/notifications'),
                  ),
                  const SizedBox(width: 8),
                  RoundIconButton(
                    icon: Icons.add_rounded,
                    size: 38,
                    color: Colors.white,
                    background: AppColors.orange,
                    onTap: () => context.push('/compose'),
                  ),
                ],
              ),
            ),

            // ----------------------------------------------- "Кто катает?"
            SectionHeader(
              title: context.t(tr('Кто катает?')),
              icon: Icons.bolt_rounded,
              actionLabel: tr('Все сборы'),
              onAction: () => context.go('/who-rides'),
              padding: const EdgeInsets.fromLTRB(20, 20, 16, 12),
            ),
            SizedBox(
              height: 172,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: meets.length + 1,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  if (index == meets.length) {
                    return _CreateMeetCard(
                      onTap: () => context.go('/who-rides'),
                    );
                  }
                  final m = meets[index];
                  return _MeetPreviewCard(
                    meet: m,
                    index: index,
                    onTap: () => context.go('/who-rides'),
                    onJoin: () {
                      final joined = ctrl.toggleMeetJoin(m.id);
                      if (!joined && !m.joinedIds.contains(state.me.id)) {
                        showSnack(context, tr('Свободных мест нет'));
                      }
                    },
                  );
                },
              ),
            ),

            // ------------------------------------------------------ filters
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
              child: SegmentedTabs(
                labels: [
                  context.t(tr('Для вас')),
                  context.t(tr('Подписки')),
                  context.t(tr('Рядом')),
                ],
                index: _filter,
                onChanged: (i) => setState(() => _filter = i),
              ),
            ),

            // -------------------------------------------------------- posts
            if (posts.isEmpty)
              AppEmpty(
                icon: Icons.dynamic_feed_rounded,
                title: _filter == 1
                    ? tr('Пока пусто')
                    : tr('Здесь пока нет публикаций'),
                text: _filter == 1
                    ? tr('Подпишитесь на райдеров — их записи появятся в этой ленте.')
                    : tr('Загляните в раздел «Кто катает?» или создайте первую публикацию.'),
                action: PrimaryButton(
                  label: tr('Новая публикация'),
                  icon: Icons.add_rounded,
                  expand: false,
                  onPressed: () => context.push('/compose'),
                ),
              )
            else
              for (final p in posts) PostCard(post: p),

            Padding(
              padding: const EdgeInsets.fromLTRB(28, 8, 28, 0),
              child: Text(
                tr('Здесь появляются публикации райдеров. Ваши записи и реакции сохраняются на устройстве.'),
                textAlign: TextAlign.center,
                style: AppText.body(
                  11.5,
                  color: AppColors.textFaint,
                  height: 1.45,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MeetPreviewCard extends StatelessWidget {
  const _MeetPreviewCard({
    required this.meet,
    required this.index,
    required this.onTap,
    required this.onJoin,
  });
  final Meet meet;
  final int index;
  final VoidCallback onTap;
  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context) {
    final state = ProviderScope.containerOf(context)
        .read(appControllerProvider);
    final host = state.riderById(meet.hostId);
    final joined = meet.joinedIds.contains(state.me.id);
    final isFull = meet.freeSeats <= 0 && !joined;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 252,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: joined
                ? AppColors.orange.withValues(alpha: 0.6)
                : AppColors.stroke,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: AppColors.card),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      RiderAvatar(rider: host, size: 24),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${host?.name ?? tr('Райдер')} · ${dayLabel(meet.startsAt)}, ${formatTime(meet.startsAt)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body(11.5, weight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    meet.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.display(13.5, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_rounded,
                        size: 13,
                        color: AppColors.orange,
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          meet.placeName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body(
                            11.5,
                            color: AppColors.textDim,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          joined
                              ? tr('Вы в сборе')
                              : (isFull
                                    ? tr('Мест нет')
                                    : tr('Свободно мест: {0}', [meet.freeSeats])),
                          style: AppText.body(
                            11,
                            color: joined ? AppColors.green : AppColors.textDim,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: isFull ? null : onJoin,
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: joined
                                ? AppColors.green.withValues(alpha: 0.2)
                                : (isFull
                                      ? AppColors.cardHi2
                                      : AppColors.orange),
                            borderRadius: BorderRadius.circular(999),
                            border: joined
                                ? Border.all(
                                    color: AppColors.green.withValues(
                                      alpha: 0.6,
                                    ),
                                  )
                                : null,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                joined
                                    ? Icons.check_rounded
                                    : Icons.add_rounded,
                                size: 13,
                                color: joined
                                    ? AppColors.green
                                    : (isFull
                                          ? AppColors.textFaint
                                          : Colors.white),
                              ),
                              const SizedBox(width: 2),
                              Text(
                                joined ? tr('В деле') : tr('Я с вами'),
                                style: AppText.body(
                                  11.5,
                                  weight: FontWeight.w800,
                                  color: joined
                                      ? AppColors.green
                                      : (isFull
                                            ? AppColors.textFaint
                                            : Colors.white),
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
          ],
        ),
      ),
    );
  }
}

class _CreateMeetCard extends StatelessWidget {
  const _CreateMeetCard({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 120,
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.stroke),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.orange.withValues(alpha: 0.14),
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.orange.withValues(alpha: 0.4),
                ),
              ),
              child: const Icon(Icons.add_rounded, color: AppColors.orange),
            ),
            const SizedBox(height: 10),
            Text(
              tr('Создать\nсбор'),
              textAlign: TextAlign.center,
              style: AppText.body(12.5, weight: FontWeight.w700, height: 1.3),
            ),
          ],
        ),
      ),
    );
  }
}
