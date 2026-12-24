import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/utils/geo.dart';
import '../../core/utils/gamification.dart';
import '../../state/app_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/icons.dart';
import '../../widgets/kit.dart';
import '../../widgets/ride_map.dart';
import '../moderation/report_sheet.dart';
import 'help_screen.dart';

import '../../core/l10n/l10n.dart';
class HelpDetailScreen extends ConsumerWidget {
  const HelpDetailScreen({super.key, required this.helpId});
  final String helpId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appControllerProvider);
    final ctrl = ref.read(appControllerProvider.notifier);
    final item = state.helpRequests.where((h) => h.id == helpId).firstOrNull;
    if (item == null) {
      return  AppPage(
        title: tr('Просьба о помощи'),
        child: AppEmpty(
          icon: Icons.volunteer_activism_outlined,
          title: tr('Просьба не найдена'),
          text: tr('Возможно, она была удалена.'),
        ),
      );
    }
    final me = state.me;
    final author = state.riderById(item.authorId);
    final isMine = item.authorId == me.id;
    final color = helpStatusColor(item.status);
    final distanceKm = haversineKm(me.pos, item.pos);
    final helpChat =
        state.chats.where((c) => c.id == 'chat_help').firstOrNull ??
        state.chats.where((c) => c.isGroup).firstOrNull;

    return AppPage(
      title: tr('Просьба о помощи'),
      subtitle: tr('Просьба · {0}', [timeAgo(item.createdAt)]),
      actions: [
        if (!isMine)
          RoundIconButton(
            icon: Icons.flag_outlined,
            onTap: () => showReportSheet(
              context,
              targetType: 'help',
              targetId: item.id,
              targetLabel: item.title,
            ),
          ),
      ],
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          const EmergencyBanner(),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(
                color: item.isResolved
                    ? AppColors.stroke
                    : color.withValues(alpha: 0.35),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconOrb(
                      icon: helpCategoryIcon(item.category),
                      color: color,
                      size: 46,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          StatusPill(
                            helpStatusLabel(item.status),
                            color: color,
                            icon: item.isResolved
                                ? Icons.check_circle_rounded
                                : Icons.campaign_rounded,
                          ),
                          StatusPill(
                            helpCategoryLabel(item.category),
                            color: AppColors.textDim,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  item.title,
                  style: AppText.display(
                    20,
                    weight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  item.description,
                  style: AppText.body(
                    14,
                    color: AppColors.text.withValues(alpha: 0.9),
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    RiderAvatar(
                      rider: author,
                      size: 40,
                      onTap: author == null
                          ? null
                          : () => context.push('/user/${author.id}'),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isMine
                                ? tr('{0} (вы)', [me.name])
                                : (author?.name ?? tr('Райдер')),
                            style: AppText.body(14, weight: FontWeight.w800),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            '${isMine ? tr('автор просьбы') : tr('райдер')} · ${formatDate(item.createdAt)}, ${formatTime(item.createdAt)}',
                            style: AppText.body(
                              12,
                              color: AppColors.textDim,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!isMine && author != null)
                      TagPill(
                        tr('Профиль'),
                        icon: Icons.person_outline_rounded,
                        color: AppColors.purple,
                        onTap: () => context.push('/user/${author.id}'),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: Container(
              height: 210,
              decoration: BoxDecoration(
                color: AppColors.card,
                border: Border.all(color: AppColors.stroke),
                borderRadius: BorderRadius.circular(26),
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: RideMap(
                      bounds: GeoBounds.fromPoints([item.pos], pad: 1.4),
                      fitAll: true,
                      interactive: false,
                      markers: [
                        RideMarker(
                          id: 'help',
                          position: item.pos,
                          child: MapPin(
                            icon: helpCategoryIcon(item.category),
                            color: color,
                            size: 46,
                            selected: true,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 12,
                    bottom: 12,
                    child: StatusPill(
                      tr('{0} · {1} от вас', [item.placeName, formatKm(distanceKm)]),
                      color: AppColors.orange,
                      icon: Icons.location_on_rounded,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: StatTile(
                  value: '${item.responders}',
                  label: tr('Райдеров откликнулось'),
                  icon: Icons.volunteer_activism_rounded,
                  accent: AppColors.green,
                  compact: true,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatTile(
                  value: formatKm(distanceKm),
                  label: tr('От вас по прямой'),
                  icon: Icons.near_me_rounded,
                  accent: AppColors.orange,
                  compact: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: InfoBanner(
                icon: Icons.cloud_off_rounded,
                color: AppColors.info,
                title: item.isResolved
                    ? tr('Просьба решена')
                    : tr('Просьба сохранена на устройстве'),
                text: item.isResolved
                    ? tr('Вы отметили просьбу решённой. Другие райдеры увидят этот статус после подключения сервера.')
                    : tr('Другие райдеры пока не оповещены: сервер не подключён. Отклики на этой сборке остаются локальными.'),
              ),
            ),
          if (item.isResolved)
             InfoBanner(
              icon: Icons.verified_rounded,
              color: AppColors.green,
              title: tr('Вопрос закрыт'),
              text: tr('Просьба помечена как решённая. Спасибо всем, кто помог советом или делом.'),
            )
          else if (isMine) ...[
            PrimaryButton(
              label: tr('Отметить решённой'),
              icon: Icons.task_alt_rounded,
              gradient: AppColors.greenGradient,
              textColor: AppColors.bg,
              onPressed: () {
                ctrl.resolveHelp(item.id);
                showSnack(context, tr('Просьба отмечена решённой'));
              },
            ),
            const SizedBox(height: 10),
            GhostButton(
              label: tr('Отменить статус'),
              icon: Icons.rotate_left_rounded,
              onPressed: () {
                ctrl.resolveHelp(item.id);
                showSnack(context, tr('Просьба снова открыта'));
              },
            ),
          ] else ...[
            PrimaryButton(
              label: item.respondedByMe
                  ? tr('Вы откликнулись · отменить отклик')
                  : tr('Я помогу · +{0} XP', [Xp.helpRespond]),
              icon: Icons.volunteer_activism_rounded,
              gradient: item.respondedByMe ? null : AppColors.orangeGradient,
              onPressed: () {
                final was = item.respondedByMe;
                ctrl.toggleHelpResponse(item.id);
                showSnack(
                  context,
                  was
                      ? tr('Отклик отменён')
                      : tr('Отклик сохранён на устройстве · +{0} XP', [Xp.helpRespond]),
                );
              },
            ),
            if (item.respondedByMe) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.stroke),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.volunteer_activism_rounded,
                      size: 18,
                      color: AppColors.green,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        tr('Отклик не отправляет автоматических сообщений. Напишите райдеру в чат взаимопомощи, если хотите договориться.'),
                        style: AppText.body(
                          12.5,
                          color: AppColors.textDim,
                          height: 1.4,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
          if (helpChat != null) ...[
            const SizedBox(height: 10),
            GhostButton(
              label: tr('Чат взаимопомощи'),
              icon: Icons.forum_outlined,
              onPressed: () => context.push('/chat/${helpChat.id}'),
            ),
          ],
          const SizedBox(height: 14),
          Text(
            tr('Договариваясь о помощи, не передавайте незнакомцам лишние личные данные и не называйте точный домашний адрес. Встречайтесь в людных местах.'),
            textAlign: TextAlign.center,
            style: AppText.body(11.5, color: AppColors.textFaint, height: 1.4),
          ),
        ],
      ),
    );
  }
}
