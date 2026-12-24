import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../state/app_controller.dart';
import '../../widgets/common.dart';

import '../../core/l10n/l10n.dart';
List<String> get _reasons => <String>[
  tr('Спам или реклама'),
  tr('Оскорбления и агрессия'),
  tr('Призывы к превышению скорости или опасному вождению'),
  tr('Мошенничество'),
  tr('Неуместный контент'),
  tr('Другое'),
];

/// Report bottom sheet. Reports are stored locally and marked as pending
/// moderation until the Supabase backend is connected (no fake "sent" state).
Future<void> showReportSheet(
  BuildContext context, {
  required String targetType,
  String? targetId,
  String targetLabel = '',
}) {
  return showAppSheet<void>(
    context,
    title: tr('Жалоба'),
    subtitle: targetLabel.isEmpty ? tr('Модерация TWIND') : targetLabel,
    builder: (sheetCtx) =>
        _ReportForm(targetType: targetType, targetId: targetId ?? ''),
  );
}

class _ReportForm extends ConsumerStatefulWidget {
  const _ReportForm({required this.targetType, required this.targetId});
  final String targetType;
  final String targetId;

  @override
  ConsumerState<_ReportForm> createState() => _ReportFormState();
}

class _ReportFormState extends ConsumerState<_ReportForm> {
  String _reason = _reasons.first;
  final _comment = TextEditingController();

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  String get _typeLabel {
    switch (widget.targetType) {
      case 'rider':
        return tr('профиль райдера');
      case 'place':
        return tr('место');
      case 'message':
        return tr('сообщение');
      case 'club':
        return tr('клуб');
      case 'route':
        return tr('маршрут');
      case 'help':
        return tr('просьбу о помощи');
      default:
        return tr('публикация');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
         InfoBanner(
          icon: Icons.shield_outlined,
          color: AppColors.purple,
          title: tr('Жалоба сохраняется на устройстве'),
          text: tr('Сервер модерации ещё не подключён, поэтому жалоба получит статус «ожидает отправки». Она не отправляется в сеть и не удаляет контент автоматически.'),
        ),
        const SizedBox(height: 8),
        for (final r in _reasons)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => _reason = r),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: _reason == r
                      ? AppColors.orange.withValues(alpha: 0.12)
                      : AppColors.cardHi,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _reason == r
                        ? AppColors.orange.withValues(alpha: 0.65)
                        : AppColors.stroke,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _reason == r
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_unchecked_rounded,
                      size: 20,
                      color: _reason == r
                          ? AppColors.orange
                          : AppColors.textDim,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        r,
                        style: AppText.body(14, weight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: 16),
        TextField(
          controller: _comment,
          maxLines: 3,
          maxLength: 400,
          decoration:  InputDecoration(
            hintText: tr('Комментарий для модератора (необязательно)'),
          ),
          style: AppText.body(14),
        ),
        const SizedBox(height: 8),
        PrimaryButton(
          label: tr('Отправить жалобу'),
          icon: Icons.flag_outlined,
          onPressed: () {
            ref
                .read(appControllerProvider.notifier)
                .submitReport(
                  targetType: widget.targetType,
                  targetId: widget.targetId,
                  reason: _reason,
                  comment: _comment.text,
                );
            Navigator.of(context).pop();
            showSnack(
              context,
              tr('Жалоба на {0} сохранена и ожидает отправки модератору', [_typeLabel]),
            );
          },
        ),
      ],
    );
  }
}
