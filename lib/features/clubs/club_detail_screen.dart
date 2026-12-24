import 'package:collection/collection.dart';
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
class ClubDetailScreen extends ConsumerWidget {
  const ClubDetailScreen({super.key, required this.clubId});
  final String clubId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appControllerProvider);
    final ctrl = ref.read(appControllerProvider.notifier);
    final club = state.clubs.where((c) => c.id == clubId).firstOrNull;
    if (club == null) {
      return  AppPage(
        title: tr('Клуб'),
        child: AppEmpty(
          icon: Icons.groups_2_outlined,
          title: tr('Клуб не найден'),
          text: tr('Возможно, он был удалён.'),
        ),
      );
    }
    final chat = club.chatId == null
        ? null
        : state.chats.where((c) => c.id == club.chatId).firstOrNull;
    final rooms = state.rooms.where((r) => r.clubId == club.id).toList();
    final meets = state.meets.where((m) => m.clubId == club.id).toList();
    final members =
        chat?.memberIds.map(state.riderById).whereType<Rider>().toList() ??
        const <Rider>[];

    return AppPage(
      title: tr('Клуб'),
      subtitle: club.city,
      actions: [
        RoundIconButton(
          icon: Icons.flag_outlined,
          onTap: () => showReportSheet(
            context,
            targetType: 'club',
            targetId: club.id,
            targetLabel: club.name,
          ),
        ),
      ],
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: SizedBox(
              height: 210,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CoverImage(asset: club.coverAsset),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.08),
                          Colors.transparent,
                          AppColors.bg.withValues(alpha: 0.92),
                        ],
                        stops: const [0.0, 0.4, 1.0],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 14,
                    top: 14,
                    child: Row(
                      children: [
                        if (club.joined)
                           StatusPill(
                            tr('Вы в клубе'),
                            color: AppColors.green,
                            icon: Icons.check_circle_rounded,
                          ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 14,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          club.name,
                          style: AppText.display(
                            24,
                            weight: FontWeight.w800,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          tr('{0} участников · {1}{2}', [club.members, club.city, club.foundedLabel.isEmpty ? '' : ' · ${club.foundedLabel}']),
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
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final t in club.tags)
                TagPill(t, color: AppColors.purple, icon: Icons.sell_outlined),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            club.description,
            style: AppText.body(
              14,
              color: AppColors.text.withValues(alpha: 0.9),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 16),
          if (members.isNotEmpty) ...[
            Row(
              children: [
                SizedBox(
                  height: 36,
                  width: (members.length.clamp(1, 6) * 26 + 10).toDouble(),
                  child: Stack(
                    children: [
                      for (var i = 0; i < members.length.clamp(0, 6); i++)
                        Positioned(
                          left: i * 22.0,
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.bg, width: 2),
                            ),
                            child: RiderAvatar(rider: members[i], size: 34),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    chat != null
                        ? tr('Участники чата клуба · {0}', [chat.memberIds.length])
                        : tr('Участники появятся после подключения сервера'),
                    style: AppText.body(
                      12,
                      color: AppColors.textDim,
                      weight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
          ],
          PrimaryButton(
            label: club.joined
                ? tr('Вы в клубе · выйти')
                : tr('Вступить в клуб · +{0} XP', [Xp.clubJoin]),
            icon: club.joined
                ? Icons.check_circle_rounded
                : Icons.groups_2_rounded,
            gradient: club.joined ? null : AppColors.orangeGradient,
            onPressed: () {
              final was = club.joined;
              ctrl.toggleClubJoin(club.id);
              showSnack(
                context,
                was
                    ? tr('Вы вышли из клуба «{0}»', [club.name])
                    : tr('Добро пожаловать в «{0}» · +{1} XP', [club.name, Xp.clubJoin]),
              );
            },
          ),
          if (club.joined) ...[
            const SizedBox(height: 8),
            Center(
              child: Text(
                tr('Клуб создан вами и сохранён на устройстве. Приглашения другим райдерам появятся после подключения сервера.'),
                textAlign: TextAlign.center,
                style: AppText.body(
                  11.5,
                  color: AppColors.textFaint,
                  height: 1.4,
                ),
              ),
            ),
          ],
           SectionHeader(
            title: tr('Чат клуба'),
            icon: Icons.forum_outlined,
            padding: EdgeInsets.fromLTRB(4, 22, 4, 10),
          ),
          if (chat != null)
            TileCard(
              leading: const IconOrb(
                icon: Icons.forum_rounded,
                color: AppColors.orange,
              ),
              title: chat.title,
              subtitle:
                  tr('{0} сообщений · {1}', [chat.messages.length, chat.lastMessage?.text ?? tr('пока тихо')]),
              trailing: chat.unread > 0
                  ? StatusPill(tr('{0} новых', [chat.unread]), color: AppColors.orange)
                  : const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.textFaint,
                    ),
              onTap: () => context.push('/chat/${chat.id}'),
            )
          else
             InfoBanner(
              icon: Icons.forum_outlined,
              color: AppColors.textDim,
              text: tr('У этого клуба пока нет чата. Он появится, когда клуб будет создан на сервере.'),
            ),
           SectionHeader(
            title: tr('Голосовые комнаты клуба'),
            icon: Icons.graphic_eq_rounded,
            padding: EdgeInsets.fromLTRB(4, 22, 4, 10),
          ),
          if (rooms.isEmpty)
             InfoBanner(
              icon: Icons.graphic_eq_rounded,
              color: AppColors.purple,
              text: tr('У клуба пока нет голосовых комнат. Создайте первую комнату — она появится в этом списке.'),
            )
          else
            for (final r in rooms)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: TileCard(
                  leading: IconOrb(
                    icon: Icons.graphic_eq_rounded,
                    color: AppColors.purple,
                  ),
                  title: r.title,
                  subtitle:
                      tr('{0} слушателей · {1}', [r.listeners, r.isLive ? tr('в эфире') : tr('не в эфире')]),
                  onTap: () => context.push('/voice/${r.id}'),
                ),
              ),
          if (rooms.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: GhostButton(
                label: tr('Все голосовые комнаты'),
                icon: Icons.graphic_eq_rounded,
                onPressed: () => context.push('/voice'),
              ),
            ),
           SectionHeader(
            title: tr('Сборы клуба'),
            icon: Icons.flag_rounded,
            padding: EdgeInsets.fromLTRB(4, 22, 4, 10),
          ),
          if (meets.isEmpty)
             InfoBanner(
              icon: Icons.flag_outlined,
              color: AppColors.orange,
              text: tr('Клуб пока не проводит сборов. Загляните в раздел «Кто катает?» — там можно создать свой.'),
            )
          else
            for (final m in meets) _ClubMeetTile(meetId: m.id),
          if (meets.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: GhostButton(
                label: tr('Кто катает?'),
                icon: Icons.bolt_rounded,
                onPressed: () => context.push('/who-rides'),
              ),
            ),
        ],
      ),
    );
  }
}

class _ClubMeetTile extends ConsumerWidget {
  const _ClubMeetTile({required this.meetId});
  final String meetId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appControllerProvider);
    final ctrl = ref.read(appControllerProvider.notifier);
    final m = state.meets.where((e) => e.id == meetId).firstOrNull;
    if (m == null) return const SizedBox.shrink();
    final joined = m.joinedIds.contains(state.me.id);
    final full = m.freeSeats <= 0 && !joined;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: TileCard(
        leading: IconOrb(icon: Icons.flag_rounded, color: AppColors.orange),
        title: m.title,
        subtitle:
            '${dayLabel(m.startsAt)}, ${formatTime(m.startsAt)} · ${m.placeName} · ${joined ? tr('вы в деле') : (full ? tr('мест нет') : tr('свободно {0}', [m.freeSeats]))}',
        trailing: GestureDetector(
          onTap: full
              ? null
              : () {
                  final was = joined;
                  final ok = ctrl.toggleMeetJoin(m.id);
                  if (!was && ok) {
                    showSnack(
                      context,
                      tr('Вы в сборе «{0}» · +{1} XP', [m.title, Xp.meetJoin]),
                    );
                  }
                },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: joined
                  ? AppColors.green.withValues(alpha: 0.16)
                  : (full ? AppColors.cardHi2 : AppColors.orange),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              joined ? tr('В деле') : (full ? tr('Мест нет') : tr('Я с вами')),
              style: AppText.body(
                12,
                weight: FontWeight.w800,
                color: joined
                    ? AppColors.green
                    : (full ? AppColors.textFaint : Colors.white),
              ),
            ),
          ),
        ),
        onTap: () => context.push('/who-rides'),
      ),
    );
  }
}
