import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models.dart';
import '../../state/app_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/kit.dart';

import '../../core/l10n/l10n.dart';
class VoiceRoomsScreen extends ConsumerWidget {
  const VoiceRoomsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appControllerProvider);
    final live = state.rooms.where((r) => r.isLive).toList();
    final offline = state.rooms.where((r) => !r.isLive).toList();

    return AppPage(
      title: 'TWIND VOICE',
      subtitle: tr('Комнаты клубов и сборов · эфир не подключён'),
      showBack: false,
      actions: [
        RoundIconButton(
          icon: Icons.add_rounded,
          color: Colors.white,
          background: AppColors.orange,
          onTap: () => showAppSheet<void>(
            context,
            title: tr('Создать комнату'),
            subtitle: tr('Комната сохранится на устройстве'),
            builder: (sheetCtx) => _CreateRoomForm(
              onCreated: (room) {
                Navigator.of(sheetCtx).pop();
                context.push('/voice/${room.id}');
              },
            ),
          ),
        ),
      ],
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
           InfoBanner(
            icon: Icons.mic_off_outlined,
            color: AppColors.purple,
            title: tr('Голосовой эфир не подключён'),
            text: tr('Для передачи звука нужен сервер LiveKit (ключи не заданы). Комнаты и их настройки сохраняются на устройстве.'),
          ),
           SectionHeader(
            title: tr('В эфире'),
            icon: Icons.graphic_eq_rounded,
            padding: EdgeInsets.fromLTRB(4, 20, 4, 10),
          ),
          if (live.isEmpty)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.stroke),
              ),
              child: Text(
                tr('Сейчас в эфире нет комнат. Создайте свою — она появится в разделе «Мои комнаты».'),
                style: AppText.body(13, color: AppColors.textDim),
              ),
            )
          else
            for (final r in live) _RoomCard(room: r),
          if (offline.isNotEmpty) ...[
             SectionHeader(
              title: tr('Мои комнаты · не в эфире'),
              icon: Icons.radio_button_unchecked_rounded,
              padding: EdgeInsets.fromLTRB(4, 18, 4, 10),
            ),
            for (final r in offline) _RoomCard(room: r),
          ],
          const SizedBox(height: 8),
           InfoBanner(
            icon: Icons.key_outlined,
            color: AppColors.info,
            title: tr('Как включится эфир'),
            text: tr('После развёртывания Supabase токены доступа будет выдавать Edge Function, а аудио пойдёт через LiveKit-сервер. URL задаётся при сборке через --dart-define=LIVEKIT_URL=… Без этих ключей кнопка входа в эфир честно сообщает, что подключение недоступно.'),
          ),
        ],
      ),
    );
  }
}

class _RoomCard extends StatelessWidget {
  const _RoomCard({required this.room});
  final VoiceRoom room;

