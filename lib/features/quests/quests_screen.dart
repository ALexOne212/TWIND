import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/location_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/geo.dart';
import '../../data/models.dart';
import '../../state/app_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/icons.dart';
import '../../widgets/kit.dart';
import '../../widgets/ride_map.dart';

import '../../core/l10n/l10n.dart';
class QuestsScreen extends ConsumerStatefulWidget {
  const QuestsScreen({super.key});

  @override
  ConsumerState<QuestsScreen> createState() => _QuestsScreenState();
}

class _QuestsScreenState extends ConsumerState<QuestsScreen> {
  int _tab = 0;
  static const _types = ['daily', 'team', 'photo'];
  static List<String> get _titles => [tr('Ежедневные'), tr('Командные'), tr('Фото-квесты')];

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    final ctrl = ref.read(appControllerProvider.notifier);
    final type = _types[_tab];
    final quests = state.quests.where((q) => q.type == type).toList();
    final all = state.quests;
    final doneCount = all.where((q) => q.isDone).length;
    final claimable = all.where((q) => q.isDone && !q.claimed).length;
    final availableXp = all
        .where((q) => q.isDone && !q.claimed)
        .fold<int>(0, (a, q) => a + q.xp);

    return AppPage(
      title: 'TWIND QUEST',
      subtitle: tr('Цели и TWIND POINTS · без наград за скорость'),
      showBack: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(0, 4, 0, 28),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: LevelProgress(xp: state.me.xp, compact: true),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: StatTile(
                    value: tr('{0} из {1}', [doneCount, all.length]),
                    label: tr('Квестов выполнено'),
                    icon: Icons.flag_circle_outlined,
                    accent: AppColors.green,
                    compact: true,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: StatTile(
                    value: '$availableXp XP',
                    label: claimable > 0
                        ? tr('Можно забрать ({0})', [claimable])
                        : tr('Наград к получению нет'),
                    icon: Icons.redeem_rounded,
                    accent: AppColors.orange,
                    compact: true,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedTabs(
              labels: _titles,
              index: _tab,
              onChanged: (i) => setState(() => _tab = i),
            ),
          ),
          const SizedBox(height: 12),
          if (type == 'photo')
             Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: InfoBanner(
                icon: Icons.photo_camera_back_outlined,
                color: AppColors.purple,
                title: tr('Фото-квесты: только после остановки'),
                text: tr('Квест засчитывается, когда вы подтвердили полную остановку в безопасном месте и ваша позиция внутри геозоны. Проверка идёт на устройстве; фото никуда не загружается.'),
              ),
            ),
          if (quests.isEmpty)
             AppEmpty(
              icon: Icons.emoji_events_outlined,
              title: tr('Здесь пока нет квестов'),
              text: tr('Новые задания появятся в следующих обновлениях.'),
            )
          else
            for (final q in quests)
              _QuestCard(
                quest: q,
                onClaim: () {
                  final ok = ctrl.claimQuest(q.id);
                  if (ok) {
                    showSnack(context, tr('Награда получена: +{0} XP', [q.xp]));
                  } else {
                    showSnack(
                      context,
                      tr('Награда уже получена или квест ещё не выполнен'),
                    );
                  }
                },
                onPhoto: () => showAppSheet<void>(
                  context,
                  title: q.title,
                  subtitle: tr('Проверка остановки и геозоны'),
                  builder: (_) => _PhotoQuestSheet(quest: q),
                ),
              ),
           Padding(
            padding: EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: InfoBanner(
              icon: Icons.safety_check_rounded,
              color: AppColors.green,
              title: tr('Правила наград'),
              text: tr('XP даётся за участие, исследование, взаимовыручку и безопасную езду. Скорость, риск и «кто быстрее» никогда не поощряются.'),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuestCard extends StatelessWidget {
  const _QuestCard({
    required this.quest,
    required this.onClaim,
    required this.onPhoto,
  });
  final Quest quest;
  final VoidCallback onClaim;
  final VoidCallback onPhoto;

  @override
  Widget build(BuildContext context) {
    final isPhoto = quest.type == 'photo';
    final color = isPhoto
        ? AppColors.purple
        : (quest.type == 'team' ? AppColors.info : AppColors.orange);
    final claimed = quest.claimed;
    final done = quest.isDone;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: done ? color.withValues(alpha: 0.45) : AppColors.stroke,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconOrb(
                icon: questIcon(quest.iconKey),
                color: color,
                size: 46,
                filled: claimed,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      quest.title,
                      style: AppText.body(
                        15,
                        weight: FontWeight.w800,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      quest.description,
                      style: AppText.body(
                        12.5,
                        color: AppColors.textDim,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusPill(
                '+${quest.xp} XP',
                color: AppColors.orange,
                icon: Icons.bolt_rounded,
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (isPhoto && quest.pos != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  height: 150,
                  decoration: BoxDecoration(
                    color: AppColors.bgSoft,
                    border: Border.all(color: AppColors.stroke),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: RideMap(
                          bounds: GeoBounds.fromPoints([
                            quest.pos!,
                            quest.pos!,
                          ], pad: 1.0),
                          fitAll: true,
                          interactive: false,
                          markers: [
                            RideMarker(
                              id: quest.id,
                              position: quest.pos!,
                              child: MapPin(
                                icon: Icons.photo_camera_rounded,
                                color: color,
                                size: 42,
                                selected: true,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        left: 10,
                        bottom: 10,
                        child: StatusPill(
                          tr('Геозона · радиус {0} м', [quest.radiusM.round()]),
                          color: color,
                          icon: Icons.radar_rounded,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ProgressBar(
                      value: quest.target <= 0
                          ? 0
                          : quest.progress / quest.target,
                      color: color,
                      height: 7,
                    ),
                    const SizedBox(height: 5),
                    Text(
                      isPhoto
                          ? (done
                                ? tr('Геозона пройдена')
                                : tr('Остановка не подтверждена'))
                          : tr('Прогресс: {0} из {1}', [quest.progress, quest.target]),
                      style: AppText.body(
                        12,
                        color: AppColors.textDim,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (isPhoto)
            done
                ? Row(
                    children: [
                      const Icon(
                        Icons.verified_rounded,
                        color: AppColors.green,
                        size: 20,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          claimed
                              ? tr('Квест выполнен, награда получена')
                              : tr('Квест выполнен · награда зачислена'),
                          style: AppText.body(
                            13,
                            weight: FontWeight.w700,
                            color: AppColors.green,
                          ),
                        ),
                      ),
                    ],
                  )
                : GhostButton(
                    label: tr('Я на месте · проверить'),
                    icon: Icons.stop_circle_outlined,
                    color: color,
                    borderColor: color.withValues(alpha: 0.4),
                    onPressed: onPhoto,
                  )
          else if (claimed)
             Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.green,
                  size: 20,
                ),
                SizedBox(width: 6),
                Text(
                  tr('Награда получена'),
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.green,
                  ),
                ),
              ],
            )
          else if (done)
            PrimaryButton(
              label: tr('Забрать награду · +{0} XP', [quest.xp]),
              icon: Icons.redeem_rounded,
              height: 46,
              gradient: AppColors.greenGradient,
              textColor: AppColors.bg,
              onPressed: onClaim,
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: AppColors.cardHi,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.lock_clock_outlined,
                    size: 16,
                    color: AppColors.textDim,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      quest.type == 'team'
                          ? tr('Командный прогресс растёт от ваших реальных поездок, откликов и активности в клубе. Загляните в «Помощь» и на «Сборы».')
                          : (quest.type == 'photo'
                                ? tr('Подойдите к точке квеста, остановитесь и подтвердите проверку.')
                                : tr('Прогресс растёт автоматически: реальные поездки в TWIND RIDE и отклики в разделе «Помощь».')),
                      style: AppText.body(
                        12,
                        color: AppColors.textDim,
                        height: 1.35,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// On-device verification of a photo quest. Nothing is uploaded; the photo
/// itself is taken with the regular camera app and is not part of the check.
class _PhotoQuestSheet extends ConsumerStatefulWidget {
  const _PhotoQuestSheet({required this.quest});
  final Quest quest;

  @override
  ConsumerState<_PhotoQuestSheet> createState() => _PhotoQuestSheetState();
}

class _PhotoQuestSheetState extends ConsumerState<_PhotoQuestSheet> {
  final LocationService _loc = const LocationService();
  bool _stopped = false;
  bool _checking = false;
  _Result? _result;

  Future<void> _verify() async {
    if (!_stopped) {
      setState(
        () => _result =  _Result(
          false,
          tr('Сначала подтвердите полную остановку в безопасном месте.'),
        ),
      );
      return;
    }
    setState(() {
      _checking = true;
      _result = null;
    });
    final pos = await _loc.currentPosition();
    if (!mounted) return;
    if (pos == null) {
      setState(() {
        _checking = false;
        _result =  _Result(
          false,
          tr('GPS недоступен: нет разрешения или сигнала. Разрешите доступ к геолокации и попробуйте снова.'),
        );
      });
      return;
    }
    final res = ref
        .read(appControllerProvider.notifier)
        .completePhotoQuest(widget.quest.id, stopped: _stopped, position: pos);
    if (!mounted) return;
    String message;
    var success = false;
    switch (res.status) {
      case PhotoQuestStatus.ok:
        success = true;
        message =
            tr('Геозона пройдена: вы в {0} м от точки. Награда +{1} XP зачислена.', [res.distanceM.round(), res.xp]);
        break;
      case PhotoQuestStatus.tooFar:
        message =
            tr('До точки {0} м, а нужно быть в радиусе {1} м. Подойдите ближе, остановитесь и повторите.', [res.distanceM.round(), widget.quest.radiusM.round()]);
        break;
      case PhotoQuestStatus.alreadyDone:
        message = tr('Квест уже выполнен.');
        success = true;
        break;
      case PhotoQuestStatus.notStopped:
        message = tr('Без подтверждения остановки квест не засчитывается.');
        break;
      default:
        message = tr('Квест не найден.');
    }
    setState(() {
      _checking = false;
      _result = _Result(success, message, distanceM: res.distanceM);
    });
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.quest;
    final claimed = ref.watch(
      appControllerProvider.select(
        (s) =>
            s.quests.where((e) => e.id == q.id).firstOrNull?.claimed ?? false,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Container(
            height: 160,
            decoration: BoxDecoration(
              color: AppColors.bgSoft,
              border: Border.all(color: AppColors.stroke),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: RideMap(
                    bounds: GeoBounds.fromPoints([
                      q.pos ?? kCityCenter,
                      q.pos ?? kCityCenter,
                    ], pad: 0.9),
                    fitAll: true,
                    interactive: false,
                    markers: [
                      if (q.pos != null)
                        RideMarker(
                          id: 'q',
                          position: q.pos!,
                          child: const MapPin(
                            icon: Icons.photo_camera_rounded,
                            color: AppColors.purple,
                            size: 44,
                            selected: true,
                          ),
                        ),
                    ],
                  ),
                ),
                Positioned(
                  left: 10,
                  top: 10,
                  child: StatusPill(
                    tr('Радиус зачёта {0} м', [q.radiusM.round()]),
                    color: AppColors.purple,
                    icon: Icons.radar_rounded,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          q.description,
          style: AppText.body(13, color: AppColors.textDim, height: 1.45),
        ),
        const SizedBox(height: 14),
        Container(
          decoration: BoxDecoration(
            color: AppColors.cardHi,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: _stopped
                  ? AppColors.green.withValues(alpha: 0.5)
                  : AppColors.stroke,
            ),
          ),
          child: SwitchTile(
            icon: Icons.stop_circle_outlined,
            color: AppColors.green,
            title: tr('Я полностью остановился в безопасном месте'),
            subtitle: tr('Телефон в креплении или в руке на обочине, двигатель не требует внимания, вы не на проезжей части.'),
            value: _stopped,
            onChanged: claimed
                ? (_) {}
                : (v) => setState(() {
                    _stopped = v;
                    _result = null;
                  }),
          ),
        ),
        const SizedBox(height: 12),
        if (claimed)
           InfoBanner(
            icon: Icons.verified_rounded,
            color: AppColors.green,
            title: tr('Квест выполнен'),
            text: tr('Геозона пройдена, награда зачислена. Можно возвращаться к другим заданиям.'),
          )
        else ...[
          PrimaryButton(
            label: _checking ? tr('Проверяем позицию…') : tr('Проверить по GPS'),
            icon: Icons.gps_fixed_rounded,
            gradient: AppColors.purpleGradient,
            onPressed: _checking ? null : _verify,
          ),
          const SizedBox(height: 8),
          Text(
            tr('Проверка использует реальную позицию устройства. Остановку нужно подтвердить вручную.'),
            style: AppText.body(11.5, color: AppColors.textFaint, height: 1.4),
          ),
        ],
        if (_result != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: (_result!.success ? AppColors.green : AppColors.danger)
                  .withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: (_result!.success ? AppColors.green : AppColors.danger)
                    .withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  _result!.success
                      ? Icons.verified_rounded
                      : Icons.error_outline_rounded,
                  color: _result!.success ? AppColors.green : AppColors.danger,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _result!.message,
                        style: AppText.body(
                          13,
                          color: AppColors.text.withValues(alpha: 0.92),
                          height: 1.4,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _Result {
  const _Result(
    this.success,
    this.message, {
    this.distanceM = 0,
  });
  final bool success;
  final String message;
  final double distanceM;
}
