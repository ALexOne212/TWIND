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

import '../../core/l10n/l10n.dart';
class BikeDetailScreen extends ConsumerWidget {
  const BikeDetailScreen({super.key, required this.bikeId});
  final String bikeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appControllerProvider);
    final ctrl = ref.read(appControllerProvider.notifier);
    final bike = state.bikes.where((b) => b.id == bikeId).firstOrNull;
    if (bike == null) {
      return  AppPage(
        title: tr('Мотоцикл'),
        child: AppEmpty(
          icon: Icons.two_wheeler_rounded,
          title: tr('Мотоцикл не найден'),
          text: tr('Возможно, он был удалён из гаража.'),
        ),
      );
    }
    final items = state.maintenance.where((m) => m.bikeId == bike.id).toList()
      ..sort((a, b) {
        if (a.done != b.done) return a.done ? 1 : -1;
        return (a.dueKm ?? 1 << 30).compareTo(b.dueKm ?? 1 << 30);
      });
    final pending = items.where((m) => !m.done).length;

    return AppPage(
      title: tr('Мотоцикл'),
      subtitle: bike.plate.isEmpty
          ? '${bike.brand} ${bike.model}'.trim()
          : bike.plate,
      actions: [
        RoundIconButton(
          icon: Icons.add_rounded,
          color: Colors.white,
          background: AppColors.orange,
          onTap: () => _openAddMaintenanceSheet(context, bike),
        ),
      ],
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: SizedBox(
              height: 190,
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
                          Colors.black.withValues(alpha: 0.08),
                          Colors.transparent,
                          AppColors.bg.withValues(alpha: 0.9),
                        ],
                        stops: const [0.0, 0.45, 1.0],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 14,
                    top: 14,
                    child: Row(
                      children: [
                        StatusPill(
                          tr('гараж TWIND'),
                          color: AppColors.green,
                          icon: Icons.garage_outlined,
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
                          bike.name,
                          style: AppText.display(
                            24,
                            weight: FontWeight.w800,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${bike.brand} ${bike.model} · ${bike.year}'.trim(),
                          style: AppText.body(
                            13,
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
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: StatTile(
                  value: formatKm(bike.mileageKm.toDouble()),
                  label: tr('Пробег'),
                  icon: Icons.speed_rounded,
                  accent: AppColors.green,
                  compact: true,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatTile(
                  value: '$pending',
                  label: tr('Работ в плане'),
                  icon: Icons.build_rounded,
                  accent: AppColors.warning,
                  compact: true,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatTile(
                  value: '${items.length - pending}',
                  label: tr('Выполнено'),
                  icon: Icons.task_alt_rounded,
                  accent: AppColors.info,
                  compact: true,
                ),
              ),
            ],
          ),
          if (bike.notes.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.stroke),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.sticky_note_2_outlined,
                    size: 18,
                    color: AppColors.textDim,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      bike.notes,
                      style: AppText.body(
                        13.5,
                        color: AppColors.text.withValues(alpha: 0.9),
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          SectionHeader(
            title: tr('Обслуживание и напоминания'),
            icon: Icons.event_note_rounded,
            padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
            actionLabel: tr('Добавить'),
            onAction: () => _openAddMaintenanceSheet(context, bike),
          ),
          if (items.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.stroke),
              ),
              child: Column(
                children: [
                  const IconOrb(
                    icon: Icons.build_circle_outlined,
                    color: AppColors.warning,
                    size: 48,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    tr('План ТО пока пуст'),
                    style: AppText.body(14.5, weight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tr('Добавьте замену масла, цепь, шины или страховку — TWIND напомнит о сроке в приложении. За выполненную работу +{0} XP.', [Xp.maintenanceDone]),
                    textAlign: TextAlign.center,
                    style: AppText.body(
                      12.5,
                      color: AppColors.textDim,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            )
          else
            for (final m in items)
              _MaintenanceTile(
                item: m,
                bike: bike,
                onToggle: () => _toggle(context, ctrl, m),
                onDelete: () => _delete(context, ctrl, m),
              ),
          const SizedBox(height: 18),
           InfoBanner(
            icon: Icons.safety_check_rounded,
            color: AppColors.info,
            title: tr('Напоминания — не диагноз'),
            text: tr('Сроки в плане вы задаёте сами. Сверяйтесь с сервисной книжкой мотоцикла и осматривайте технику перед каждым выездом.'),
          ),
          const SizedBox(height: 14),
          GhostButton(
            label: tr('Удалить мотоцикл из гаража'),
            icon: Icons.delete_outline_rounded,
            color: AppColors.danger,
            borderColor: AppColors.danger.withValues(alpha: 0.35),
            onPressed: () async {
              final ok = await showConfirm(
                context,
                title: tr('Удалить «{0}»?', [bike.name]),
                message: tr('Мотоцикл и все его напоминания о ТО будут удалены с устройства.'),
                confirmLabel: tr('Удалить'),
                destructive: true,
              );
              if (ok) {
                ctrl.deleteBike(bike.id);
                if (context.mounted) context.pop();
              }
            },
          ),
        ],
      ),
    );
  }

  void _toggle(BuildContext context, AppController ctrl, MaintenanceItem m) {
    ctrl.toggleMaintenanceDone(m.id);
    showSnack(
      context,
      m.done
          ? tr('«{0}» отмечено выполненным · +{1} XP', [m.title, Xp.maintenanceDone])
          : tr('Работа возвращена в план'),
    );
  }

  Future<void> _delete(
    BuildContext context,
    AppController ctrl,
    MaintenanceItem m,
  ) async {
    final ok = await showConfirm(
      context,
      title: tr('Удалить напоминание?'),
      message: tr('«{0}» больше не появится в плане обслуживания.', [m.title]),
      confirmLabel: tr('Удалить'),
      destructive: true,
    );
    if (ok) ctrl.deleteMaintenance(m.id);
  }
}

class _MaintenanceTile extends StatelessWidget {
  const _MaintenanceTile({
    required this.item,
    required this.bike,
    required this.onToggle,
    required this.onDelete,
  });
  final MaintenanceItem item;
  final Bike bike;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final overdue =
        !item.done && item.dueKm != null && item.dueKm! <= bike.mileageKm;
    final color = item.done
        ? AppColors.green
        : (overdue ? AppColors.danger : AppColors.warning);
    final due = <String>[
      if (item.dueKm != null) tr('к {0} км', [item.dueKm]),
      if (item.dueDate != null) tr('до {0}', [formatDate(item.dueDate!)]),
    ].join(' · ');
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: item.done
              ? AppColors.green.withValues(alpha: 0.25)
              : (overdue
                    ? AppColors.danger.withValues(alpha: 0.4)
                    : AppColors.stroke),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: onToggle,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.only(top: 2, right: 10),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: item.done ? AppColors.green : Colors.transparent,
                  border: Border.all(
                    color: item.done ? AppColors.green : AppColors.strokeStrong,
                    width: 2,
                  ),
                ),
                child: item.done
                    ? const Icon(
                        Icons.check_rounded,
                        size: 18,
                        color: AppColors.bg,
                      )
                    : null,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style:
                      AppText.body(
                        14.5,
                        weight: FontWeight.w800,
                        color: item.done ? AppColors.textDim : AppColors.text,
                      ).copyWith(
                        decoration: item.done
                            ? TextDecoration.lineThrough
                            : TextDecoration.none,
                        decorationColor: AppColors.textFaint,
                      ),
                ),
                if (item.note.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      item.note,
                      style: AppText.body(
                        12.5,
                        color: AppColors.textDim,
                        height: 1.35,
                      ),
                    ),
                  ),
                const SizedBox(height: 7),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (item.done)
                       StatusPill(
                        tr('Выполнено'),
                        color: AppColors.green,
                        icon: Icons.task_alt_rounded,
                      )
                    else if (overdue)
                      StatusPill(
                        tr('Пробег превышен · {0}', [due]),
                        color: AppColors.danger,
                        icon: Icons.warning_amber_rounded,
                      )
                    else if (due.isNotEmpty)
                      StatusPill(
                        due,
                        color: color,
                        icon: Icons.schedule_rounded,
                      )
                    else
                       StatusPill(
                        tr('Без срока'),
                        color: AppColors.textDim,
                        icon: Icons.event_busy_rounded,
                      ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onDelete,
            icon: const Icon(
              Icons.close_rounded,
              size: 18,
              color: AppColors.textFaint,
            ),
            tooltip: tr('Удалить'),
          ),
        ],
      ),
    );
  }
}

