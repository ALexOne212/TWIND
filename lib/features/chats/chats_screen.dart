import 'package:collection/collection.dart';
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

class ChatsScreen extends ConsumerStatefulWidget {
  const ChatsScreen({super.key});

  @override
  ConsumerState<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends ConsumerState<ChatsScreen> {
  int _filter = 0;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    final chats =
        state.chats.where((c) => _filter == 0 ? !c.isGroup : c.isGroup).toList()
          ..sort((a, b) {
            final ta = a.lastMessage?.time;
            final tb = b.lastMessage?.time;
            if (ta == null && tb == null) return 0;
            if (ta == null) return 1;
            if (tb == null) return -1;
            return tb.compareTo(ta);
          });

    return AppPage(
      title: tr('Чаты'),
      subtitle: tr('Личные и групповые переписки'),
      showBack: false,
      actions: [
        RoundIconButton(
          icon: Icons.group_add_outlined,
          color: Colors.white,
          background: AppColors.orange,
          onTap: () => showAppSheet<void>(
            context,
            title: tr('Новый групповой чат'),
            subtitle: tr('Соберите компанию для поездки'),
            builder: (sheetCtx) => _CreateGroupForm(
              onCreated: (chat) {
                Navigator.of(sheetCtx).pop();
                context.push('/chat/${chat.id}');
              },
            ),
          ),
        ),
      ],
      child: ListView(
        padding: const EdgeInsets.fromLTRB(0, 4, 0, 28),
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: InfoBanner(
              icon: Icons.cloud_off_rounded,
              color: AppColors.purple,
              title: tr('Сообщения пока локальные'),
              text: tr(
                'Сообщения сохраняются на этом устройстве. Доставка другим райдерам появится после подключения сервера.',
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedTabs(
              labels: [tr('Личные'), tr('Сообщества')],
              index: _filter,
              onChanged: (i) => setState(() => _filter = i),
            ),
          ),
          const SizedBox(height: 12),
          if (_filter == 1)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: TextButton.icon(
                onPressed: () => context.go('/clubs'),
                icon: const Icon(Icons.groups_2_outlined),
                label: Text(tr('Клубы')),
              ),
            ),
          if (chats.isEmpty)
            AppEmpty(
              icon: Icons.forum_outlined,
              title: tr('Здесь пока нет чатов'),
              text: tr(
                'Начните диалог из профиля райдера или создайте групповой чат кнопкой вверху.',
              ),
            )
          else
            for (final c in chats) _ChatTile(chat: c),
        ],
      ),
    );
  }
}

