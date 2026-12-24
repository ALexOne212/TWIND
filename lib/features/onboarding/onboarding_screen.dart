import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../widgets/common.dart';

import '../../core/l10n/l10n.dart';
class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const AppLogo(size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: TagPill(
                        tr('для мотоциклистов'),
                        icon: Icons.two_wheeler_rounded,
                        color: AppColors.orange,
                        filled: true,
                      ),
                    ),
                  ),
                ],
              ),
              const Spacer(flex: 3),
              Text(
                tr('ДОРОГА\nНАЧИНАЕТСЯ\nЗДЕСЬ.'),
                style: AppText.display(
                  36,
                  weight: FontWeight.w800,
                  height: 1.08,
                  letterSpacing: -1,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                tr('TWIND — приложение для мотоциклистов: лента, карта, сборы, клубы, гараж и взаимовыручка. Без лишнего.'),
                style: AppText.body(
                  14.5,
                  color: AppColors.text.withValues(alpha: 0.82),
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 20),
               _FeatureLine(
                icon: Icons.dynamic_feed_rounded,
                text: tr('Лента, клубы и события'),
                color: AppColors.orange,
              ),
               _FeatureLine(
                icon: Icons.explore_rounded,
                text: tr('Карта и сборы рядом'),
                color: AppColors.green,
              ),
               _FeatureLine(
                icon: Icons.speed_rounded,
                text: tr('TWIND RIDE — учёт поездок без наград за скорость'),
                color: AppColors.purple,
              ),
               _FeatureLine(
                icon: Icons.two_wheeler_rounded,
                text: tr('Гараж, квесты и профиль'),
                color: AppColors.info,
              ),
              const Spacer(flex: 4),
              PrimaryButton(
                label: tr('Создать аккаунт'),
                icon: Icons.person_add_alt_1_rounded,
                onPressed: () => context.push('/auth/register'),
              ),
              const SizedBox(height: 10),
              GhostButton(
                label: tr('Войти'),
                icon: Icons.login_rounded,
                onPressed: () => context.push('/auth/login'),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.lock_outline_rounded,
                    size: 14,
                    color: AppColors.textFaint,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      tr('Аккаунт и все данные хранятся на этом устройстве.'),
                      textAlign: TextAlign.center,
                      style: AppText.body(
                        11.5,
                        color: AppColors.textFaint,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeatureLine extends StatelessWidget {
  const _FeatureLine({
    required this.icon,
    required this.text,
    required this.color,
  });

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: AppText.body(
                13.5,
                color: AppColors.text.withValues(alpha: 0.9),
                weight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
