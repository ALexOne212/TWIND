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
class ClubsScreen extends ConsumerStatefulWidget {
  const ClubsScreen({super.key});

  @override
  ConsumerState<ClubsScreen> createState() => _ClubsScreenState();
}

class _ClubsScreenState extends ConsumerState<ClubsScreen> {
  int _filter = 0;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    final ctrl = ref.read(appControllerProvider.notifier);
    final clubs = state.clubs.where((c) => _filter == 0 || c.joined).toList();
    final liveRooms = state.rooms.where((r) => r.isLive).length;

    return AppPage(
      title: 'TWIND CLUBS',
      subtitle: tr('Сообщества, чаты и голосовые комнаты'),
      showBack: false,
      actions: [
        RoundIconButton(
          icon: Icons.chat_bubble_outline_rounded,
          badge: state.unreadChats,
          onTap: () => context.push('/chats'),
        ),
        RoundIconButton(
          icon: Icons.add_rounded,
          color: Colors.white,
          background: AppColors.orange,
          onTap: () => showAppSheet<void>(
            context,
            title: tr('Новый клуб'),
            subtitle: tr('Создайте сообщество по интересам'),
            builder: (_) => const _CreateClubForm(),
          ),
        ),
      ],
      child: ListView(
        padding: const EdgeInsets.fromLTRB(0, 4, 0, 28),
        children: [
          // ------------------------------------------------- quick shortcuts
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: _Shortcut(
                    icon: Icons.forum_outlined,
                    color: AppColors.orange,
                    title: tr('Чаты'),
                    subtitle: state.unreadChats > 0
                        ? tr('{0} новых', [state.unreadChats])
                        : tr('Личные и группы'),
                    onTap: () => context.push('/chats'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _Shortcut(
                    icon: Icons.graphic_eq_rounded,
                    color: AppColors.purple,
                    title: 'TWIND VOICE',
                    subtitle: liveRooms > 0 ? tr('{0} в эфире', [liveRooms]) : tr('Комнаты'),
                    onTap: () => context.go('/voice'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _Shortcut(
                    icon: Icons.music_note_rounded,
                    color: AppColors.green,
                    title: 'TWIND MUSIC',
                    subtitle: tr('WAVE · для дороги'),
                    onTap: () => context.go('/music'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedTabs(
              labels: [tr('Все клубы'), tr('Мои клубы')],
              index: _filter,
              onChanged: (i) => setState(() => _filter = i),
            ),
          ),
          const SizedBox(height: 14),
          if (clubs.isEmpty)
            AppEmpty(
              icon: Icons.groups_2_outlined,
              title: tr('Вы пока не состоите в клубах'),
              text: tr('Вступите в сообщество по интересам — откроются чат клуба, голосовые комнаты и совместные сборы. За вступление +5 XP.'),
              action: PrimaryButton(
                label: tr('Показать все клубы'),
                icon: Icons.groups_rounded,
                expand: false,
                onPressed: () => setState(() => _filter = 0),
              ),
            )
          else
            for (final c in clubs)
              _ClubCard(
                club: c,
                onTap: () => context.push('/club/${c.id}'),
                onJoin: () {
                  final was = c.joined;
                  ctrl.toggleClubJoin(c.id);
                  if (!was) {
                    showSnack(context, tr('Вы вступили в «{0}» · +5 XP', [c.name]));
                  } else {
                    showSnack(context, tr('Вы вышли из клуба «{0}»', [c.name]));
                  }
                },
              ),
          SectionHeader(
            title: tr('Голосовые комнаты'),
            icon: Icons.graphic_eq_rounded,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
            actionLabel: tr('Все'),
            onAction: () => context.go('/voice'),
          ),
          if (state.rooms.isEmpty)
             Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                tr('Голосовых комнат пока нет.'),
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontSize: 13,
                  color: AppColors.textDim,
                ),
              ),
            )
          else
            for (final r in state.rooms.take(2))
              _RoomPreview(
                room: r,
                onTap: () => context.push('/voice/${r.id}'),
              ),
           Padding(
            padding: EdgeInsets.fromLTRB(24, 12, 24, 0),
            child: Text(
              tr('Созданные вами сообщества и чаты сохраняются на устройстве. Голосовые эфиры включатся после подключения сервера LiveKit.'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontSize: 11.5,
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

class _Shortcut extends StatelessWidget {
  const _Shortcut({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.stroke),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconOrb(icon: icon, color: color, size: 36),
            const SizedBox(height: 10),
            Text(title, style: AppText.body(13.5, weight: FontWeight.w800)),
            const SizedBox(height: 1),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.body(
                11,
                color: AppColors.textDim,
                weight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ClubCard extends StatelessWidget {
  const _ClubCard({
    required this.club,
    required this.onTap,
    required this.onJoin,
  });
  final Club club;
  final VoidCallback onTap;
  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(
            color: club.joined
                ? AppColors.orange.withValues(alpha: 0.45)
                : AppColors.stroke,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 132,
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
                          AppColors.card.withValues(alpha: 0.12),
                          AppColors.card.withValues(alpha: 0.97),
                        ],
                        stops: const [0.0, 0.42, 1.0],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 14,
                    top: 12,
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
                    bottom: 12,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          club.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.display(
                            19,
                            weight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            const Icon(
                              Icons.groups_rounded,
                              size: 14,
                              color: AppColors.orange,
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                '${_membersLabel(club.members)} · ${club.city}',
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
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    club.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(
                      13,
                      color: AppColors.textDim,
                      height: 1.42,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final t in club.tags.take(3))
                              StatusPill(
                                t,
                                color: club.joined
                                    ? AppColors.green
                                    : AppColors.purple,
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: onJoin,
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            gradient: club.joined
                                ? null
                                : AppColors.orangeGradient,
                            color: club.joined
                                ? AppColors.green.withValues(alpha: 0.14)
                                : null,
                            borderRadius: BorderRadius.circular(999),
                            border: club.joined
                                ? Border.all(
                                    color: AppColors.green.withValues(
                                      alpha: 0.5,
                                    ),
                                  )
                                : null,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                club.joined
                                    ? Icons.check_rounded
                                    : Icons.add_rounded,
                                size: 16,
                                color: club.joined
                                    ? AppColors.green
                                    : Colors.white,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                club.joined ? tr('В клубе') : tr('Вступить'),
                                style: AppText.body(
                                  13,
                                  weight: FontWeight.w800,
                                  color: club.joined
                                      ? AppColors.green
                                      : Colors.white,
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

String _membersLabel(int n) {
  if (n >= 1000) {
    final k = n / 1000;
    return tr('{0} тыс. участников', [k.toStringAsFixed(k >= 10 ? 0 : 1).replaceAll('.', ',')]);
  }
  return countLabel(n, tr('участник'), tr('участника'), tr('участников'));
}

class _RoomPreview extends StatelessWidget {
  const _RoomPreview({required this.room, required this.onTap});
  final VoiceRoom room;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: TileCard(
        leading: IconOrb(
          icon: Icons.graphic_eq_rounded,
          color: room.isLive ? AppColors.purple : AppColors.textDim,
          size: 42,
        ),
        title: room.title,
        subtitle:
            tr('Комната · {0} слушателей · {1}', [room.listeners, room.isLive ? tr('эфир-запись') : tr('не в эфире')]),
        onTap: onTap,
      ),
    );
  }
}

class _CreateClubForm extends ConsumerStatefulWidget {
  const _CreateClubForm();

  @override
  ConsumerState<_CreateClubForm> createState() => _CreateClubFormState();
}

class _CreateClubFormState extends ConsumerState<_CreateClubForm> {
  final _name = TextEditingController();
  final _description = TextEditingController();
  String _city = tr('Москва');
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    if (name.length < 3) {
      setState(() => _error = tr('Название клуба — минимум 3 символа'));
      return;
    }
    if (_description.text.trim().length < 10) {
      setState(() => _error = tr('Расскажите о клубе хотя бы в одном предложении'));
      return;
    }
    final club = ref
        .read(appControllerProvider.notifier)
        .createClub(name: name, description: _description.text, city: _city);
    Navigator.of(context).pop();
    showSnack(context, tr('Клуб «{0}» создан · чат клуба добавлен', [club.name]));
    context.push('/club/${club.id}');
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
         FieldLabel(tr('Название клуба')),
        TextField(
          controller: _name,
          maxLength: 40,
          textCapitalization: TextCapitalization.sentences,
          decoration:  InputDecoration(
            hintText: tr('Например: Утренние кофе-райды'),
            counterText: '',
          ),
        ),
         FieldLabel(tr('Город')),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final c in [
              tr('Москва'),
              tr('Санкт-Петербург'),
              tr('Казань'),
              tr('Екатеринбург'),
              tr('Другой город'),
            ])
              TagPill(
                c,
                icon: Icons.location_city_rounded,
                color: AppColors.orange,
                filled: c == _city,
                onTap: () => setState(() => _city = c),
              ),
          ],
        ),
         FieldLabel(tr('О клубе')),
        TextField(
          controller: _description,
          maxLines: 3,
          maxLength: 300,
          textCapitalization: TextCapitalization.sentences,
          decoration:  InputDecoration(
            hintText: tr('Формат встреч, темп, для кого подходит клуб'),
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _error!,
              style: AppText.body(
                12.5,
                color: AppColors.danger,
                weight: FontWeight.w700,
              ),
            ),
          ),
        const SizedBox(height: 14),
        PrimaryButton(
          label: tr('Создать клуб и чат'),
          icon: Icons.groups_2_rounded,
          onPressed: _submit,
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            tr('Клуб, чат клуба и ваше участие сохранятся на устройстве. Другие райдеры увидят клуб после подключения сервера.'),
            textAlign: TextAlign.center,
            style: AppText.body(11.5, color: AppColors.textFaint, height: 1.4),
          ),
        ),
      ],
    );
  }
}
