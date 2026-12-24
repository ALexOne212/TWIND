import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/config/app_config.dart';
import '../../core/services/server_client.dart';
import '../../state/app_controller.dart';
import '../../widgets/common.dart';

import '../../core/l10n/l10n.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key, this.register = false});
  final bool register;

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _passwordFocus = FocusNode();
  final _scroll = ScrollController();
  String? _error;
  bool _obscure = true;
  bool _busy = false;
  bool _autovalidate = false;

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _email.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _clearError() {
    if (_error == null) return;
    setState(() => _error = null);
  }

  Future<void> _submit() async {
    if (_busy) return;
    // Dismiss the keyboard so validation messages and the result are visible
    // on the whole screen instead of being hidden behind the IME.
    FocusScope.of(context).unfocus();
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid) {
      if (!_autovalidate) setState(() => _autovalidate = true);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final ctrl = ref.read(appControllerProvider.notifier);
    ServerAuthResult? server;
    if (AppConfig.hasSupabase && ServerClient.isReady) {
      server = widget.register
          ? await ServerClient.signUp(
              name: _name.text.trim(),
              username: _username.text.trim().replaceAll('@', ''),
              email: _email.text.trim().toLowerCase(),
              password: _password.text,
            )
          : await ServerClient.signIn(
              email: _email.text.trim().toLowerCase(),
              password: _password.text,
            );
      if (!server.ok) {
        if (!mounted) return;
        setState(() {
          _error = server!.available
              ? (server.error ?? tr('Не удалось подключиться к аккаунту'))
              : tr(
                  'Сервер недоступен. Попробуйте позже или используйте локальный режим.',
                );
          _busy = false;
        });
        return;
      }
    }
    final err = widget.register
        ? ctrl.register(
            name: _name.text,
            username: _username.text,
            email: _email.text,
            password: _password.text,
          )
        : ctrl.login(email: _email.text, password: _password.text);
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _error = err;
        _busy = false;
      });
      // Bring the error banner and the submit button into view.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_scroll.hasClients) return;
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
        );
      });
      return;
    }
    setState(() => _busy = false);
    if (server?.needsEmailConfirmation == true) {
      setState(
        () =>
            _error = tr('Аккаунт создан. Подтвердите e-mail и затем войдите.'),
      );
      return;
    }
    if (mounted) context.go('/feed');
  }

  @override
  Widget build(BuildContext context) {
    final isReg = widget.register;
    return AppPage(
      title: isReg ? tr('Создать аккаунт') : tr('Вход в TWIND'),
      subtitle: isReg
          ? tr('Профиль райдера TWIND')
          : tr('С возвращением на дорогу'),
      child: SingleChildScrollView(
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Form(
          key: _formKey,
          autovalidateMode: _autovalidate
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InfoBanner(
                  icon: Icons.lock_outline_rounded,
                  color: AppColors.green,
                  title: tr('Аккаунт на устройстве'),
                  text: tr(
                    'Профиль, e-mail и пароль хранятся только на этом устройстве. Пароль записывается в виде необратимого хеша, данные никуда не отправляются.',
                  ),
                ),
                if (isReg) ...[
                  FieldLabel(tr('Имя')),
                  TextFormField(
                    controller: _name,
                    textInputAction: TextInputAction.next,
                    textCapitalization: TextCapitalization.words,
                    autofillHints: const [AutofillHints.name],
                    onChanged: (_) => _clearError(),
                    decoration: InputDecoration(
                      hintText: tr('Как вас зовут'),
                      prefixIcon: const Icon(Icons.badge_outlined),
                    ),
                    validator: (v) =>
                        (v ?? '').trim().length < 2 ? tr('Укажите имя') : null,
                  ),
                  FieldLabel(tr('Никнейм')),
                  TextFormField(
                    controller: _username,
                    textInputAction: TextInputAction.next,
                    autocorrect: false,
                    enableSuggestions: false,
                    autofillHints: const [AutofillHints.username],
                    onChanged: (_) => _clearError(),
                    decoration: const InputDecoration(
                      hintText: 'wind_rider',
                      prefixIcon: Icon(Icons.alternate_email_rounded),
                    ),
                    validator: (v) =>
                        (v ?? '').trim().replaceAll('@', '').length < 3
                        ? tr('Минимум 3 символа')
                        : null,
                  ),
                ],
                const FieldLabel('E-mail'),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autocorrect: false,
                  enableSuggestions: false,
                  autofillHints: const [AutofillHints.email],
                  onChanged: (_) => _clearError(),
                  onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
                  decoration: const InputDecoration(
                    hintText: 'rider@example.com',
                    prefixIcon: Icon(Icons.mail_outline_rounded),
                  ),
                  validator: (v) {
                    final t = (v ?? '').trim();
                    if (!t.contains('@') || !t.contains('.')) {
                      return tr('Введите корректный e-mail');
                    }
                    return null;
                  },
                ),
                FieldLabel(tr('Пароль')),
                TextFormField(
                  controller: _password,
                  focusNode: _passwordFocus,
                  obscureText: _obscure,
                  textInputAction: TextInputAction.done,
                  autocorrect: false,
                  enableSuggestions: false,
                  autofillHints: [
                    isReg ? AutofillHints.newPassword : AutofillHints.password,
                  ],
                  onChanged: (_) => _clearError(),
                  onFieldSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    hintText: tr('Не менее 6 символов'),
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      tooltip: _obscure
                          ? tr('Показать пароль')
                          : tr('Скрыть пароль'),
                      onPressed: () => setState(() => _obscure = !_obscure),
                      icon: Icon(
                        _obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                  validator: (v) =>
                      (v ?? '').length < 6 ? tr('Минимум 6 символов') : null,
                ),
                if (_error != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.danger.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.danger.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          color: AppColors.danger,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _error!,
                            style: AppText.body(
                              13,
                              color: AppColors.danger,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                PrimaryButton(
                  label: isReg ? tr('Создать аккаунт') : tr('Войти'),
                  icon: isReg
                      ? Icons.person_add_alt_1_rounded
                      : Icons.login_rounded,
                  onPressed: _busy ? null : _submit,
                ),
                const SizedBox(height: 10),
                Center(
                  child: TextButton(
                    onPressed: () {
                      FocusScope.of(context).unfocus();
                      context.go(isReg ? '/auth/login' : '/auth/register');
                    },
                    child: Text(
                      isReg
                          ? tr('Уже есть аккаунт? Войти')
                          : tr('Нет аккаунта? Создать'),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  tr(
                    'Продолжая, вы соглашаетесь с правилами сообщества: уважение к другим райдерам, никаких призывов к превышению скорости и опасному вождению.',
                  ),
                  style: AppText.body(
                    12,
                    color: AppColors.textFaint,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
