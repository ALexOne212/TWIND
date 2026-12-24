import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../data/models.dart';
import '../../state/app_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/icons.dart';
import '../../widgets/kit.dart';

import '../../core/l10n/l10n.dart';
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    final ctrl = ref.read(appControllerProvider.notifier);
    final all = state.notifications;
    final unread = all.where((n) => !n.read).length;
    final items =
        (_tab == 1
              ? all.where((n) => !n.read).toList()
              : List<AppNotification>.from(all))
          ..sort((a, b) => b.time.compareTo(a.time));

    return AppPage(
      title: tr('Уведомления'),
      subtitle: unread == 0
          ? tr('Всё прочитано')
          : '$unread ${plural(unread, tr('непрочитанное'), tr('непрочитанных'), tr('непрочитанных'))}',
      actions: [
        RoundIconButton(
          icon: Icons.done_all_rounded,
          color: unread > 0 ? AppColors.orange : AppColors.textFaint,
          onTap: unread == 0
              ? null
              : () {
                  ctrl.markAllNotificationsRead();
                  showSnack(context, tr('Все уведомления прочитаны'));
                },
        ),
      ],
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          if (!state.settings.pushEnabled) ...[
             InfoBanner(
              icon: Icons.notifications_off_outlined,
              color: AppColors.warning,
              title: tr('Push-уведомления выключены'),
              text: tr('Вы отключили push в настройках. Уведомления всё ещё появляются внутри приложения в этом списке.'),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TagPill(
                tr('Открыть настройки'),
                icon: Icons.settings_outlined,
                color: AppColors.orange,
                onTap: () => context.push('/settings'),
              ),
            ),
            const SizedBox(height: 12),
          ],
          Row(
            children: [
              Expanded(
                child: StatTile(
                  value: '$unread',
                  label: tr('Непрочитанных'),
                  icon: Icons.mark_email_unread_outlined,
                  accent: AppColors.orange,
                  compact: true,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatTile(
                  value: '${all.length}',
                  label: tr('Всего уведомлений'),
                  icon: Icons.notifications_none_rounded,
                  accent: AppColors.info,
                  compact: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SegmentedTabs(
            labels: [tr('Все'), tr('Непрочитанные')],
            index: _tab,
            onChanged: (i) => setState(() => _tab = i),
          ),
          const SizedBox(height: 12),
          if (items.isEmpty)
            AppEmpty(
              icon: _tab == 1
                  ? Icons.mark_email_read_outlined
                  : Icons.notifications_none_rounded,
              title: _tab == 1
                  ? tr('Нет непрочитанных уведомлений')
                  : tr('Уведомлений пока нет'),
              text: tr('Здесь появляются события приложения: награды, поездки, напоминания о ТО, клубы и помощь. Системные push подключатся вместе с сервером.'),
            )
          else
            for (final n in items) _NotificationCard(item: n),
          const SizedBox(height: 8),
           InfoBanner(
            icon: Icons.notifications_active_outlined,
            color: AppColors.info,
            title: tr('Как работают уведомления'),
            text: tr('Сейчас TWIND создаёт уведомления внутри приложения и хранит их на устройстве. Системные push-уведомления (FCM / APNs) появятся после подключения сервера и Firebase; обещаний о доставке в фоне до этого нет.'),
          ),
        ],
      ),
    );
  }
}

class _NotificationCard extends ConsumerWidget {
  const _NotificationCard({required this.item});
  final AppNotification item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ctrl = ref.read(appControllerProvider.notifier);
    final color = notificationColor(item.kind);
    return GestureDetector(
      onTap: () {
        if (!item.read) {
          ctrl.markNotificationRead(item.id);
        }
      },
      behavior: HitTestBehavior.opaque,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: item.read ? AppColors.card : AppColors.cardHi,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: item.read ? AppColors.stroke : color.withValues(alpha: 0.4),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconOrb(
              icon: notificationIcon(item.kind),
              color: color,
              size: 42,
              filled: !item.read,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          item.title,
                          style: AppText.body(
                            14,
                            weight: FontWeight.w800,
                            color: item.read
                                ? AppColors.text.withValues(alpha: 0.86)
                                : AppColors.text,
                          ),
                        ),
                      ),
                      if (!item.read) ...[
                        const SizedBox(width: 6),
                        Container(
                          width: 8,
                          height: 8,
                          margin: const EdgeInsets.only(top: 5),
                          decoration: const BoxDecoration(
                            color: AppColors.orange,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.body,
                    style: AppText.body(
                      12.5,
                      color: AppColors.textDim,
                      height: 1.42,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              timeAgo(item.time),
                              style: AppText.body(
                                11.5,
                                color: AppColors.textFaint,
                                weight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!item.read) ...[
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            tr('Отметить прочитанным'),
                            textAlign: TextAlign.right,
                            style: AppText.body(
                              11.5,
                              color: color,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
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
