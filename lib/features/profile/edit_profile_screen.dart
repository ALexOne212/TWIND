import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../state/app_controller.dart';
import '../../widgets/common.dart';

import '../../core/l10n/l10n.dart';
class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _city = TextEditingController();
  final _bike = TextEditingController();
  final _bio = TextEditingController();
  String _coverAsset = 'assets/photos/cover_05.jpg';
  String? _error;

  static List<String> get _cities => <String>[
    tr('Москва'),
    tr('Санкт-Петербург'),
    tr('Казань'),
    tr('Екатеринбург'),
    tr('Сочи'),
    tr('Другой город'),
  ];

  @override
  void initState() {
    super.initState();
    final me = ref.read(appControllerProvider).me;
    _name.text = me.name;
    _username.text = me.username;
    _city.text = me.city;
    _bike.text = me.bike;
    _bio.text = me.bio;
    _coverAsset = me.coverAsset;
  }

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _city.dispose();
    _bike.dispose();
    _bio.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    final username = _username.text.trim().replaceAll('@', '');
    if (name.length < 2) {
      setState(() => _error = tr('Имя должно быть не короче 2 символов'));
      return;
    }
    if (username.length < 3) {
      setState(() => _error = tr('Никнейм должен быть не короче 3 символов'));
      return;
    }
    if (username.contains(' ')) {
      setState(() => _error = tr('Никнейм не должен содержать пробелы'));
      return;
    }
    ref
        .read(appControllerProvider.notifier)
        .updateProfile(
          name: name,
          username: username,
          bio: _bio.text,
          city: _city.text,
          bike: _bike.text,
          coverAsset: _coverAsset,
        );
    showSnack(context, tr('Профиль обновлён'));
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    final me = state.me;
    return AppPage(
      title: tr('Редактировать профиль'),
      subtitle: tr('@{0} · изменения на устройстве', [me.username]),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: SizedBox(
              height: 150,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 260),
                    child: CoverImage(
                      key: ValueKey(_coverAsset),
                      asset: _coverAsset,
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          AppColors.bg.withValues(alpha: 0.82),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 14,
                    bottom: 12,
                    child: Row(
                      children: [
                        RiderAvatar(rider: me, size: 42, ring: true),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tr('Обложка профиля'),
                              style: AppText.body(
                                13.5,
                                weight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              tr('Выберите кадр ниже'),
                              style: AppText.body(
                                11.5,
                                color: AppColors.textDim,
                                weight: FontWeight.w600,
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
          ),
           FieldLabel(tr('Обложка'), hint: tr('12 вариантов')),
          SizedBox(
            height: 64,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: 12,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final asset = photoAsset(i + 1);
                final selected = asset == _coverAsset;
                return GestureDetector(
                  onTap: () => setState(() => _coverAsset = asset),
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    width: 88,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: selected ? AppColors.orange : AppColors.stroke,
                        width: selected ? 2.5 : 1,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CoverImage(asset: asset),
                        if (selected)
                          const Align(
                            alignment: Alignment.topRight,
                            child: Padding(
                              padding: EdgeInsets.all(4),
                              child: Icon(
                                Icons.check_circle_rounded,
                                size: 18,
                                color: AppColors.orange,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
           FieldLabel(tr('Имя')),
          TextField(
            controller: _name,
            maxLength: 40,
            textCapitalization: TextCapitalization.words,
            decoration:  InputDecoration(
              hintText: tr('Как вас зовут'),
              counterText: '',
            ),
            onChanged: (_) => setState(() => _error = null),
          ),
           FieldLabel(tr('Никнейм'), hint: tr('без пробелов, латиницей удобнее')),
          TextField(
            controller: _username,
            maxLength: 24,
            decoration: const InputDecoration(
              prefixText: '@',
              hintText: 'username',
              counterText: '',
            ),
            onChanged: (_) => setState(() => _error = null),
          ),
           FieldLabel(tr('Город')),
          TextField(
            controller: _city,
            maxLength: 40,
            textCapitalization: TextCapitalization.words,
            decoration:  InputDecoration(
              hintText: tr('Москва'),
              counterText: '',
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in _cities)
                TagPill(
                  c,
                  icon: c == tr('Другой город')
                      ? Icons.edit_location_alt_outlined
                      : Icons.location_city_rounded,
                  color: AppColors.orange,
                  filled: c != tr('Другой город') && _city.text.trim() == c,
                  onTap: () =>
                      setState(() => _city.text = c == tr('Другой город') ? '' : c),
                ),
            ],
          ),
           FieldLabel(tr('Мотоцикл'), hint: tr('модель или «пока без мотоцикла»')),
          TextField(
            controller: _bike,
            maxLength: 50,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              hintText: 'Yamaha MT-07',
              counterText: '',
            ),
          ),
           FieldLabel(tr('О себе')),
          TextField(
            controller: _bio,
            maxLines: 4,
            maxLength: 300,
            textCapitalization: TextCapitalization.sentences,
            decoration:  InputDecoration(
              hintText:
                  tr('Опыт, любимые дороги, чем можете помочь другим райдерам'),
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 8),
              child: Text(
                _error!,
                style: AppText.body(
                  12.5,
                  color: AppColors.danger,
                  weight: FontWeight.w700,
                ),
              ),
            ),
          const SizedBox(height: 12),
          PrimaryButton(
            label: tr('Сохранить изменения'),
            icon: Icons.check_rounded,
            onPressed: _save,
          ),
          const SizedBox(height: 12),
           InfoBanner(
            icon: Icons.cloud_off_rounded,
            color: AppColors.purple,
            title: tr('Пока только на устройстве'),
            text: tr('Изменения профиля сохраняются в локальной базе. Публикация профиля другим райдерам и синхронизация появятся после подключения Supabase; фото-аватары и загрузка файлов в этой сборке не подключены.'),
          ),
        ],
      ),
    );
  }
}
