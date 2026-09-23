import 'package:timezone/timezone.dart' as tz;

/// Перетворює «настінний» час у ISO-рядок з офсетом зони профілю.
///
/// Вхідний [local] — те, що користувач обрав у полі, як локальні дату й час
/// **у своїй зоні** (див. `DateTimeField`). Виходить рядок на кшталт
/// `2026-01-01T10:00:00+03:00` — зі зсувом, порахованим на цю саму дату
/// (щоб літній/зимовий час враховувався правильно).
///
/// Формат жорстко `YYYY-MM-DDThh:mm:ss±HH:MM` — без мікросекунд, як вимагає
/// сервер. Якщо [timezoneName] порожній або невідомий базі — час трактуємо як
/// UTC і додаємо `Z`. Порожній вхід повертаємо як порожній рядок.
String toIsoWithTimezone(DateTime local, String? timezoneName) {
  final name = timezoneName?.trim();
  if (name == null || name.isEmpty) {
    return _asUtc(local);
  }

  final tz.Location location;
  try {
    location = tz.getLocation(name);
  } on tz.LocationNotFoundException {
    return _asUtc(local);
  }

  // Беремо «настінні» компоненти з введеного часу й будуємо їх у зоні профілю.
  final zoned = tz.TZDateTime(
    location,
    local.year,
    local.month,
    local.day,
    local.hour,
    local.minute,
    local.second,
  );

  return '${_dateTimePart(zoned)}${_offsetPart(zoned.timeZoneOffset)}';
}

/// Час як UTC-рядок із `Z`.
String _asUtc(DateTime local) {
  final utc = DateTime.utc(
    local.year,
    local.month,
    local.day,
    local.hour,
    local.minute,
    local.second,
  );
  return '${_dateTimePart(utc)}Z';
}

/// `YYYY-MM-DDThh:mm:ss` без мікросекунд і без зони.
String _dateTimePart(DateTime value) {
  final d = _two(value.year, 4);
  final mo = _two(value.month);
  final day = _two(value.day);
  final h = _two(value.hour);
  final mi = _two(value.minute);
  final s = _two(value.second);
  return '$d-$mo-${day}T$h:$mi:$s';
}

/// Офсет у вигляді `+HH:MM` / `-HH:MM`. Для нуля — `+00:00`.
String _offsetPart(Duration offset) {
  final total = offset.inMinutes;
  final sign = total < 0 ? '-' : '+';
  final abs = total.abs();
  return '$sign${_two(abs ~/ 60)}:${_two(abs % 60)}';
}

String _two(int value, [int width = 2]) => value.toString().padLeft(width, '0');
