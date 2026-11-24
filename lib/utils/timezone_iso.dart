import 'package:timezone/timezone.dart' as tz;

/// Turns a "wall clock" time into an ISO string with the profile zone's offset.
///
/// The input [local] is what the user picked in a field as the local date and
/// time **in their own zone** (see `DateTimeField`). The result looks like
/// `2026-01-01T10:00:00+03:00` — with the offset worked out for that very date
/// (so daylight saving is taken into account correctly).
///
/// The format is strictly `YYYY-MM-DDThh:mm:ss±HH:MM` — no microseconds, as the
/// server requires. When [timezoneName] is empty or unknown to the database the
/// time is treated as UTC and gets a `Z`. An empty input comes back as an empty
/// string.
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

  // The "wall clock" components are taken from the input and built in the
  // profile zone.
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

/// The time as a UTC string with `Z`.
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

/// `YYYY-MM-DDThh:mm:ss` without microseconds and without a zone.
String _dateTimePart(DateTime value) {
  final d = _two(value.year, 4);
  final mo = _two(value.month);
  final day = _two(value.day);
  final h = _two(value.hour);
  final mi = _two(value.minute);
  final s = _two(value.second);
  return '$d-$mo-${day}T$h:$mi:$s';
}

/// The offset as `+HH:MM` / `-HH:MM`. Zero becomes `+00:00`.
String _offsetPart(Duration offset) {
  final total = offset.inMinutes;
  final sign = total < 0 ? '-' : '+';
  final abs = total.abs();
  return '$sign${_two(abs ~/ 60)}:${_two(abs % 60)}';
}

String _two(int value, [int width = 2]) => value.toString().padLeft(width, '0');
