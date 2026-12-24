import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/format.dart';
import '../data/models.dart';
import '../features/moderation/report_sheet.dart';
import '../state/app_controller.dart';
import 'common.dart';

import '../core/l10n/l10n.dart';
class PostCard extends ConsumerWidget {
  const PostCard({super.key, required this.post, this.detail = false});

  final Post post;
  final bool detail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appControllerProvider);
    final ctrl = ref.read(appControllerProvider.notifier);
    final author = state.riderById(post.authorId);
    final comments = state.commentsFor(post.id);
    final authorName = author?.name ?? tr('Райдер');

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.stroke),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ---------------------------------------------------------- header
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 6, 12),
            child: Row(
              children: [
                RiderAvatar(
                  rider: author,
                  size: 42,
                  showOnline: true,
                  onTap: author == null
                      ? null
                      : () => context.push('/user/${author.id}'),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: author == null
                        ? null
                        : () => context.push('/user/${author.id}'),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                authorName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.body(
                                  14.5,
                                  weight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 1),
                        Text(
                          '@${author?.username ?? 'rider'}${post.placeName.isNotEmpty ? ' · ${post.placeName}' : ''}',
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
                ),
                Text(
                  timeAgo(post.createdAt),
                  style: AppText.body(
                    11.5,
                    color: AppColors.textFaint,
                    weight: FontWeight.w600,
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.more_horiz_rounded,
                    color: AppColors.textDim,
                  ),
                  onPressed: () => _openMenu(context, ref, post, authorName),
                ),
              ],
            ),
          ),

          // ----------------------------------------------------------- body
          if (post.imageAsset != null)
            GestureDetector(
              onTap: detail ? null : () => context.push('/post/${post.id}'),
              child: Container(
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: AppColors.bgSoft,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.stroke),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.image_outlined,
                      size: 16,
                      color: AppColors.textFaint,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        post.placeName.isEmpty
                            ? tr('Запись из ленты TWIND')
                            : post.placeName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body(
                          12.5,
                          color: AppColors.textDim,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (!detail)
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: AppColors.textFaint,
                      ),
                  ],
                ),
              ),
            ),

          // ---------------------------------------------------------- actions
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
            child: Row(
              children: [
                _ActionIcon(
                  icon: post.liked
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: post.liked ? AppColors.orange : AppColors.text,
                  label: post.likes > 0 ? '${post.likes}' : '',
                  onTap: () => ctrl.toggleLike(post.id),
                  animateKey: post.liked,
                ),
                _ActionIcon(
                  icon: Icons.mode_comment_outlined,
                  label: comments.isNotEmpty ? '${comments.length}' : '',
                  onTap: () => detail ? null : context.push('/post/${post.id}'),
                ),
                const Spacer(),
                _ActionIcon(
                  icon: post.saved
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  color: post.saved ? AppColors.purple : AppColors.text,
                  onTap: () {
                    ctrl.toggleSave(post.id);
                    if (!detail) {
                      showSnack(
                        context,
                        post.saved
                            ? tr('Публикация сохранена')
                            : tr('Публикация удалена из сохранённых'),
                      );
                    }
                  },
                ),
                _ActionIcon(
                  icon: Icons.ios_share_rounded,
                  onTap: () => _share(context, authorName),
                ),
              ],
            ),
          ),

          // ----------------------------------------------------------- caption
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (post.likes > 0)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      tr('{0}{1} — нравится', [post.liked ? tr('Вы') : authorName, post.liked && post.likes > 1 ? tr(' и ещё {0}', [post.likes - 1]) : '']),
                      style: AppText.body(
                        12.5,
                        weight: FontWeight.w700,
                        color: AppColors.textDim,
                      ),
                    ),
                  ),
                RichText(
                  maxLines: detail ? 30 : 4,
                  overflow: TextOverflow.ellipsis,
                  text: TextSpan(
                    style: AppText.body(
                      14,
                      color: AppColors.text,
                      height: 1.45,
                    ),
                    children: [
                      TextSpan(
                        text: authorName,
                        style: AppText.body(
                          14,
                          weight: FontWeight.w800,
                          color: AppColors.text,
                        ),
                      ),
                      TextSpan(
                        text: '  ${post.text}',
                        style: AppText.body(
                          14,
                          color: AppColors.text.withValues(alpha: 0.92),
                          height: 1.45,
                        ),
                      ),
                      if (post.tags.isNotEmpty)
                        TextSpan(
                          text: '  ${post.tags.map((t) => '#$t').join(' ')}',
                          style: AppText.body(
                            13.5,
                            weight: FontWeight.w700,
                            color: AppColors.orange,
                          ),
                        ),
                    ],
                  ),
                ),
                if (!detail && comments.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  for (final c in comments.skip(
                    comments.length >= 2 ? comments.length - 2 : 0,
                  ))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: RichText(
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        text: TextSpan(
                          style: AppText.body(
                            13,
                            color: AppColors.text.withValues(alpha: 0.86),
                            height: 1.4,
                          ),
                          children: [
                            TextSpan(
                              text:
                                  '${state.riderById(c.authorId)?.name ?? tr('Райдер')}: ',
                              style: AppText.body(13, weight: FontWeight.w800),
                            ),
                            TextSpan(text: c.text),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 4),
                  GestureDetector(
                    onTap: () => context.push('/post/${post.id}'),
                    behavior: HitTestBehavior.opaque,
                    child: Text(
                      comments.length == 1
                          ? tr('Показать комментарий')
                          : tr('Показать все {0} {1}', [comments.length, plural(comments.length, tr('комментарий'), tr('комментария'), tr('комментариев'))]),
                      style: AppText.body(
                        13,
                        weight: FontWeight.w700,
                        color: AppColors.textDim,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _share(BuildContext context, String authorName) {
    Clipboard.setData(
      ClipboardData(text: tr('{0} в TWIND: {1}', [authorName, post.text])),
    );
    showSnack(context, tr('Текст публикации скопирован'));
  }

  void _openMenu(
    BuildContext context,
    WidgetRef ref,
    Post post,
    String authorName,
  ) {
    final ctrl = ref.read(appControllerProvider.notifier);
    final isMine = post.authorId == ref.read(appControllerProvider).me.id;
    showAppSheet<void>(
      context,
      title: tr('Действия с публикацией'),
      subtitle: authorName,
      builder: (sheetCtx) => Column(
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.flag_outlined, color: AppColors.warning),
            title: Text(
              tr('Пожаловаться'),
              style: AppText.body(15, weight: FontWeight.w700),
            ),
            subtitle: Text(
              tr('Жалоба сохранится на устройстве до подключения модерации'),
              style: AppText.body(12, color: AppColors.textDim),
            ),
            onTap: () {
              Navigator.of(sheetCtx).pop();
              showReportSheet(context, targetType: 'post', targetId: post.id);
            },
          ),
          if (isMine)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(
                Icons.delete_outline_rounded,
                color: AppColors.danger,
              ),
              title: Text(
                tr('Удалить публикацию'),
                style: AppText.body(
                  15,
                  weight: FontWeight.w700,
                  color: AppColors.danger,
                ),
              ),
              onTap: () async {
                Navigator.of(sheetCtx).pop();
                final ok = await showConfirm(
                  context,
                  title: tr('Удалить публикацию?'),
                  message: tr('Публикация и комментарии к ней будут удалены с устройства.'),
                  confirmLabel: tr('Удалить'),
                  destructive: true,
                );
                if (ok) {
                  ctrl.deletePost(post.id);
                  if (detail && context.mounted) context.pop();
                }
              },
            ),
        ],
      ),
    );
  }
}

class _ActionIcon extends StatelessWidget {
  const _ActionIcon({
    required this.icon,
    this.color,
    this.label = '',
    this.onTap,
    this.animateKey,
  });
  final IconData icon;
  final Color? color;
  final String label;
  final VoidCallback? onTap;
  final Object? animateKey;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              transitionBuilder: (child, anim) => ScaleTransition(
                scale: Tween(begin: 0.7, end: 1.0).animate(
                  CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
                ),
                child: child,
              ),
              child: Icon(
                icon,
                key: ValueKey('$icon-$animateKey'),
                size: 24,
                color: color ?? AppColors.text,
              ),
            ),
            if (label.isNotEmpty) ...[
              const SizedBox(width: 5),
              Text(
                label,
                style: AppText.body(
                  13,
                  weight: FontWeight.w700,
                  color: color ?? AppColors.text,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
