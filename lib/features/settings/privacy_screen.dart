import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/location_service.dart';
import '../../core/theme/app_theme.dart';
import '../../state/app_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/kit.dart';

import '../../core/l10n/l10n.dart';
class PrivacyScreen extends ConsumerStatefulWidget {
  const PrivacyScreen({super.key});

  @override
  ConsumerState<PrivacyScreen> createState() => _PrivacyScreenState();
}

class _PrivacyScreenState extends ConsumerState<PrivacyScreen> {
  final LocationService _loc = const LocationService();
  bool _locating = false;

  String _radiusLabel(double m) {
    if (m < 1000) return tr('{0} м', [m.round()]);
    final km = m / 1000;
    final s = km == km.roundToDouble()
        ? km.round().toString()
        : km.toStringAsFixed(1).replaceAll('.', ',');
    return tr('{0} км', [s]);
  }

  Future<void> _setHomeFromGps() async {
    final ctrl = ref.read(appControllerProvider.notifier);
    setState(() => _locating = true);
    final pos = await _loc.currentPosition();
    if (!mounted) return;
    setState(() => _locating = false);
    if (pos == null) {
      showSnack(
        context,
        tr('GPS недоступен: нет разрешения или сигнала. Разрешите доступ к геолокации и попробуйте снова.'),
      );
      return;
    }
    ctrl.setHome(pos, label: tr('Мой дом (GPS)'));
    showSnack(
      context,
      tr('Дом сохранён только на устройстве. Точные координаты нигде не показываются.'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    final ctrl = ref.read(appControllerProvider.notifier);
    final s = state.settings;
    final hasHome = s.hasHome;
    final radius = s.hideHomeRadiusM.clamp(500, 5000).toDouble();

    return AppPage(
      title: tr('Приватность'),
      subtitle: tr('Геолокация и домашняя точка'),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
           InfoBanner(
            icon: Icons.lock_outline_rounded,
            color: AppColors.green,
            title: tr('Геоданные — только по вашему согласию'),
            text: tr('По умолчанию TWIND не показывает вашу позицию другим. Любое геопозиционирование можно выключить в один переключатель; настройки применяются сразу и сохраняются на устройстве.'),
          ),
          const SizedBox(height: 16),
          SwitchTile(
            icon: Icons.location_on_outlined,
            color: AppColors.orange,
            title: tr('Показывать меня на карте'),
            subtitle: tr('Другие райдеры увидят вашу примерную позицию в списке рядом. По умолчанию выключено. Сервер не подключён — в этой сборке настройка действует только на устройстве.'),
            value: s.showOnMap,
            onChanged: ctrl.setShowOnMap,
          ),
          const SizedBox(height: 8),
          SwitchTile(
            icon: Icons.people_outline_rounded,
            color: AppColors.purple,
            title: tr('Делиться геопозицией с друзьями'),
            subtitle: tr('Отдельное согласие на передачу позиции друзьям. Отзывается в любой момент; до подключения сервера передача другим людям не выполняется.'),
            value: s.shareWithFriends,
            onChanged: ctrl.setShareWithFriends,
          ),
          const SizedBox(height: 8),
          SwitchTile(
            icon: Icons.radar_rounded,
            color: AppColors.info,
            title: tr('Искать райдеров рядом'),
            subtitle: tr('Если выключено, список «Кто катает?» и слой райдеров рядом на карте не показываются.'),
            value: s.nearbyEnabled,
            onChanged: ctrl.setNearbyEnabled,
          ),

          // --------------------------------------------------- home address
           SectionHeader(
            title: tr('Домашняя точка'),
            icon: Icons.home_outlined,
            padding: EdgeInsets.fromLTRB(4, 22, 4, 10),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF171F1D), Color(0xFF17191F)],
              ),
              border: Border.all(
                color: (hasHome ? AppColors.green : AppColors.stroke)
                    .withValues(alpha: hasHome ? 0.4 : 1),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconOrb(
                      icon: Icons.shield_outlined,
                      color: hasHome ? AppColors.green : AppColors.textDim,
                      size: 44,
                      filled: hasHome,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tr('Дом в TWIND'),
                            style: AppText.body(14.5, weight: FontWeight.w800),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            hasHome
                                ? (s.homeLabel.isEmpty
                                      ? tr('Адрес задан')
                                      : s.homeLabel)
                                : tr('Адрес пока не задан'),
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
                    StatusPill(
                      hasHome ? tr('Скрыт') : tr('Не задан'),
                      color: hasHome ? AppColors.green : AppColors.textDim,
                      icon: hasHome ? Icons.visibility_off_rounded : null,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.bg.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.stroke),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.blur_on_rounded,
                        size: 18,
                        color: AppColors.green,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tr('Маска адреса для интерфейса'),
                              style: AppText.body(
                                11,
                                color: AppColors.textFaint,
                                weight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              hasHome ? ctrl.maskedHome() : tr('не задана'),
                              style: AppText.mono(
                                14,
                                weight: FontWeight.w700,
                                color: hasHome
                                    ? AppColors.text
                                    : AppColors.textFaint,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.lock_rounded,
                        size: 16,
                        color: AppColors.textFaint,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  tr('Точные координаты дома хранятся только в локальной базе устройства и не показываются даже в этом экране и не отправляются на сервер. Наружу отдаётся лишь грубая маска.'),
                  style: AppText.body(
                    12,
                    color: AppColors.textDim,
                    height: 1.42,
                  ),
                ),
                const SizedBox(height: 14),
                PrimaryButton(
                  label: _locating
                      ? tr('Определяем позицию…')
                      : tr('Указать дом по GPS'),
                  icon: Icons.my_location_rounded,
                  height: 48,
                  onPressed: _locating ? null : _setHomeFromGps,
                ),
                const SizedBox(height: 8),
                if (hasHome)
                  GhostButton(
                    label: tr('Убрать домашний адрес'),
                    icon: Icons.delete_outline_rounded,
                    color: AppColors.danger,
                    borderColor: AppColors.danger.withValues(alpha: 0.3),
                    height: 46,
                    onPressed: () {
                      ctrl.setHome(null);
                      showSnack(context, tr('Домашняя точка удалена'));
                    },
                  ),
              ],
            ),
          ),

          // ------------------------------------------------------- hide radius
           SectionHeader(
            title: tr('Радиус скрытия дома'),
            icon: Icons.radar_rounded,
            padding: EdgeInsets.fromLTRB(4, 22, 4, 10),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.stroke),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        tr('Не показывать точки в радиусе'),
                        style: AppText.body(13.5, weight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusPill(
                      _radiusLabel(radius),
                      color: AppColors.orange,
                      icon: Icons.circle,
                    ),
                  ],
                ),
                Slider(
                  value: radius,
                  min: 500,
                  max: 5000,
                  divisions: 18,
                  label: _radiusLabel(radius),
                  onChanged: (v) => ctrl.setHideHomeRadius(v),
                ),
                Row(
                  children: [
                    Text(
                      tr('500 м'),
                      style: AppText.mono(11, color: AppColors.textFaint),
                    ),
                    const Spacer(),
                    Text(
                      tr('5 км'),
                      style: AppText.mono(11, color: AppColors.textFaint),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  tr('Радиус работает, только если домашняя точка задана. Места и события внутри этой зоны не попадают в подборку «рядом» и не подсвечиваются на карте — по ним нельзя вычислить, где вы живёте. Радиус можно менять от 500 м до 5 км.'),
                  style: AppText.body(
                    12,
                    color: AppColors.textDim,
                    height: 1.42,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
           InfoBanner(
            icon: Icons.safety_check_rounded,
            color: AppColors.orange,
            title: tr('Что важно знать'),
            text: tr('Домашний адрес не публикуется в профиле и не используется в рекомендациях. Не указывайте точный адрес в описаниях маршрутов, постах и чатах. В экстренной ситуации звоните 112 — TWIND не передаёт геолокацию спасателям.'),
          ),
          const SizedBox(height: 10),
           InfoBanner(
            icon: Icons.cloud_off_rounded,
            color: AppColors.purple,
            title: tr('Сеть и приватность'),
            text: tr('Переключатели сохраняют предпочтения на этом устройстве. Геолокация не отправляется на сервер: тайлы карты и точки OpenStreetMap запрашиваются с устройства по текущему центру карты, а аккаунт и синхронизация с Supabase не подключены.'),
          ),
        ],
      ),
    );
  }
}
