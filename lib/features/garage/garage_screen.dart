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
class GarageScreen extends ConsumerWidget {
  const GarageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appControllerProvider);
    final bikes = state.bikes;
    final totalMileage = bikes.fold<int>(0, (a, b) => a + b.mileageKm);
    final upcoming = state.maintenance.where((m) => !m.done).length;
    final done = state.maintenance.where((m) => m.done).length;

    return AppPage(
      title: 'TWIND GARAGE',
      subtitle: tr('Мотоциклы и обслуживание'),
      showBack: false,
      actions: [
        RoundIconButton(
          icon: Icons.add_rounded,
          color: Colors.white,
          background: AppColors.orange,
          onTap: () => _openAddBikeSheet(context, ref),
        ),
      ],
      child: ListView(
        padding: const EdgeInsets.fromLTRB(0, 4, 0, 28),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: StatTile(
                    value: '${bikes.length}',
                    label: tr('Мотоциклов'),
                    icon: Icons.two_wheeler_rounded,
                    accent: AppColors.orange,
                    compact: true,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: StatTile(
                    value: formatKm(totalMileage.toDouble()),
                    label: tr('Суммарный пробег'),
                    icon: Icons.speed_rounded,
                    accent: AppColors.info,
                    compact: true,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: StatTile(
                    value: '$upcoming',
                    label: tr('Напоминаний в работе'),
                    icon: Icons.notifications_active_outlined,
                    accent: AppColors.warning,
                    compact: true,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: StatTile(
                    value: '$done',
                    label: tr('Работ выполнено'),
                    icon: Icons.task_alt_rounded,
                    accent: AppColors.green,
                    compact: true,
                  ),
                ),
              ],
            ),
          ),
           SectionHeader(
            title: tr('Мои мотоциклы'),
            icon: Icons.garage_outlined,
            padding: EdgeInsets.fromLTRB(20, 22, 20, 10),
          ),
          if (bikes.isEmpty)
            AppEmpty(
              icon: Icons.two_wheeler_rounded,
              title: tr('Гараж пока пуст'),
              text: tr('Добавьте свой мотоцикл, чтобы вести пробег, план ТО и напоминания. За первый мотоцикл — +10 XP.'),
              action: PrimaryButton(
                label: tr('Добавить мотоцикл'),
                icon: Icons.add_rounded,
                expand: false,
                onPressed: () => _openAddBikeSheet(context, ref),
              ),
            )
          else
            for (final b in bikes)
              _BikeCard(
                bike: b,
                maintenance: state.maintenance
                    .where((m) => m.bikeId == b.id)
                    .toList(),
              ),
           Padding(
            padding: EdgeInsets.fromLTRB(16, 6, 16, 0),
            child: InfoBanner(
              icon: Icons.build_circle_outlined,
              color: AppColors.info,
              title: tr('Напоминания работают на устройстве'),
              text: tr('План ТО и уведомления о сроках хранятся локально. Они появляются в центре уведомлений TWIND; системные push-уведомления включатся после подключения сервера.'),
            ),
          ),
        ],
      ),
    );
  }
}

class _BikeCard extends StatelessWidget {
  const _BikeCard({required this.bike, required this.maintenance});
  final Bike bike;
  final List<MaintenanceItem> maintenance;