class _ChatTile extends ConsumerWidget {
  const _ChatTile({required this.chat});
  final Chat chat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appControllerProvider);
    final ctrl = ref.read(appControllerProvider.notifier);
    final other = !chat.isGroup
        ? chat.memberIds
              .where((id) => id != state.me.id)
              .map(state.riderById)
              .whereType<Rider>()
              .firstOrNull
        : null;
    final last = chat.lastMessage;
    final authorName = last == null
        ? ''
        : (last.authorId == state.me.id
              ? tr('Вы: ')
              : '${state.riderById(last.authorId)?.name.split(' ').first ?? tr('Райдер')}: ');
    final club = chat.clubId == null
        ? null
        : state.clubs.where((c) => c.id == chat.clubId).firstOrNull;

    return GestureDetector(
      onTap: () {
        ctrl.markChatRead(chat.id);
        context.push('/chat/${chat.id}');
      },
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        child: GlassPanel(
          padding: const EdgeInsets.all(12),
          radius: 22,
          border: Border.all(
            color: chat.unread > 0
                ? AppColors.orange.withValues(alpha: 0.35)
                : AppColors.stroke,
          ),
          child: Row(
            children: [
              if (chat.isGroup)
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        HSLColor.fromAHSL(
                          1,
                          chat.avatarHue % 360,
                          0.5,
                          0.5,
                        ).toColor(),
                        HSLColor.fromAHSL(
                          1,
                          (chat.avatarHue + 40) % 360,
                          0.55,
                          0.38,
                        ).toColor(),
                      ],
                    ),
                  ),
                  child: Icon(
                    club != null ? Icons.groups_2_rounded : Icons.group_rounded,
                    color: Colors.white,
                    size: 23,
                  ),
                )
              else
                RiderAvatar(
                  rider: other,
                  hue: chat.avatarHue,
                  size: 46,
                  showOnline: true,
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
                            chat.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.body(14.5, weight: FontWeight.w800),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          last == null ? '' : timeAgo(last.time),
                          style: AppText.body(
                            11,
                            color: AppColors.textFaint,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            last == null
                                ? tr('Сообщений пока нет — напишите первым')
                                : '$authorName${last.text}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.body(
                              13,
                              color: chat.unread > 0
                                  ? AppColors.text.withValues(alpha: 0.9)
                                  : AppColors.textDim,
                              weight: chat.unread > 0
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                        if (chat.unread > 0) ...[
                          const SizedBox(width: 8),
                          Container(
                            constraints: const BoxConstraints(
                              minWidth: 22,
                              minHeight: 22,
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              color: AppColors.orange,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              '${chat.unread}',
                              style: AppText.body(
                                11.5,
                                weight: FontWeight.w800,
                                color: Colors.white,
                                height: 1.0,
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
      ),
    );
  }
}

class _CreateGroupForm extends ConsumerStatefulWidget {
  const _CreateGroupForm({required this.onCreated});
  final ValueChanged<Chat> onCreated;

  @override
  ConsumerState<_CreateGroupForm> createState() => _CreateGroupFormState();
}

class _CreateGroupFormState extends ConsumerState<_CreateGroupForm> {
  final _title = TextEditingController();
  final Set<String> _members = {};
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _title.text.trim();
    if (title.length < 2) {
      setState(() => _error = tr('Придумайте название чата'));
      return;
    }
    if (_members.isEmpty) {
      setState(() => _error = tr('Выберите хотя бы одного участника'));
      return;
    }
    final chat = ref
        .read(appControllerProvider.notifier)
        .createGroupChat(title: title, memberIds: _members.toList());
    showSnack(context, tr('Групповой чат создан на устройстве'));
    widget.onCreated(chat);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    final riders = state.riders.where((r) => !r.isMe).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(tr('Название чата')),
        TextField(
          controller: _title,
          maxLength: 40,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            hintText: tr('Например: Субботний выезд'),
            counterText: '',
          ),
        ),
        FieldLabel(
          tr('Участники'),
          hint: tr('выбрано: {0}', [_members.length]),
        ),
        for (final r in riders)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: TileCard(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              leading: RiderAvatar(rider: r, size: 38),
              title: r.name,
              subtitle: '@${r.username}',
              highlight: _members.contains(r.id),
              trailing: Icon(
                _members.contains(r.id)
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: _members.contains(r.id)
                    ? AppColors.orange
                    : AppColors.textFaint,
              ),
              onTap: () => setState(() {
                _error = null;
                if (_members.contains(r.id)) {
                  _members.remove(r.id);
                } else {
                  _members.add(r.id);
                }
              }),
            ),
          ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              _error!,
              style: AppText.body(
                12.5,
                color: AppColors.danger,
                weight: FontWeight.w700,
              ),
            ),
          ),
        const SizedBox(height: 10),
        PrimaryButton(
          label: tr('Создать чат'),
          icon: Icons.group_add_rounded,
          onPressed: _submit,
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            tr(
              'Чат сохранится на устройстве. Участники увидят сообщения после подключения сервера.',
            ),
            textAlign: TextAlign.center,
            style: AppText.body(11.5, color: AppColors.textFaint, height: 1.4),
          ),
        ),
      ],
    );
  }
}
