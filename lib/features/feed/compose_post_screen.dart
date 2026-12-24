import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../state/app_controller.dart';
import '../../widgets/common.dart';

import '../../core/l10n/l10n.dart';
class ComposePostScreen extends ConsumerStatefulWidget {
  const ComposePostScreen({super.key});

  @override
  ConsumerState<ComposePostScreen> createState() => _ComposePostScreenState();
}

class _ComposePostScreenState extends ConsumerState<ComposePostScreen> {
  final _text = TextEditingController();
  final _tags = TextEditingController();
  int? _cover; // 1..12 or null
  String _place = '';

  @override
  void dispose() {
    _text.dispose();
    _tags.dispose();
    super.dispose();
  }

  void _publish() {
    final text = _text.text.trim();
    if (text.length < 2) {
      showSnack(context, tr('Напишите пару слов о поездке'));
      return;
    }
    final tags = _tags.text
        .split(RegExp(r'[,\s#]+'))
        .map((e) => e.trim().toLowerCase())
        .where((e) => e.isNotEmpty)
        .take(5)
        .toList();
    ref
        .read(appControllerProvider.notifier)
        .addPost(
          text: text,
          imageAsset: _cover == null ? null : photoAsset(_cover!),
          placeName: _place,
          tags: tags,
        );
    context.pop();
    showSnack(context, tr('Опубликовано · +15 XP'));
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    final me = state.me;
    return AppPage(
      title: tr('Новая публикация'),
      subtitle: tr('Сохраняется в локальной базе SQLite'),
      bottom: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          8,
          20,
          12 + MediaQuery.of(context).viewPadding.bottom,
        ),
        child: PrimaryButton(
          label: tr('Опубликовать'),
          icon: Icons.send_rounded,
          onPressed: _publish,
        ),
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          Row(
            children: [
              RiderAvatar(rider: me, size: 40),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      me.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(14, weight: FontWeight.w800),
                    ),
                    Text(
                      tr('@{0} · публикация от вашего имени', [me.username]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(12, color: AppColors.textDim),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _text,
            minLines: 4,
            maxLines: 8,
            maxLength: 600,
            textCapitalization: TextCapitalization.sentences,
            style: AppText.body(15, height: 1.45),
            decoration:  InputDecoration(
              hintText: tr('Что нового на дороге?'),
              counterStyle: TextStyle(
                fontFamily: 'Manrope',
                color: AppColors.textFaint,
                fontSize: 11,
              ),
              alignLabelWithHint: true,
            ),
            onChanged: (_) => setState(() {}),
          ),
           FieldLabel(tr('Обложка'), hint: tr('оригинальная графика TWIND')),
          SizedBox(
            height: 104,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _CoverChoice(
                  selected: _cover == null,
                  label: tr('Без фото'),
                  onTap: () => setState(() => _cover = null),
                ),
                for (var i = 1; i <= 12; i++)
                  _CoverChoice(
                    asset: photoAsset(i),
                    selected: _cover == i,
                    onTap: () => setState(() => _cover = i),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              tr('Камера и галерея подключатся вместе с Supabase Storage. Сейчас доступны 12 оригинальных обложек, сгенерированных для TWIND.'),
              style: AppText.body(
                11.5,
                color: AppColors.textFaint,
                height: 1.4,
              ),
            ),
          ),
           FieldLabel(tr('Место')),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              TagPill(
                tr('Без места'),
                color: AppColors.textDim,
                filled: _place.isEmpty,
                onTap: () => setState(() => _place = ''),
              ),
              for (final p in state.places)
                TagPill(
                  p.name,
                  color: AppColors.orange,
                  icon: Icons.location_on_outlined,
                  filled: _place == p.name,
                  onTap: () => setState(() => _place = p.name),
                ),
            ],
          ),
           FieldLabel(tr('Теги'), hint: tr('необязательно, до 5 штук')),
          TextField(
            controller: _tags,
            decoration:  InputDecoration(
              hintText: tr('ночь, город, кофе'),
              prefixIcon: Icon(Icons.tag_rounded),
            ),
          ),
        ],
      ),
    );
  }
}

class _CoverChoice extends StatelessWidget {
  const _CoverChoice({
    this.asset,
    this.label,
    required this.selected,
    required this.onTap,
  });
  final String? asset;
  final String? label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 82,
        height: 104,
        margin: const EdgeInsets.only(right: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? AppColors.orange : AppColors.stroke,
            width: selected ? 2.2 : 1,
          ),
          color: AppColors.card,
        ),
        clipBehavior: Clip.antiAlias,
        child: asset != null
            ? Stack(
                fit: StackFit.expand,
                children: [
                  CoverImage(asset: asset),
                  if (selected)
                    const Align(
                      alignment: Alignment.topRight,
                      child: Padding(
                        padding: EdgeInsets.all(5),
                        child: CircleAvatar(
                          radius: 10,
                          backgroundColor: AppColors.orange,
                          child: Icon(
                            Icons.check_rounded,
                            size: 14,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.hide_image_outlined,
                    color: selected ? AppColors.orange : AppColors.textDim,
                    size: 24,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    label ?? '',
                    style: AppText.body(
                      11.5,
                      weight: FontWeight.w700,
                      color: selected ? AppColors.orange : AppColors.textDim,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
