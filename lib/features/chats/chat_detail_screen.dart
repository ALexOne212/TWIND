import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../data/models.dart';
import '../../state/app_controller.dart';
import '../../widgets/common.dart';

import '../../core/l10n/l10n.dart';
class ChatDetailScreen extends ConsumerStatefulWidget {
  const ChatDetailScreen({super.key, required this.chatId});
  final String chatId;

  @override
  ConsumerState<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends ConsumerState<ChatDetailScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  bool _cleared = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        ref.read(appControllerProvider.notifier).markChatRead(widget.chatId);
      }
    });
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send() {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    ref.read(appControllerProvider.notifier).sendMessage(widget.chatId, text);
    _input.clear();
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent + 80,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    final ctrl = ref.read(appControllerProvider.notifier);
    final chat = state.chats.where((c) => c.id == widget.chatId).firstOrNull;
    if (chat == null) {
      return  AppPage(
        title: tr('Чат'),
        child: AppEmpty(
          icon: Icons.forum_outlined,
          title: tr('Чат не найден'),
          text: tr('Возможно, переписка была удалена.'),
        ),
      );
    }
    if (!_cleared) {
      _cleared = true;
      Future.microtask(() {
        if (mounted && chat.unread > 0) ctrl.markChatRead(chat.id);
      });
    }
    final me = state.me;
    final isDirect = !chat.isGroup;
    final other = isDirect
        ? chat.memberIds
              .where((id) => id != me.id)
              .map(state.riderById)
              .whereType<Rider>()
              .firstOrNull
        : null;
    final club = chat.clubId == null
        ? null
        : state.clubs.where((c) => c.id == chat.clubId).firstOrNull;
    final subtitle = isDirect
        ? tr('личный диалог')
        : tr('{0} участников', [chat.memberIds.length]);
    final myMessages = chat.messages.where((m) => m.authorId == me.id).length;

    return AppPage(
      title: chat.title,
      subtitle: subtitle,
      actions: [
        IconButton(
          tooltip: tr('Удалить чат с этого устройства'),
          icon: const Icon(Icons.delete_outline_rounded),
          onPressed: () async {
            final confirm = await showDialog<bool>(
              context: context,
              builder: (dialogContext) => AlertDialog(
                title: Text(tr('Удалить чат?')),
                content: Text(tr('Чат и сообщения будут удалены только с этого устройства.')),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(tr('Отмена'))),
                  TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(tr('Удалить'))),
                ],
              ),
            );
            if (!context.mounted || confirm != true) return;
            ctrl.deleteLocalChat(chat.id);
            context.pop();
          },
        ),
        if (other != null)
          RoundIconButton(
            icon: Icons.person_outline_rounded,
            onTap: () => context.push('/user/${other.id}'),
          ),
        if (club != null)
          RoundIconButton(
            icon: Icons.groups_2_outlined,
            onTap: () => context.push('/club/${club.id}'),
          ),
      ],
      bottom: Container(
        padding: EdgeInsets.fromLTRB(12, 8, 12, 8),
        decoration: BoxDecoration(
          color: const Color(0xFF0E1015),
          border: const Border(top: BorderSide(color: AppColors.stroke)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _input,
                      minLines: 1,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.newline,
                      decoration: InputDecoration(
                        hintText: isDirect
                            ? tr('Сообщение для {0}…', [chat.title.split(' ').first])
                            : tr('Сообщение в чат…'),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 13,
                        ),
                        isDense: true,
                      ),
                      style: AppText.body(14.5),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _send,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: AppColors.orangeGradient,
                      ),
                      child: const Icon(
                        Icons.arrow_upward_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.cloud_off_rounded,
                    size: 12,
                    color: AppColors.textFaint,
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      tr('Сообщения сохраняются на устройстве и пока не доставляются другим райдерам'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(
                        10.5,
                        color: AppColors.textFaint,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      child: chat.messages.isEmpty
          ? AppEmpty(
              icon: Icons.waving_hand_outlined,
              title: tr('Сообщений пока нет'),
              text: tr('Напишите первое сообщение — оно сохранится в локальной базе.'),
            )
          : ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 16),
              itemCount: chat.messages.length + 1,
              itemBuilder: (context, index) {
                if (index == 0) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      children: [
                        Text(
                          myMessages == 0
                              ? tr('История чата')
                              : tr('История чата · ваших сообщений: {0}', [myMessages]),
                          style: AppText.body(
                            11.5,
                            color: AppColors.textFaint,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  );
                }
                final m = chat.messages[index - 1];
                final mine = m.authorId == me.id;
                final author = state.riderById(m.authorId);
                return GestureDetector(
                  onLongPress: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (dialogContext) => AlertDialog(
                        title: Text(tr('Удалить сообщение?')),
                        content: Text(tr('Сообщение будет удалено только с этого устройства.')),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(tr('Отмена'))),
                          TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(tr('Удалить'))),
                        ],
                      ),
                    );
                    if (confirm == true) ctrl.deleteLocalMessage(chat.id, m.id);
                  },
                  child: _MessageBubble(
                    message: m,
                    mine: mine,
                    author: author,
                    showAuthor: !mine,
                    isGroup: chat.isGroup,
                  ),
                );
              },
            ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.mine,
    required this.author,
    required this.showAuthor,
    required this.isGroup,
  });
  final ChatMessage message;
  final bool mine;
  final Rider? author;
  final bool showAuthor;
  final bool isGroup;

  @override
  Widget build(BuildContext context) {
    final bubble = Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width * 0.76,
      ),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
      decoration: BoxDecoration(
        gradient: mine ? AppColors.orangeGradient : null,
        color: mine ? null : AppColors.card,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(mine ? 20 : 6),
          topRight: Radius.circular(mine ? 6 : 20),
          bottomLeft: const Radius.circular(20),
          bottomRight: const Radius.circular(20),
        ),
        border: mine ? null : Border.all(color: AppColors.stroke),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            message.text,
            style: AppText.body(
              14,
              color: mine ? Colors.white : AppColors.text,
              height: 1.4,
              weight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                formatTime(message.time),
                style: AppText.body(
                  10.5,
                  color: mine
                      ? Colors.white.withValues(alpha: 0.8)
                      : AppColors.textFaint,
                  weight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment: mine
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!mine && isGroup) ...[
            RiderAvatar(rider: author, size: 28),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment: mine
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                if (showAuthor && isGroup)
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 3),
                    child: Text(
                      author?.name ?? tr('Райдер'),
                      style: AppText.body(
                        11.5,
                        weight: FontWeight.w700,
                        color: AppColors.textDim,
                      ),
                    ),
                  ),
                bubble,
              ],
            ),
          ),
        ],
      ),
    );
  }
}