Future<void> _openAddMaintenanceSheet(BuildContext context, Bike bike) {
  return showAppSheet<void>(
    context,
    title: tr('Новое напоминание'),
    subtitle: tr('{0} · пробег {1}', [bike.name, formatKm(bike.mileageKm.toDouble())]),
    builder: (_) => _AddMaintenanceForm(bike: bike),
  );
}

class _AddMaintenanceForm extends ConsumerStatefulWidget {
  const _AddMaintenanceForm({required this.bike});
  final Bike bike;

  @override
  ConsumerState<_AddMaintenanceForm> createState() =>
      _AddMaintenanceFormState();
}

class _AddMaintenanceFormState extends ConsumerState<_AddMaintenanceForm> {
  static List<String> get _presets => <String>[
    tr('Замена масла и фильтра'),
    tr('Проверка и смазка цепи'),
    tr('Замена шин'),
    tr('Тормозные колодки'),
    tr('Воздушный фильтр'),
    tr('Свечи зажигания'),
    tr('Проверка аккумулятора'),
    tr('Страховка и документы'),
  ];

  final _title = TextEditingController();
  final _note = TextEditingController();
  final _dueKm = TextEditingController();
  DateTime? _dueDate;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    _dueKm.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? now.add(const Duration(days: 14)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 730)),
      helpText: tr('Срок выполнения'),
      cancelText: tr('Отмена'),
      confirmText: tr('Выбрать'),
    );
    if (picked != null) setState(() => _dueDate = picked);
  }

  void _submit() {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _error = tr('Укажите работу или событие'));
      return;
    }
    final dueKmText = _dueKm.text.trim();
    final dueKm = dueKmText.isEmpty ? null : parseInt(dueKmText);
    if (dueKm != null && dueKm <= 0) {
      setState(() => _error = tr('Пробег должен быть больше нуля'));
      return;
    }
    final item = ref
        .read(appControllerProvider.notifier)
        .addMaintenance(
          bikeId: widget.bike.id,
          title: title,
          note: _note.text,
          dueKm: dueKm,
          dueDate: _dueDate,
        );
    Navigator.of(context).pop();
    showSnack(context, tr('Напоминание «{0}» создано', [item.title]));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
         FieldLabel(tr('Быстрый выбор')),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final p in _presets)
              TagPill(
                p,
                icon: _title.text == p ? Icons.check_rounded : null,
                color: AppColors.orange,
                filled: _title.text == p,
                onTap: () => setState(() {
                  _title.text = p;
                  _error = null;
                }),
              ),
          ],
        ),
         FieldLabel(tr('Название')),
        TextField(
          controller: _title,
          maxLength: 60,
          textCapitalization: TextCapitalization.sentences,
          decoration:  InputDecoration(
            hintText: tr('Например: Замена масла'),
            counterText: '',
          ),
        ),
         FieldLabel(tr('Заметка'), hint: tr('масло, фильтр, артикулы')),
        TextField(
          controller: _note,
          maxLines: 2,
          maxLength: 200,
          decoration:  InputDecoration(
            hintText: tr('Что купить и на что обратить внимание'),
            counterText: '',
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   FieldLabel(tr('К пробегу, км'), hint: tr('необяз.')),
                  TextField(
                    controller: _dueKm,
                    keyboardType: TextInputType.number,
                    maxLength: 7,
                    decoration: InputDecoration(
                      hintText: '${widget.bike.mileageKm + 1000}',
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
                   FieldLabel(tr('Или к дате')),
                  GestureDetector(
                    onTap: _pickDate,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      height: 54,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: _dueDate != null
                              ? AppColors.orange.withValues(alpha: 0.5)
                              : AppColors.stroke,
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.event_rounded,
                            size: 18,
                            color: AppColors.orange,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _dueDate == null
                                  ? tr('Выбрать')
                                  : formatDate(_dueDate!),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.body(
                                13.5,
                                weight: FontWeight.w700,
                                color: _dueDate == null
                                    ? AppColors.textFaint
                                    : AppColors.text,
                              ),
                            ),
                          ),
                          if (_dueDate != null)
                            GestureDetector(
                              onTap: () => setState(() => _dueDate = null),
                              child: const Icon(
                                Icons.close_rounded,
                                size: 16,
                                color: AppColors.textDim,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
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
          label: tr('Создать напоминание'),
          icon: Icons.notifications_active_outlined,
          onPressed: _submit,
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            tr('Напоминание появится в центре уведомлений приложения. Системный push придёт после подключения сервера.'),
            textAlign: TextAlign.center,
            style: AppText.body(11.5, color: AppColors.textFaint, height: 1.4),
          ),
        ),
      ],
    );
  }
}