  @override
  Widget build(BuildContext context) {
    final pending = maintenance.where((m) => !m.done).toList();
    final next = pending.isNotEmpty ? pending.first : null;
    return GestureDetector(
      onTap: () => context.push('/bike/${bike.id}'),
      behavior: HitTestBehavior.opaque,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(
            color: AppColors.stroke,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 138,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CoverImage(asset: bike.coverAsset),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.1),
                          AppColors.card.withValues(alpha: 0.15),
                          AppColors.card.withValues(alpha: 0.97),
                        ],
                        stops: const [0.0, 0.45, 1.0],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 12,
                    top: 12,
                    child: Row(
                      children: [
                        StatusPill(
                          bike.plate.isEmpty ? tr('без номера') : bike.plate,
                          color: AppColors.orange,
                          icon: Icons.pin_rounded,
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 12,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                bike.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.display(
                                  18,
                                  weight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${bike.brand} ${bike.model} · ${bike.year}'
                                    .trim(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.body(
                                  12.5,
                                  color: AppColors.textDim,
                                  weight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              formatKm(bike.mileageKm.toDouble()),
                              style: AppText.mono(
                                15,
                                weight: FontWeight.w700,
                                color: AppColors.green,
                              ),
                            ),
                            Text(
                              tr('пробег'),
                              style: AppText.body(
                                11,
                                color: AppColors.textFaint,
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
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Row(
                children: [
                  Icon(
                    next == null
                        ? Icons.check_circle_rounded
                        : Icons.build_rounded,
                    size: 17,
                    color: next == null ? AppColors.green : AppColors.warning,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      next == null
                          ? (maintenance.isEmpty
                                ? tr('Напоминаний о ТО пока нет')
                                : tr('Все работы выполнены'))
                          : tr('Далее: {0}{1}{2}', [next.title, next.dueKm != null ? tr(' · к {0} км', [next.dueKm]) : '', next.dueDate != null ? tr(' · до {0}', [formatDate(next.dueDate!)]) : '']),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(
                        12.5,
                        color: AppColors.textDim,
                        weight: FontWeight.w600,
                        height: 1.35,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textFaint,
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

Future<void> _openAddBikeSheet(BuildContext context, WidgetRef ref) {
  return showAppSheet<void>(
    context,
    title: tr('Новый мотоцикл'),
    subtitle: tr('Добавьте его в виртуальный гараж'),
    builder: (_) => const _AddBikeForm(),
  );
}

class _AddBikeForm extends ConsumerStatefulWidget {
  const _AddBikeForm();

  @override
  ConsumerState<_AddBikeForm> createState() => _AddBikeFormState();
}

class _AddBikeFormState extends ConsumerState<_AddBikeForm> {
  final _brand = TextEditingController();
  final _model = TextEditingController();
  final _name = TextEditingController();
  final _mileage = TextEditingController();
  final _plate = TextEditingController();
  final _notes = TextEditingController();
  int _year = DateTime.now().year;
  String? _error;

  @override
  void dispose() {
    _brand.dispose();
    _model.dispose();
    _name.dispose();
    _mileage.dispose();
    _plate.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _submit() {
    final brand = _brand.text.trim();
    final model = _model.text.trim();
    if (brand.isEmpty && model.isEmpty && _name.text.trim().isEmpty) {
      setState(() => _error = tr('Укажите марку и модель или название мотоцикла'));
      return;
    }
    final bike = ref
        .read(appControllerProvider.notifier)
        .addBike(
          name: _name.text,
          brand: brand,
          model: model,
          year: _year,
          mileageKm: parseInt(_mileage.text).clamp(0, 999999),
          plate: _plate.text,
          notes: _notes.text,
        );
    Navigator.of(context).pop();
    showSnack(context, tr('«{0}» в гараже · +10 XP', [bike.name]));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
         FieldLabel(tr('Марка')),
        TextField(
          controller: _brand,
          maxLength: 30,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            hintText: 'Yamaha',
            counterText: '',
          ),
        ),
         FieldLabel(tr('Модель')),
        TextField(
          controller: _model,
          maxLength: 30,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'MT-07', counterText: ''),
        ),
         FieldLabel(tr('Название в гараже'), hint: tr('необязательно')),
        TextField(
          controller: _name,
          maxLength: 40,
          textCapitalization: TextCapitalization.sentences,
          decoration:  InputDecoration(
            hintText: tr('Например: Малыш'),
            counterText: '',
          ),
        ),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   FieldLabel(tr('Год')),
                  SizedBox(
                    height: 46,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: 30,
                      separatorBuilder: (_, _) => const SizedBox(width: 6),
                      itemBuilder: (context, i) {
                        final y = DateTime.now().year - i;
                        final selected = y == _year;
                        return GestureDetector(
                          onTap: () => setState(() => _year = y),
                          child: Container(
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppColors.orange
                                  : AppColors.cardHi,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: selected
                                    ? AppColors.orange
                                    : AppColors.stroke,
                              ),
                            ),
                            child: Text(
                              '$y',
                              style: AppText.mono(
                                13,
                                weight: FontWeight.w700,
                                color: selected ? Colors.white : AppColors.text,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   FieldLabel(tr('Пробег, км')),
                  TextField(
                    controller: _mileage,
                    keyboardType: TextInputType.number,
                    maxLength: 7,
                    decoration: const InputDecoration(
                      hintText: '12400',
                      counterText: '',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   FieldLabel(tr('Госномер'), hint: tr('если есть')),
                  TextField(
                    controller: _plate,
                    maxLength: 12,
                    textCapitalization: TextCapitalization.characters,
                    decoration:  InputDecoration(
                      hintText: tr('7777 МТ 77'),
                      counterText: '',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
         FieldLabel(tr('Заметки')),
        TextField(
          controller: _notes,
          maxLines: 2,
          maxLength: 200,
          decoration:  InputDecoration(
            hintText: tr('Цвет, особенности, что стоит проверить'),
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
          label: tr('Добавить в гараж · +10 XP'),
          icon: Icons.add_rounded,
          onPressed: _submit,
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            tr('Мотоцикл сохраняется в локальной базе на этом устройстве.'),
            textAlign: TextAlign.center,
            style: AppText.body(11.5, color: AppColors.textFaint, height: 1.4),
          ),
        ),
      ],
    );
  }
}
