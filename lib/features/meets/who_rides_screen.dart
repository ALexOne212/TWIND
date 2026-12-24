import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/privacy.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../data/models.dart';
import '../../state/app_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/kit.dart';

import '../../core/l10n/l10n.dart';
class WhoRidesScreen extends ConsumerWidget {
  const WhoRidesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appControllerProvider);
    final me = state.me;
    final nearby = nearbyRiders(state).take(8).toList();

    return AppPage(
      title: 'TWIND CREW',
      subtitle: tr('Сборы, события и совместные выезды'),
      showBack: false,
      actions: [
        RoundIconButton(
          icon: Icons.add_rounded,
          background: AppColors.orange,
          color: Colors.white,
          onTap: () => showAppSheet<void>(
            context,
            title: tr('Новый сбор'),
            subtitle: tr('Соберите компанию на выезд'),
            builder: (_) => const _CreateMeetForm(),
          ),
        ),
      ],
      child: ListView(
        padding: const EdgeInsets.fromLTRB(0, 4, 0, 28),
        children: [
           Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 6),
            child: InfoBanner(
              icon: Icons.groups_rounded,
              color: AppColors.orange,
              title: 'TWIND EVENTS',
              text: tr('Созданный вами сбор сохраняется на устройстве и станет доступен другим райдерам после подключения сервера.'),
            ),
          ),
          if (nearby.isNotEmpty) ...[
             SectionHeader(
              title: tr('Рядом сейчас'),
              icon: Icons.near_me_rounded,
              padding: EdgeInsets.fromLTRB(20, 18, 20, 10),
            ),
            SizedBox(
              height: 46,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: nearby.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final r = nearby[i];
                  return GestureDetector(
                    onTap: () => context.push('/user/${r.id}'),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(6, 5, 12, 5),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: AppColors.stroke),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          RiderAvatar(rider: r, size: 34, showOnline: true),
                          const SizedBox(width: 8),
                          Text(
                            r.name.split(' ').first,
                            style: AppText.body(13, weight: FontWeight.w700),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            formatKm(distanceKmFromMe(state, r.pos)),
                            style: AppText.body(
                              11.5,
                              color: AppColors.textDim,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
           SectionHeader(
            title: tr('Ближайшие события'),
            icon: Icons.flag_rounded,
            padding: EdgeInsets.fromLTRB(20, 20, 20, 10),
          ),
          for (final m in state.meets) _MeetCard(meet: m),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: PrimaryButton(
              label: tr('Создать свой сбор'),
              icon: Icons.add_rounded,
              onPressed: () => showAppSheet<void>(
                context,
                title: tr('Новый сбор'),
                subtitle: tr('Соберите компанию на выезд'),
                builder: (_) => const _CreateMeetForm(),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
            child: Text(
              tr('Вы состоите в {0} сборах. Участие в сборе даёт +{1} XP за первый отклик.', [state.meets.where((m) => m.joinedIds.contains(me.id)).length, XpLabel.meetJoin]),
              textAlign: TextAlign.center,
              style: AppText.body(
                11.5,
                color: AppColors.textFaint,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// XP labels shown in the UI (kept in sync with `core/utils/gamification.dart`).
class XpLabel {
  static const int meetJoin = 10;
}

class _MeetCard extends ConsumerWidget {
  const _MeetCard({required this.meet});
  final Meet meet;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appControllerProvider);
    final ctrl = ref.read(appControllerProvider.notifier);
    final host = state.riderById(meet.hostId);
    final joined = meet.joinedIds.contains(state.me.id);
    final full = meet.freeSeats <= 0 && !joined;
    final club = meet.clubId == null
        ? null
        : state.clubs.where((c) => c.id == meet.clubId).firstOrNull;
    final members = meet.joinedIds
        .map(state.riderById)
        .whereType<Rider>()
        .toList();

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: joined
              ? AppColors.orange.withValues(alpha: 0.5)
              : AppColors.stroke,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 132,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CoverImage(asset: photoAsset(meet.title.length + meet.seats)),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.05),
                        AppColors.bg.withValues(alpha: 0.25),
                        AppColors.card.withValues(alpha: 0.98),
                      ],
                      stops: const [0.0, 0.45, 1.0],
                    ),
                  ),
                ),
                Positioned(
                  left: 14,
                  top: 12,
                  child: Row(
                    children: [
                      StatusPill(
                        dayLabel(meet.startsAt),
                        color: AppColors.orange,
                        icon: Icons.schedule_rounded,
                      ),
                      if (club != null) ...[
                        const SizedBox(width: 6),
                        StatusPill(
                          club.name,
                          color: AppColors.purple,
                          icon: Icons.groups_rounded,
                        ),
                      ],
                    ],
                  ),
                ),
                Positioned(
                  left: 14,
                  right: 14,
                  bottom: 10,
                  child: Row(
                    children: [
                      RiderAvatar(rider: host, size: 34, ring: true),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tr('{0} · организатор', [host?.name ?? tr('Райдер')]),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.body(
                                12,
                                weight: FontWeight.w700,
                                color: AppColors.text.withValues(alpha: 0.9),
                              ),
                            ),
                            Text(
                              '${formatDate(meet.startsAt)}, ${formatTime(meet.startsAt)} · ${meet.placeName}',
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
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        meet.title,
                        style: AppText.display(
                          17,
                          weight: FontWeight.w700,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                    if (joined)
                       StatusPill(
                        tr('Вы в деле'),
                        color: AppColors.green,
                        icon: Icons.check_rounded,
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  meet.description,
                  style: AppText.body(
                    13.5,
                    color: AppColors.text.withValues(alpha: 0.86),
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final t in meet.tags)
                      TagPill(t, color: AppColors.textDim),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    SizedBox(
                      height: 34,
                      width: 92,
                      child: Stack(
                        children: [
                          for (var i = 0; i < members.length.clamp(0, 4); i++)
                            Positioned(
                              left: i * 22.0,
                              child: Container(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.card,
                                    width: 2,
                                  ),
                                ),
                                child: RiderAvatar(rider: members[i], size: 32),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            joined
                                ? tr('Вы записаны в сбор')
                                : (full
                                      ? tr('Свободных мест нет')
                                      : tr('Свободно мест: {0} из {1}', [meet.freeSeats, meet.seats])),
                            style: AppText.body(
                              12,
                              color: joined
                                  ? AppColors.green
                                  : (full
                                        ? AppColors.textFaint
                                        : AppColors.textDim),
                              weight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          ProgressBar(
                            value: meet.seats == 0
                                ? 0
                                : meet.joinedIds.length / meet.seats,
                            height: 5,
                            color: joined ? AppColors.green : AppColors.orange,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    GestureDetector(
                      onTap: full
                          ? null
                          : () {
                              final wasJoined = joined;
                              final ok = ctrl.toggleMeetJoin(meet.id);
                              if (!wasJoined && ok) {
                                showSnack(
                                  context,
                                  tr('Вы в сборе! +{0}.meetJoin XP', [XpLabel]),
                                );
                              } else if (!wasJoined && !ok) {
                                showSnack(context, tr('Свободных мест больше нет'));
                              }
                            },
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          gradient: joined
                              ? null
                              : (full ? null : AppColors.orangeGradient),
                          color: joined
                              ? AppColors.green.withValues(alpha: 0.16)
                              : (full ? AppColors.cardHi2 : null),
                          borderRadius: BorderRadius.circular(999),
                          border: joined
                              ? Border.all(
                                  color: AppColors.green.withValues(
                                    alpha: 0.55,
                                  ),
                                )
                              : null,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              joined ? Icons.check_rounded : Icons.add_rounded,
                              size: 16,
                              color: joined
                                  ? AppColors.green
                                  : (full ? AppColors.textFaint : Colors.white),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              joined
                                  ? tr('Я в деле')
                                  : (full ? tr('Мест нет') : tr('Я с вами')),
                              style: AppText.body(
                                13,
                                weight: FontWeight.w800,
                                color: joined
                                    ? AppColors.green
                                    : (full
                                          ? AppColors.textFaint
                                          : Colors.white),
                              ),
                            ),
                          ],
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
    );
  }
}

class _CreateMeetForm extends ConsumerStatefulWidget {
  const _CreateMeetForm();

  @override
  ConsumerState<_CreateMeetForm> createState() => _CreateMeetFormState();
}

class _CreateMeetFormState extends ConsumerState<_CreateMeetForm> {
  final _title = TextEditingController();
  final _description = TextEditingController();
  String? _placeId;
  int _dayOffset = 0;
  int _hour = 19;
  double _seats = 5;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    final places = state.places;
    final selectedPlace = _placeId == null
        ? places.first
        : places.firstWhere(
            (p) => p.id == _placeId,
            orElse: () => places.first,
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
         FieldLabel(tr('Название сбора')),
        TextField(
          controller: _title,
          maxLength: 60,
          decoration:  InputDecoration(
            hintText: tr('Например: Утренний кофе-райд'),
          ),
        ),
         FieldLabel(tr('Место встречи')),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final p in places)
              TagPill(
                p.name,
                icon: Icons.location_on_outlined,
                color: AppColors.orange,
                filled: p.id == selectedPlace.id,
                onTap: () => setState(() => _placeId = p.id),
              ),
          ],
        ),
         FieldLabel(tr('День')),
        SegmentedTabs(
          labels: [tr('Сегодня'), tr('Завтра'), tr('Послезавтра')],
          index: _dayOffset,
          onChanged: (i) => setState(() => _dayOffset = i),
        ),
         FieldLabel(tr('Время старта')),
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: 15,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final h = 7 + i;
              final selected = h == _hour;
              return GestureDetector(
                onTap: () => setState(() => _hour = h),
                child: Container(
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: selected ? AppColors.orange : AppColors.cardHi,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: selected ? AppColors.orange : AppColors.stroke,
                    ),
                  ),
                  child: Text(
                    '${two(h)}:00',
                    style: AppText.mono(
                      13,
                      color: selected ? Colors.white : AppColors.text,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
         FieldLabel(tr('Сколько мест'), hint: tr('включая организатора')),
        Row(
          children: [
            Expanded(
              child: Slider(
                value: _seats,
                min: 2,
                max: 12,
                divisions: 10,
                onChanged: (v) => setState(() => _seats = v),
              ),
            ),
            SizedBox(
              width: 40,
              child: Text(
                '${_seats.round()}',
                textAlign: TextAlign.center,
                style: AppText.display(16, weight: FontWeight.w700),
              ),
            ),
          ],
        ),
         FieldLabel(tr('Описание')),
        TextField(
          controller: _description,
          maxLines: 3,
          maxLength: 300,
          decoration:  InputDecoration(
            hintText: tr('Темп, маршрут, для кого подходит сбор'),
          ),
        ),
        const SizedBox(height: 8),
         InfoBanner(
          icon: Icons.safety_check_rounded,
          color: AppColors.green,
          title: tr('Безопасность'),
          text: tr('Указывайте реалистичный темп и дистанцию. Не призывайте к превышению скорости и опасному вождению. Точное место встречи увидят только участники после подключения сервера.'),
        ),
        const SizedBox(height: 14),
        PrimaryButton(
          label: tr('Создать сбор'),
          icon: Icons.flag_rounded,
          onPressed: () {
            final title = _title.text.trim();
            if (title.length < 2) {
              showSnack(context, tr('Придумайте название сбору'));
              return;
            }
            final now = DateTime.now();
            var startsAt = DateTime(
              now.year,
              now.month,
              now.day + _dayOffset,
              _hour,
            );
            if (startsAt.isBefore(now)) {
              startsAt = startsAt.add(const Duration(days: 1));
            }
            ref
                .read(appControllerProvider.notifier)
                .createMeet(
                  title: title,
                  placeName: selectedPlace.name,
                  pos: selectedPlace.pos,
                  startsAt: startsAt,
                  description: _description.text,
                  seats: _seats.round(),
                );
            Navigator.of(context).pop();
            showSnack(context, tr('Сбор создан · +15 XP'));
          },
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            tr('Сбор сохранится в локальной базе. До подключения сервера он виден только на этом устройстве.'),
            textAlign: TextAlign.center,
            style: AppText.body(11.5, color: AppColors.textFaint, height: 1.4),
          ),
        ),
      ],
    );
  }
}
