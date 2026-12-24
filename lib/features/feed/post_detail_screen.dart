import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../state/app_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/post_card.dart';

import '../../core/l10n/l10n.dart';
class PostDetailScreen extends ConsumerStatefulWidget {
  const PostDetailScreen({super.key, required this.postId});
  final String postId;

  @override
  ConsumerState<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends ConsumerState<PostDetailScreen> {
  final _comment = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _comment.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _send() {
    final text = _comment.text.trim();
    if (text.isEmpty) return;
    final ok = ref
        .read(appControllerProvider.notifier)
        .addComment(widget.postId, text);
    if (ok != null) {
      _comment.clear();
      _focus.unfocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    final post = state.postById(widget.postId);
    if (post == null) {
      return  AppPage(
        title: tr('Публикация'),
        child: AppEmpty(
          icon: Icons.search_off_rounded,
          title: tr('Публикация не найдена'),
          text: tr('Возможно, она была удалена.'),
        ),
      );
    }
    final comments = state.commentsFor(post.id);
    final me = state.me;

    return AppPage(
      title: tr('Публикация'),
      resizeToAvoidBottomInset: true,
      bottom: Container(
        padding: EdgeInsets.fromLTRB(
          12,
          10,
          12,
          10 + MediaQuery.of(context).viewPadding.bottom,
        ),
        decoration: BoxDecoration(
          color: AppColors.bg,
          border: Border(top: BorderSide(color: AppColors.stroke)),
        ),
        child: Row(
          children: [
            RiderAvatar(rider: me, size: 34),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _comment,
                focusNode: _focus,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                decoration: InputDecoration(
                  hintText: tr('Написать комментарий…'),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: const BorderSide(color: AppColors.stroke),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: const BorderSide(color: AppColors.stroke),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: const BorderSide(
                      color: AppColors.orange,
                      width: 1.2,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _send,
              child: Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  gradient: AppColors.orangeGradient,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.arrow_upward_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ),
          ],
        ),
      ),
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          const SizedBox(height: 4),
          PostCard(post: post, detail: true),
          SectionHeader(
            title: tr('Комментарии · {0}', [comments.length]),
            icon: Icons.mode_comment_outlined,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
          ),
          if (comments.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
              child: Text(
                tr('Комментариев пока нет. Будьте первым, кто поддержит разговор.'),
                style: AppText.body(13.5, color: AppColors.textDim),
              ),
            )
          else
            for (final c in comments)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RiderAvatar(rider: state.riderById(c.authorId), size: 36),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                        decoration: BoxDecoration(
                          color: AppColors.card,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.stroke),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    state.riderById(c.authorId)?.name ??
                                        tr('Райдер'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppText.body(
                                      13,
                                      weight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  timeAgo(c.createdAt),
                                  style: AppText.body(
                                    11,
                                    color: AppColors.textFaint,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(c.text, style: AppText.body(14, height: 1.4)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          if (comments.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 6, 24, 0),
              child: Text(
                tr('Комментарии сохраняются в локальной базе устройства вместе с вашими.'),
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
