import 'dart:math';

import '../l10n/l10n.dart';

/// Formats numbers and dates in the TWIND visual language. Russian is the
/// default locale; English is selected through [isEnglish].
String newId(String prefix) =>
    '${prefix}_${DateTime.now().microsecondsSinceEpoch}${Random().nextInt(999)}';

String two(int n) => n.toString().padLeft(2, '0');

String formatKm(double km) {
  if (km >= 100) return isEnglish ? '${km.round()} km' : tr('{0} км', [km.round()]);
  final rounded = (km * 10).round() / 10;
  final s = rounded == rounded.roundToDouble()
      ? rounded.round().toString()
      : rounded.toStringAsFixed(1);
  if (isEnglish) return '$s km';
  return tr('{0} км', [s.replaceAll('.', ',')]);
}

String formatKmh(double v) => isEnglish ? '${v.round()} km/h' : tr('{0} км/ч', [v.round()]);

String formatDuration(int seconds) {
  if (seconds < 60) return isEnglish ? '$seconds s' : tr('{0} с', [seconds]);
  final h = seconds ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  if (h == 0) return isEnglish ? '$m min' : tr('{0} мин', [m]);
  return isEnglish ? '$h h $m min' : tr('{0} ч {1} мин', [h, m]);
}

String formatMinutes(int minutes) {
  if (minutes < 60) return isEnglish ? '$minutes min' : tr('{0} мин', [minutes]);
  final h = minutes ~/ 60;
  final m = minutes % 60;
  if (isEnglish) return m == 0 ? '$h h' : '$h h $m min';
  return m == 0 ? tr('{0} ч', [h]) : tr('{0} ч {1} мин', [h, m]);
}

String formatTime(DateTime d) => '${two(d.hour)}:${two(d.minute)}';

final _monthsShortRu = [
  tr('янв'), tr('фев'), tr('мар'), tr('апр'), tr('мая'), tr('июн'),
  tr('июл'), tr('авг'), tr('сен'), tr('окт'), tr('ноя'), tr('дек'),
];
const _monthsShortEn = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];
final _monthsFullRu = [
  tr('января'), tr('февраля'), tr('марта'), tr('апреля'), tr('мая'), tr('июня'),
  tr('июля'), tr('августа'), tr('сентября'), tr('октября'), tr('ноября'), tr('декабря'),
];
const _monthsFullEn = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

String formatDate(DateTime d) => isEnglish
    ? '${_monthsShortEn[d.month - 1]} ${d.day}'
    : '${d.day} ${_monthsShortRu[d.month - 1]}';

String formatDateFull(DateTime d) => isEnglish
    ? '${_monthsFullEn[d.month - 1]} ${d.day}, ${d.year}'
    : '${d.day} ${_monthsFullRu[d.month - 1]} ${d.year}';

String timeAgo(DateTime d, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final diff = n.difference(d);
  if (diff.isNegative) return isEnglish ? 'just now' : tr('только что');
  if (diff.inMinutes < 1) return isEnglish ? 'just now' : tr('только что');
  if (diff.inMinutes < 60) {
    return isEnglish ? '${diff.inMinutes} min ago' : tr('{0} мин назад', [diff.inMinutes]);
  }
  if (diff.inHours < 24) {
    return isEnglish ? '${diff.inHours} h ago' : tr('{0} ч назад', [diff.inHours]);
  }
  if (diff.inDays == 1) return isEnglish ? 'yesterday' : tr('вчера');
  if (diff.inDays < 7) {
    return isEnglish ? '${diff.inDays} d ago' : tr('{0} дн назад', [diff.inDays]);
  }
  return formatDate(d);
}

String dayLabel(DateTime d, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final a = DateTime(n.year, n.month, n.day);
  final b = DateTime(d.year, d.month, d.day);
  final days = b.difference(a).inDays;
  if (days == 0) return isEnglish ? 'today' : tr('сегодня');
  if (days == 1) return isEnglish ? 'tomorrow' : tr('завтра');
  if (days == -1) return isEnglish ? 'yesterday' : tr('вчера');
  if (days > 1 && days < 7) {
    final weekdaysRu = [tr('пн'), tr('вт'), tr('ср'), tr('чт'), tr('пт'), tr('сб'), tr('вс')];
    const weekdaysEn = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return (isEnglish ? weekdaysEn : weekdaysRu)[d.weekday - 1];
  }
  return formatDate(d);
}

String plural(int n, String one, String few, String many) {
  final a = n.abs();
  if (isEnglish) return a == 1 ? tr(one) : tr(many);
  final mod10 = a % 10;
  final mod100 = a % 100;
  if (mod10 == 1 && mod100 != 11) return one;
  if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) return few;
  return many;
}

String countLabel(int n, String one, String few, String many) =>
    '$n ${plural(n, one, few, many)}';

String difficultyLabel(String d) {
  switch (d) {
    case 'easy':
      return tr(tr('Лёгкий'));
    case 'hard':
      return tr(tr('Сложный'));
    default:
      return tr(tr('Средний'));
  }
}

String categoryLabel(String c) {
  switch (c) {
    case 'cafe':
      return tr(tr('Кофейня'));
    case 'view':
      return tr(tr('Вид'));
    case 'road':
      return tr(tr('Дорога'));
    case 'wash':
      return tr(tr('Мойка'));
    case 'service':
      return tr(tr('Сервис'));
    case 'fuel':
      return tr(tr('Заправка'));
    case 'nature':
      return tr(tr('Природа'));
    case 'photo':
      return tr(tr('Фотоместо'));
    default:
      return tr(tr('Место'));
  }
}

String helpCategoryLabel(String c) {
  switch (c) {
    case 'fuel':
      return tr(tr('Топливо'));
    case 'tire':
      return tr(tr('Колесо'));
    case 'tools':
      return tr(tr('Инструмент'));
    case 'tow':
      return tr(tr('Эвакуация'));
    case 'company':
      return tr(tr('Компания'));
    default:
      return tr(tr('Другое'));
  }
}

String clampString(String s, int max) =>
    s.length <= max ? s : '${s.substring(0, max - 1)}…';

double parseDouble(String s, [double fallback = 0]) {
  final normalized = s.trim().replaceAll(',', '.');
  return double.tryParse(normalized) ?? fallback;
}

int parseInt(String s, [int fallback = 0]) =>
    int.tryParse(s.trim()) ?? fallback;

/// Returns the bundled artwork path for a 1-based index (1..12, cyclic).
String photoAsset(int index) =>
    'assets/photos/cover_${(((index - 1) % 12) + 1).toString().padLeft(2, '0')}.jpg';
