import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/location_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/utils/gamification.dart';
import '../../data/models.dart';
import '../../state/app_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/icons.dart';
import '../../widgets/kit.dart';
import 'help_screen.dart';

import '../../core/l10n/l10n.dart';
class HelpNewScreen extends ConsumerStatefulWidget {
  const HelpNewScreen({super.key});

  @override
  ConsumerState<HelpNewScreen> createState() => _HelpNewScreenState();
}

class _HelpNewScreenState extends ConsumerState<HelpNewScreen> {
  static const _categories = <String>[
    'fuel',
    'tire',
    'tools',
    'tow',
    'company',
    'other',
  ];

  final _title = TextEditingController();
  final _description = TextEditingController();
  final _landmark = TextEditingController();
  final LocationService _loc = const LocationService();

  String _category = 'fuel';
  GeoPoint? _customPos;
  bool _locating = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _landmark.dispose();
    super.dispose();
  }

  Future<void> _useGps() async {
    setState(() {
      _locating = true;
      _error = null;
    });
    final pos = await _loc.currentPosition();
    if (!mounted) return;
    setState(() {
      _locating = false;
      if (pos == null) {
        _error = tr('GPS недоступен: нет разрешения или сигнала. Выберите точку из списка ниже.');
      } else {
        _customPos = pos;
        _landmark.text = tr('Моя позиция (GPS)');
      }
    });
  }

  void _submit({required String placeName, required GeoPoint pos}) {
    final title = _title.text.trim();
    final description = _description.text.trim();
    if (title.length < 5) {
      setState(
        () => _error =
            tr('Коротко опишите ситуацию в заголовке (минимум 5 символов)'),
      );
      return;
    }
    if (description.length < 10) {
      setState(
        () =>
            _error = tr('Добавьте подробности: что случилось и чем именно помочь'),
      );
      return;
    }
    final item = ref
        .read(appControllerProvider.notifier)
        .createHelp(
          title: title,
          description: description,
          category: _category,
          placeName: placeName,
          pos: pos,
        );
    showSnack(
      context,
      tr('Просьба сохранена на устройстве · +{0} XP. В экстренной ситуации звоните 112.', [Xp.helpCreate]),
    );
    context.pushReplacement('/help/${item.id}');
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    final places = state.places;
    final hasCustom = _customPos != null;
    final landmark = _landmark.text.trim();

    return AppPage(
      title: tr('Попросить помощь'),
      subtitle: tr('Райдеры рядом смогут откликнуться'),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          const EmergencyBanner(),
          const SizedBox(height: 12),
           FieldLabel(tr('Что случилось?')),
          TextField(
            controller: _title,
            maxLength: 70,
            textCapitalization: TextCapitalization.sentences,
            decoration:  InputDecoration(
              hintText: tr('Например: Закончился бензин на трассе'),
              counterText: '',
            ),
            onChanged: (_) => setState(() => _error = null),
          ),
           FieldLabel(tr('Категория')),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in _categories)
                TagPill(
                  helpCategoryLabel(c),
                  icon: helpCategoryIcon(c),
                  color: c == _category ? AppColors.orange : AppColors.textDim,
                  filled: c == _category,
                  onTap: () => setState(() => _category = c),
                ),
            ],
          ),
           FieldLabel(tr('Подробности')),
          TextField(
            controller: _description,
            maxLines: 4,
            maxLength: 400,
            textCapitalization: TextCapitalization.sentences,
            decoration:  InputDecoration(
              hintText: tr('Что нужно: канистра бензина, ключ на 17, домкрат, совет… Опишите ситуацию спокойно и по делу.'),
            ),
            onChanged: (_) => setState(() => _error = null),
          ),
           FieldLabel(
            tr('Где вы находитесь'),
            hint: tr('выберите ориентир или свою позицию'),
          ),
          if (hasCustom)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: TileCard(
                leading: const IconOrb(
                  icon: Icons.my_location_rounded,
                  color: AppColors.green,
                  size: 38,
                ),
                title: landmark.isEmpty ? tr('Моя позиция (GPS)') : landmark,
                subtitle: tr('Точка определена по GPS устройства и сохранена только локально'),
                highlight: true,
                trailing: const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.orange,
                ),
              ),
            ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final p in places)
                if (!hasCustom)
                  TagPill(
                    p.name,
                    icon: Icons.location_on_outlined,
                    color: AppColors.green,
                    onTap: () => _submit(
                      placeName: landmark.isEmpty
                          ? p.name
                          : '$landmark · ${p.name}',
                      pos: p.pos,
                    ),
                  ),
            ],
          ),
          if (hasCustom)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: GestureDetector(
                onTap: () {
                  final pos = _customPos!;
                  _submit(
                    placeName: landmark.isEmpty
                        ? tr('Моя позиция (GPS)')
                        : landmark,
                    pos: pos,
                  );
                },
                behavior: HitTestBehavior.opaque,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    gradient: AppColors.orangeGradient,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child:  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.send_rounded, size: 17, color: Colors.white),
                      SizedBox(width: 8),
                      Text(
                        tr('Создать просьбу с этой точкой'),
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 10),
          GhostButton(
            label: _locating
                ? tr('Определяем позицию…')
                : tr('Использовать мою геолокацию (GPS)'),
            icon: Icons.my_location_rounded,
            onPressed: _locating ? null : _useGps,
          ),
          const SizedBox(height: 8),
          Text(
            tr('Можно оставить свой ориентир в поле ниже и выбрать ближайшее место из списка. Точка просьбы сохраняется на устройстве и не публикуется в сети.'),
            style: AppText.body(12, color: AppColors.textFaint, height: 1.4),
          ),
           FieldLabel(tr('Свой ориентир'), hint: tr('необязательно')),
          TextField(
            controller: _landmark,
            maxLength: 80,
            textCapitalization: TextCapitalization.sentences,
            decoration:  InputDecoration(
              hintText: tr('Например: у поста ДПС на въезде в город'),
              counterText: '',
            ),
            onChanged: (_) => setState(() {}),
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
                  height: 1.35,
                ),
              ),
            ),
          if (_error == null && _customPos == null) ...[
            const SizedBox(height: 12),
             InfoBanner(
              icon: Icons.touch_app_rounded,
              color: AppColors.orange,
              title: tr('Выберите место на карте-схеме'),
              text: tr('Нажмите на один из ориентиров выше, чтобы создать просьбу с его координатами. Если вы на трассе и ориентиров рядом нет — определите свою позицию по GPS.'),
            ),
          ],
          const SizedBox(height: 14),
           InfoBanner(
            icon: Icons.cloud_off_rounded,
            color: AppColors.purple,
            title: tr('Кого увидят ваши просьбы'),
            text: tr('Пока сервер не подключён, просьба сохраняется только на этом устройстве и никого не оповещает. После подключения сервера её увидят райдеры поблизости по вашей категории.'),
          ),
        ],
      ),
    );
  }
}
