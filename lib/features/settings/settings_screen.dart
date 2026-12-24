import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/utils/gamification.dart';
import '../../state/app_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/kit.dart';

import '../../core/l10n/l10n.dart';
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appControllerProvider);
    final ctrl = ref.read(appControllerProvider.notifier);
    final me = state.me;
    final info = levelInfo(me.xp);
    final unread = state.unreadNotifications;

    return AppPage(
      title: tr('Настройки'),
      subtitle: tr('Версия {0} · {1}', [AppConfig.appVersion, AppConfig.appId]),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          // ------------------------------------------------------- account
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF241A14), Color(0xFF17191F)],
              ),
              border: Border.all(
                color: AppColors.orange.withValues(alpha: 0.25),
              ),
            ),
            child: Row(
              children: [
                RiderAvatar(rider: me, size: 54, ring: true, showOnline: true),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        me.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.display(
                          16,
                          weight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        tr('@{0} · Ур. {1} · {2} XP', [me.username, info.level, me.xp]),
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
                const SizedBox(width: 8),
                TagPill(
                  tr('Изменить'),
                  icon: Icons.edit_outlined,
                  color: AppColors.orange,
                  onTap: () => context.push('/profile/edit'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // --------------------------------------------------- main actions
           SectionHeader(
            title: tr('Профиль и приватность'),
            icon: Icons.tune_rounded,
            padding: EdgeInsets.fromLTRB(4, 0, 4, 10),
          ),
          TileCard(
            leading: const IconOrb(
              icon: Icons.person_outline_rounded,
              color: AppColors.orange,
              size: 40,
            ),
            title: tr('Редактировать профиль'),
            subtitle: tr('Имя, ник, город, мотоцикл, обложка'),
            onTap: () => context.push('/profile/edit'),
          ),
          const SizedBox(height: 8),
          TileCard(
            leading: IconOrb(
              icon: Icons.shield_outlined,
              color: state.settings.showOnMap
                  ? AppColors.warning
                  : AppColors.green,
              size: 40,
            ),
            title: tr('Конфиденциальность и геолокация'),
            subtitle: state.settings.showOnMap
                ? tr('Показ на карте включён · дом скрыт{0}', [state.settings.hasHome ? '' : tr(' (адрес не задан)')])
                : tr('Геопозиция по умолчанию скрыта · дом не публикуется'),
            onTap: () => context.push('/settings/privacy'),
          ),
          const SizedBox(height: 8),
          TileCard(
            leading: IconOrb(
              icon: Icons.notifications_none_rounded,
              color: AppColors.info,
              size: 40,
            ),
            title: tr('Центр уведомлений'),
            subtitle: unread > 0 ? tr('{0} непрочитанных', [unread]) : tr('Всё прочитано'),
            trailing: unread > 0
                ? StatusPill(
                    '$unread',
                    color: AppColors.orange,
                    icon: Icons.circle,
                  )
                : null,
            onTap: () => context.push('/notifications'),
          ),
          const SizedBox(height: 10),
          SwitchTile(
            icon: Icons.notifications_active_outlined,
            color: AppColors.orange,
            title: tr('Push-уведомления'),
            subtitle: tr('Согласие на системные push. Сейчас уведомления работают только внутри приложения; настройка сохранится для будущих push после подключения сервера.'),
            value: state.settings.pushEnabled,
            onChanged: (v) => ctrl.setPushEnabled(v),
          ),

          // -------------------------------------------------------- language
           SectionHeader(
            title: tr('Язык'),
            icon: Icons.translate_rounded,
            padding: EdgeInsets.fromLTRB(4, 22, 4, 10),
          ),
          SegmentedTabs(
            labels: [tr('Русский'), 'English'],
            index: state.settings.language == 'en' ? 1 : 0,
            onChanged: (i) {
              ctrl.setLanguage(i == 0 ? 'ru' : 'en');
              showSnack(
                context,
                i == 0 ? tr('Язык: русский') : 'Language: English',
              );
            },
          ),
          const SizedBox(height: 8),
          Text(
            tr('Язык интерфейса можно переключить в любой момент. Выбор сохраняется на устройстве.'),
            style: AppText.body(12, color: AppColors.textFaint, height: 1.4),
          ),

          SectionHeader(title: tr('Оформление'), icon: Icons.palette_outlined, padding: const EdgeInsets.fromLTRB(4, 22, 4, 10)),
          Text(tr('Цвет свечения'), style: AppText.body(13, weight: FontWeight.w700)),
          Wrap(spacing: 8, children: [
            for (final item in [('orange', 'Оранжевый'), ('green', 'Зелёный'), ('blue', 'Синий'), ('purple', 'Фиолетовый')])
              ChoiceChip(label: Text(tr(item.$2)), selected: state.settings.glowColor == item.$1, onSelected: (_) => ctrl.setAppearance(color: item.$1)),
          ]),
          Text(tr('Интенсивность свечения'), style: AppText.body(13)),
          Slider(value: state.settings.glowStrength, onChanged: (v) => ctrl.setAppearance(strength: v)),
          Text(tr('Непрозрачность панелей'), style: AppText.body(13)),
          Slider(value: state.settings.glassOpacity, min: 0.65, max: 1, onChanged: (v) => ctrl.setAppearance(opacity: v)),
          SegmentedTabs(labels: [tr('Чёрный'), tr('Графит')], index: state.settings.backgroundTone == 'graphite' ? 1 : 0, onChanged: (i) => ctrl.setAppearance(background: i == 0 ? 'black' : 'graphite')),
          SwitchTile(icon: Icons.blur_off_rounded, color: AppColors.info, title: tr('Уменьшить эффекты'), subtitle: tr('Отключить размытие для плавной работы'), value: state.settings.reduceEffects, onChanged: (v) => ctrl.setAppearance(reduceEffects: v)),

          // --------------------------------------------------------- about
           SectionHeader(
            title: tr('О приложении'),
            icon: Icons.info_outline_rounded,
            padding: EdgeInsets.fromLTRB(4, 22, 4, 10),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.stroke),
            ),
            child: Column(
              children: [
                 LabelValueRow(
                  label: tr('Версия'),
                  value: AppConfig.appVersion,
                ),
                LabelValueRow(
                  label: tr('Идентификатор'),
                  value: AppConfig.appId,
                  valueColor: AppColors.textDim,
                ),
                LabelValueRow(
                  label: 'Supabase',
                  value: AppConfig.hasSupabase
                      ? tr('настройки заданы, общение не подключено')
                      : tr('не подключён'),
                  valueColor: AppColors.textDim,
                ),
                LabelValueRow(
                  label: tr('Карта'),
                  value: tr('OpenStreetMap · онлайн'),
                  valueColor: AppColors.green,
                ),
                LabelValueRow(
                  label: tr('Голос (LiveKit)'),
                  value: AppConfig.hasLiveKit ? tr('URL задан') : tr('не подключён'),
                  valueColor: AppConfig.hasLiveKit
                      ? AppColors.green
                      : AppColors.textDim,
                ),
                LabelValueRow(
                  label: tr('Помощник'),
                  value: tr('планировщик на устройстве'),
                  valueColor: AppColors.textDim,
                ),
                LabelValueRow(
                  label: tr('Хранение'),
                  value: tr('SQLite на устройстве'),
                  valueColor: AppColors.textDim,
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
           InfoBanner(
            icon: Icons.storage_rounded,
            color: AppColors.purple,
            title: tr('Где хранятся данные'),
            text: tr('Профиль, публикации, маршруты, поездки, гараж, чаты и настройки сохраняются в локальной базе SQLite. Серверная синхронизация появится после подключения Supabase; до этого данные не покидают устройство.'),
          ),

          // --------------------------------------------------------- danger
           SectionHeader(
            title: tr('Управление данными'),
            icon: Icons.cleaning_services_outlined,
            padding: EdgeInsets.fromLTRB(4, 22, 4, 10),
          ),
          TileCard(
            leading: const IconOrb(
              icon: Icons.restart_alt_rounded,
              color: AppColors.info,
              size: 40,
            ),
            title: tr('Сбросить данные приложения'),
            subtitle: tr('Удалить публикации, поездки, гараж, чаты и настройки'),
            onTap: () async {
              final ok = await showConfirm(
                context,
                title: tr('Сбросить данные?'),
                message:
                    tr('Публикации, маршруты, поездки, мотоциклы, чаты и настройки на этом устройстве будут удалены. Аккаунт и выбранный язык сохранятся.'),
                confirmLabel: tr('Сбросить'),
                destructive: true,
              );
              if (!ok) return;
              await ctrl.resetUserData();
              if (!context.mounted) return;
              showSnack(context, tr('Данные приложения удалены'));
            },
          ),
          const SizedBox(height: 8),
          TileCard(
            leading: const IconOrb(
              icon: Icons.logout_rounded,
              color: AppColors.danger,
              size: 40,
            ),
            title: tr('Выйти из профиля'),
            subtitle: tr('Вернуться на экран входа'),
            onTap: () async {
              final ok = await showConfirm(
                context,
                title: tr('Выйти из профиля?'),
                message:
                    tr('Данные останутся на устройстве. Вы вернётесь на экран входа и сможете войти снова.'),
                confirmLabel: tr('Выйти'),
                destructive: true,
              );
              if (!ok) return;
              ctrl.logout();
              if (!context.mounted) return;
              context.go('/onboarding');
            },
          ),
          const SizedBox(height: 14),
          Center(
            child: Text(
              tr('TWIND · Больше, чем дорога.\n{0} опыта', [countLabel(me.xp, tr('балл'), tr('балла'), tr('баллов'))]),
              textAlign: TextAlign.center,
              style: AppText.body(
                11.5,
                color: AppColors.textFaint,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
