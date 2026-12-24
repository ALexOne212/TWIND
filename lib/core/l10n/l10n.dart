import 'package:flutter/widgets.dart';

import 'en_strings.dart';

bool _english = false;

/// Activates a language code: 'ru' (default) or 'en'.
void setL10nLanguage(String code) {
  _english = code == 'en';
}

/// Whether English is currently active.
bool get isEnglish => _english;

/// Translates a Russian source string into the active language.
/// Placeholders `{0}`, `{1}`, ... are replaced with [args].
String tr(String ru, [List<Object?>? args]) {
  var s = _english ? (enStrings[ru] ?? ru) : ru;
  if (args != null && args.isNotEmpty) {
    for (var i = 0; i < args.length; i++) {
      s = s.replaceAll('{$i}', '${args[i]}');
    }
  }
  return s;
}

/// Lightweight localization on top of readable Russian source strings.
/// Usage: `context.t('Лента')` or `tr('Лента')`. Russian is the default
/// language; the English dictionary lives in `en_strings.dart`. Missing keys
/// fall back to Russian.
class L10n {
  const L10n(this.code);

  final String code;

  static L10n of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<L10nScope>();
    return scope?.l10n ?? const L10n('ru');
  }

  String t(String ru) {
    if (code == 'ru') return ru;
    return enStrings[ru] ?? ru;
  }
}

class L10nScope extends InheritedWidget {
  const L10nScope({super.key, required this.l10n, required super.child});

  final L10n l10n;

  @override
  bool updateShouldNotify(L10nScope oldWidget) =>
      oldWidget.l10n.code != l10n.code;
}

extension L10nContext on BuildContext {
  String t(String ru) => L10n.of(this).t(ru);
}