  @override
  Widget build(BuildContext context) {
    final state = ProviderScope.containerOf(context)
        .read(appControllerProvider);
    final host = state.riderById(room.hostId);
    final speakers = room.participantIds
        .map(state.riderById)
        .whereType<Rider>()
        .toList();
    final accent = room.isLive ? AppColors.purple : AppColors.textDim;
    return GestureDetector(
      onTap: () => context.push('/voice/${room.id}'),
      behavior: HitTestBehavior.opaque,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(
            color: room.isLive
                ? AppColors.purple.withValues(alpha: 0.35)
                : AppColors.stroke,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 124,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CoverImage(asset: room.coverAsset),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.15),
                          AppColors.card.withValues(alpha: 0.3),
                          AppColors.card.withValues(alpha: 0.98),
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
                          room.isLive ? tr('В ЭФИРЕ') : tr('НЕ В ЭФИРЕ'),
                          color: room.isLive
                              ? AppColors.purple
                              : AppColors.textDim,
                          icon: room.isLive
                              ? Icons.graphic_eq_rounded
                              : Icons.mic_off_outlined,
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 14,
                    right: 14,
                    bottom: 10,
                    child: Row(
                      children: [
                        RiderAvatar(rider: host, size: 30),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            tr('{0} · ведущий', [host?.name ?? tr('Райдер')]),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.body(
                              12,
                              color: AppColors.text.withValues(alpha: 0.9),
                              weight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Icon(Icons.headphones_rounded, size: 14, color: accent),
                        const SizedBox(width: 4),
                        Text(
                          '${room.listeners}',
                          style: AppText.body(
                            12,
                            color: AppColors.text,
                            weight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    room.title,
                    style: AppText.display(16, weight: FontWeight.w700),
                  ),
                  if (room.topic.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      room.topic,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(
                        13,
                        color: AppColors.textDim,
                        height: 1.4,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      SizedBox(
                        height: 30,
                        width: (speakers.length.clamp(1, 5) * 22 + 8)
                            .toDouble(),
                        child: Stack(
                          children: [
                            for (
                              var i = 0;
                              i < speakers.length.clamp(0, 5);
                              i++
                            )
                              Positioned(
                                left: i * 20.0,
                                child: Container(
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColors.card,
                                      width: 2,
                                    ),
                                  ),
                                  child: RiderAvatar(
                                    rider: speakers[i],
                                    size: 28,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          tr('{0} на сцене', [room.participantIds.length]),
                          style: AppText.body(
                            12,
                            color: AppColors.textDim,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: accent.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Text(
                          room.isLive ? tr('Открыть') : tr('Подробнее'),
                          style: AppText.body(
                            12.5,
                            weight: FontWeight.w800,
                            color: room.isLive
                                ? AppColors.purple
                                : AppColors.text,
                          ),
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
    );
  }
}

class _CreateRoomForm extends ConsumerStatefulWidget {
  const _CreateRoomForm({required this.onCreated});
  final ValueChanged<VoiceRoom> onCreated;

  @override
  ConsumerState<_CreateRoomForm> createState() => _CreateRoomFormState();
}

class _CreateRoomFormState extends ConsumerState<_CreateRoomForm> {
  final _title = TextEditingController();
  final _topic = TextEditingController();
  String? _clubId;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _topic.dispose();
    super.dispose();
  }

  void _submit() {
    if (_title.text.trim().length < 3) {
      setState(
        () => _error = tr('Придумайте название комнате (минимум 3 символа)'),
      );
      return;
    }
    final room = ref
        .read(appControllerProvider.notifier)
        .createVoiceRoom(
          title: _title.text,
          topic: _topic.text,
          clubId: _clubId,
        );
    showSnack(context, tr('Комната сохранена локально · эфир не ведётся'));
    widget.onCreated(room);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
         InfoBanner(
          icon: Icons.mic_off_outlined,
          color: AppColors.purple,
          title: tr('Комната без эфира'),
          text: tr('LiveKit не подключён, поэтому создать можно только локальную комнату-заготовку. Она появится в списке с пометкой «не в эфире».'),
        ),
         FieldLabel(tr('Название комнаты')),
        TextField(
          controller: _title,
          maxLength: 60,
          textCapitalization: TextCapitalization.sentences,
          decoration:  InputDecoration(
            hintText: tr('Например: Разбор маршрута выходных'),
            counterText: '',
          ),
        ),
         FieldLabel(tr('Тема'), hint: tr('о чём поговорим')),
        TextField(
          controller: _topic,
          maxLines: 2,
          maxLength: 200,
          textCapitalization: TextCapitalization.sentences,
          decoration:  InputDecoration(
            hintText: tr('Вопросы, маршрут, экипировка'),
            counterText: '',
          ),
        ),
         FieldLabel(tr('Клуб'), hint: tr('необязательно')),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            TagPill(
              tr('Без клуба'),
              icon: Icons.groups_outlined,
              color: AppColors.textDim,
              filled: _clubId == null,
              onTap: () => setState(() => _clubId = null),
            ),
            for (final c in state.clubs.where((c) => c.joined))
              TagPill(
                c.name,
                icon: Icons.groups_2_rounded,
                color: AppColors.orange,
                filled: _clubId == c.id,
                onTap: () => setState(() => _clubId = c.id),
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
          label: tr('Создать комнату'),
          icon: Icons.add_rounded,
          onPressed: _submit,
        ),
      ],
    );
  }
}

/// Small decorative equalizer shown in room headers while a room is "live".
class RoomEqualizer extends StatefulWidget {
  const RoomEqualizer({
    super.key,
    this.color = AppColors.purple,
    this.height = 18,
  });
  final Color color;
  final double height;

  @override
  State<RoomEqualizer> createState() => _RoomEqualizerState();
}

class _RoomEqualizerState extends State<RoomEqualizer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          for (var i = 0; i < 4; i++)
            Container(
              width: 3,
              height:
                  widget.height *
                  (0.35 +
                      0.65 *
                          ((i.isEven ? _c.value : 1 - _c.value) * 0.85 + 0.1)),
              margin: const EdgeInsets.symmetric(horizontal: 1.5),
              decoration: BoxDecoration(
                color: widget.color,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
        ],
      ),
    );
  }
}
