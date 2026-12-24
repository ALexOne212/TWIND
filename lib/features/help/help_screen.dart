import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/utils/gamification.dart';
import '../../data/models.dart';
import '../../state/app_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/icons.dart';
import '../../widgets/kit.dart';

import '../../core/l10n/l10n.dart';
class HelpScreen extends ConsumerStatefulWidget {
  const HelpScreen({super.key});

  @override
  ConsumerState<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends ConsumerState<HelpScreen> {
  int _filter = 0;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    final me = state.me;
    final items =
        state.helpRequests.where((h) {
          if (_filter == 1) return !h.isResolved;
          if (_filter == 2) return h.isResolved;
          return true;
        }).toList()..sort((a, b) {
          if (a.isResolved != b.isResolved) return a.isResolved ? 1 : -1;
          return b.createdAt.compareTo(a.createdAt);
        });
    final open = state.helpRequests.where((h) => !h.isResolved).length;
    final mine = state.helpRequests.where((h) => h.authorId == me.id).length;

    return AppPage(
      title: 'TWIND SOS',
      subtitle: tr('Взаимовыручка на дороге · не экстренная служба'),
      actions: [
        RoundIconButton(
          icon: Icons.add_rounded,
          color: Colors.white,
          background: AppColors.orange,
          onTap: () => context.push('/help/new'),
        ),
      ],
      child: ListView(
        padding: const EdgeInsets.fromLTRB(0, 4, 0, 28),
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: EmergencyBanner(),
          ),
           Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: InfoBanner(
              icon: Icons.cloud_off_rounded,
              color: AppColors.purple,
              title: tr('Просьбы пока локальные'),
              text: tr('Сервер не подключён: ваши просьбы и отклики сохраняются на устройстве и пока никого не оповещают.'),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: StatTile(
                    value: '$open',
                    label: tr('Открытых просьб'),
                    icon: Icons.support_agent_rounded,
                    accent: AppColors.orange,
                    compact: true,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: StatTile(
                    value: '$mine',
                    label: tr('Ваших просьб'),
                    icon: Icons.campaign_outlined,
                    accent: AppColors.info,
                    compact: true,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedTabs(
              labels: [tr('Все'), tr('Открытые'), tr('Решённые')],
              index: _filter,
              onChanged: (i) => setState(() => _filter = i),
            ),
          ),
          const SizedBox(height: 12),
          if (items.isEmpty)
            AppEmpty(
              icon: Icons.volunteer_activism_outlined,
              title: _filter == 2
                  ? tr('Решённых просьб пока нет')
                  : tr('Открытых просьб нет'),
              text:
                  tr('Если нужна помощь с мотоциклом или компанией на дороге — создайте просьбу. За отклик на чужую просьбу +{0} XP.', [Xp.helpRespond]),
              action: PrimaryButton(
                label: tr('Попросить помощь'),
                icon: Icons.campaign_rounded,
                expand: false,
                onPressed: () => context.push('/help/new'),
              ),
            )
          else
            for (final h in items) _HelpCard(item: h),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 6, 24, 0),
            child: Text(
              tr('TWIND — не служба спасения. Сообщения о помощи не заменяют звонок в экстренные службы и не отправляются автоматически.'),
              textAlign: TextAlign.center,
              style: AppText.body(
                11.5,
                color: AppColors.textFaint,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Permanent emergency notice: never pretend to dispatch emergency services.
class EmergencyBanner extends StatelessWidget {
  const EmergencyBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.45)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: AppColors.danger,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.emergency_rounded,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('Это не экстренная служба'),
                  style: AppText.body(
                    14,
                    weight: FontWeight.w800,
                    color: AppColors.danger,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  tr('Если случилась авария, травма, пожар или преступление — звоните 112. TWIND не вызывает спасателей, не передаёт вашу геолокацию и не отправляет автоматических оповещений.'),
                  style: AppText.body(
                    12.5,
                    color: AppColors.text.withValues(alpha: 0.9),
                    height: 1.42,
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

class _HelpCard extends ConsumerWidget {
  const _HelpCard({required this.item});
  final HelpRequest item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appControllerProvider);
    final ctrl = ref.read(appControllerProvider.notifier);
    final author = state.riderById(item.authorId);
    final isMine = item.authorId == state.me.id;
    final color = helpStatusColor(item.status);

    return GestureDetector(
      onTap: () => context.push('/help/${item.id}'),
      behavior: HitTestBehavior.opaque,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(
            color: item.respondedByMe
                ? AppColors.green.withValues(alpha: 0.4)
                : (item.isResolved
                      ? AppColors.stroke
                      : color.withValues(alpha: 0.3)),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconOrb(
                  icon: helpCategoryIcon(item.category),
                  color: color,
                  size: 44,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          StatusPill(
                            helpStatusLabel(item.status),
                            color: color,
                            icon: item.isResolved
                                ? Icons.check_circle_rounded
                                : Icons.campaign_rounded,
                          ),
                          const SizedBox(width: 6),
                          StatusPill(
                            helpCategoryLabel(item.category),
                            color: AppColors.textDim,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        item.title,
                        style: AppText.body(
                          15,
                          weight: FontWeight.w800,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              item.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppText.body(13, color: AppColors.textDim, height: 1.42),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                RiderAvatar(rider: author, size: 26),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    '${isMine ? tr('Вы') : (author?.name ?? tr('Райдер'))} · ${item.placeName} · ${timeAgo(item.createdAt)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(
                      12,
                      color: AppColors.textDim,
                      weight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  Icons.volunteer_activism_rounded,
                  size: 15,
                  color: item.respondedByMe
                      ? AppColors.green
                      : AppColors.textDim,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    item.respondedByMe
                        ? tr('Вы откликнулись')
                        : (item.responders > 0
                              ? tr('Откликнулись: {0}', [item.responders])
                              : tr('Пока никто не откликнулся')),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(
                      12,
                      weight: FontWeight.w700,
                      color: item.respondedByMe
                          ? AppColors.green
                          : AppColors.textDim,
                    ),
                  ),
                ),
                if (item.isResolved)
                   StatusPill(
                    tr('Решено'),
                    color: AppColors.green,
                    icon: Icons.verified_rounded,
                  )
                else if (isMine)
                  GestureDetector(
                    onTap: () {
                      ctrl.resolveHelp(item.id);
                      showSnack(context, tr('Просьба отмечена решённой'));
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.green.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: AppColors.green.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        tr('Решено'),
                        style: AppText.body(
                          12,
                          weight: FontWeight.w800,
                          color: AppColors.green,
                        ),
                      ),
                    ),
                  )
                else
                  GestureDetector(
                    onTap: () {
                      final was = item.respondedByMe;
                      ctrl.toggleHelpResponse(item.id);
                      showSnack(
                        context,
                        was
                            ? tr('Отклик отменён')
                            : tr('Вы откликнулись · +{0} XP. Свяжитесь с райдером в чате.', [Xp.helpRespond]),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        gradient: item.respondedByMe
                            ? null
                            : AppColors.orangeGradient,
                        color: item.respondedByMe ? AppColors.cardHi2 : null,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        item.respondedByMe ? tr('Вы поможете') : tr('Я помогу'),
                        style: AppText.body(
                          12.5,
                          weight: FontWeight.w800,
                          color: item.respondedByMe
                              ? AppColors.green
                              : Colors.white,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
