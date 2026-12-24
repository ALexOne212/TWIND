import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models.dart';
import '../../state/app_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/kit.dart';
import 'voice_rooms_screen.dart' show RoomEqualizer;

import '../../core/l10n/l10n.dart';
class VoiceRoomScreen extends ConsumerWidget {
  const VoiceRoomScreen({super.key, required this.roomId});
  final String roomId;

  void _joinAttempt(BuildContext context, {required bool isHost}) {
    if (!AppConfig.hasLiveKit) {
      showSnack(
        context,
        tr('LiveKit не подключён: голосовой эфир в этой сборке недоступен'),
      );
    } else {
      showSnack(
        context,
        tr('Ключи LiveKit заданы, но клиент LiveKit ещё не подключён к коду — эфир недоступен'),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appControllerProvider);
    final room = state.rooms.where((r) => r.id == roomId).firstOrNull;
    if (room == null) {
      return  AppPage(
        title: tr('Голосовая комната'),
        child: AppEmpty(
          icon: Icons.graphic_eq_rounded,
          title: tr('Комната не найдена'),
          text: tr('Возможно, она была удалена.'),
        ),
      );
    }
    final host = state.riderById(room.hostId);
    final speakers = room.participantIds
        .map(state.riderById)
        .whereType<Rider>()
        .toList();
    final club = room.clubId == null
        ? null
        : state.clubs.where((c) => c.id == room.clubId).firstOrNull;
    final isMine = room.hostId == state.me.id;
    final accent = room.isLive ? AppColors.purple : AppColors.textDim;

    return AppPage(
      title: tr('Голосовая комната'),
      subtitle: room.isLive
          ? tr('В эфире · звук не передаётся')
          : tr('Не в эфире · локальная комната'),
      actions: [
        RoundIconButton(
          icon: Icons.ios_share_rounded,
          onTap: () {
            Clipboard.setData(
              ClipboardData(
                text: tr('{0} · голосовая комната TWIND', [room.title]),
              ),
            );
            showSnack(context, tr('Название комнаты скопировано'));
          },
        ),
      ],
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: SizedBox(
              height: 196,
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
                          Colors.black.withValues(alpha: 0.12),
                          Colors.transparent,
                          AppColors.bg.withValues(alpha: 0.93),
                        ],
                        stops: const [0.0, 0.4, 1.0],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 14,
                    top: 14,
                    child: Row(
                      children: [
                        StatusPill(
                          room.isLive ? tr('В ЭФИРЕ') : tr('НЕ В ЭФИРЕ'),
                          color: accent,
                          icon: room.isLive
                              ? Icons.graphic_eq_rounded
                              : Icons.mic_off_outlined,
                        ),
                        if (room.isLive) ...[
                          const SizedBox(width: 10),
                          RoomEqualizer(color: Colors.white, height: 18),
                        ],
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
                          room.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.display(
                            21,
                            weight: FontWeight.w800,
                            letterSpacing: -0.4,
                          ),
                        ),
                        if (room.topic.isNotEmpty) ...[
                          const SizedBox(height: 5),
                          Text(
                            room.topic,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.body(
                              13,
                              color: AppColors.textDim,
                              weight: FontWeight.w600,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (club != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TileCard(
                leading: const IconOrb(
                  icon: Icons.groups_2_rounded,
                  color: AppColors.orange,
                  size: 38,
                ),
                title: club.name,
                subtitle: tr('Комната клуба · открыть профиль клуба'),
                onTap: () => context.push('/club/${club.id}'),
              ),
            ),
           InfoBanner(
            icon: Icons.mic_off_outlined,
            color: AppColors.purple,
            title: tr('LiveKit не подключён'),
            text: tr('Голосовой эфир не идёт: сервер LiveKit не подключён, микрофон не запрашивается и звук никуда не передаётся.'),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: StatTile(
                  value: '${room.listeners}',
                  label: tr('Слушателей'),
                  icon: Icons.headphones_rounded,
                  accent: accent,
                  compact: true,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatTile(
                  value: '${speakers.length}',
                  label: tr('На сцене'),
                  icon: Icons.record_voice_over_rounded,
                  accent: AppColors.info,
                  compact: true,
                ),
              ),
            ],
          ),
           SectionHeader(
            title: tr('На сцене'),
            icon: Icons.mic_none_rounded,
            padding: EdgeInsets.fromLTRB(4, 20, 4, 10),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: TileCard(
              leading: RiderAvatar(
                rider: host,
                size: 44,
                ring: true,
                onTap: host == null
                    ? null
                    : () => context.push('/user/${host.id}'),
              ),
              title: host?.name ?? tr('Райдер'),
              subtitle:
                  tr('Ведущий комнаты'),
              trailing:  StatusPill(
                tr('Ведущий'),
                color: AppColors.orange,
                icon: Icons.star_rounded,
              ),
            ),
          ),
          if (speakers.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                tr('Других участников на сцене пока нет.'),
                style: AppText.body(13, color: AppColors.textDim),
              ),
            )
          else
            for (final s in speakers)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: TileCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  leading: RiderAvatar(
                    rider: s,
                    size: 38,
                    showOnline: true,
                    onTap: () => context.push('/user/${s.id}'),
                  ),
                  title: s.name,
                  subtitle:
                      tr('райдер{0}', [s.bike.isEmpty ? '' : ' · ${s.bike}']),
                  trailing: const Icon(
                    Icons.mic_off_outlined,
                    size: 18,
                    color: AppColors.textFaint,
                  ),
                ),
              ),
          const SizedBox(height: 10),
          PrimaryButton(
            label: room.isLive
                ? (isMine ? tr('Завершить эфир') : tr('Слушать эфир'))
                : tr('Выйти в эфир'),
            icon: room.isLive ? Icons.headphones_rounded : Icons.mic_rounded,
            gradient: AppColors.purpleGradient,
            onPressed: () => _joinAttempt(context, isHost: isMine),
          ),
          const SizedBox(height: 10),
          GhostButton(
            label: tr('Проверить настройки подключения'),
            icon: Icons.settings_ethernet_rounded,
            onPressed: () {
              showAppDialogInfo(
                context,
                title: tr('Подключение эфира'),
                lines: [
                  tr('LiveKit URL в сборке: {0}.', [AppConfig.hasLiveKit ? tr('задан') : tr('не задан')]),
                  tr('Supabase в сборке: {0}.', [AppConfig.hasSupabase ? tr('настройки заданы, общение не подключено') : tr('не подключён')]),
                  tr('Голосовой клиент LiveKit в коде ещё не подключён, поэтому эфир не запускается даже при заданных ключах.'),
                  tr('Комната «{0}» сохранена на этом устройстве.', [room.title]),
                ],
                note: tr('Без подключённого LiveKit кнопка входа в эфир никогда не делает вид, что вы в звонке.'),
              );
            },
          ),
          const SizedBox(height: 12),
          Text(
            room.isLive
                ? tr('Эфир появится после подключения сервера LiveKit.')
                : tr('Комната сохранена в локальной базе. Она не в эфире и не видна другим райдерам.'),
            textAlign: TextAlign.center,
            style: AppText.body(11.5, color: AppColors.textFaint, height: 1.4),
          ),
        ],
      ),
    );
  }
}

/// Simple info dialog with bullet lines and a closing button.
Future<void> showAppDialogInfo(
  BuildContext context, {
  required String title,
  required List<String> lines,
  String? note,
}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
        side: const BorderSide(color: AppColors.stroke),
      ),
      backgroundColor: AppColors.card,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppText.display(18, weight: FontWeight.w700)),
            const SizedBox(height: 12),
            for (final l in lines)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 7, right: 8),
                      child: Icon(
                        Icons.circle,
                        size: 5,
                        color: AppColors.purple,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        l,
                        style: AppText.body(
                          13.5,
                          color: AppColors.text.withValues(alpha: 0.9),
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (note != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  note,
                  style: AppText.body(
                    12,
                    color: AppColors.textFaint,
                    height: 1.4,
                  ),
                ),
              ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: GhostButton(
                label: tr('Понятно'),
                onPressed: () => Navigator.of(ctx).pop(),
                height: 46,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
