/// Safe parsing of JSON values for web.
///
/// On web (DDC) objects from `json.decode` arrive as `ImmutableMap`, so the
/// checks `is Map<String, dynamic>` and `whereType<Map<String, dynamic>>`
/// wrongly return `false` — the data disappears. Conversion through
/// `Map<String, dynamic>.from` works on every platform.
library;

/// Converts the value to `Map<String, dynamic>`, or `null` when it is not a
/// map.
Map<String, dynamic>? asMap(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : null;

/// Parses a list of objects, dropping everything that is not a map.
List<Map<String, dynamic>> asMapList(Object? value) {
  if (value is! List) return const [];
  return [
    for (final item in value)
      if (item is Map) Map<String, dynamic>.from(item),
  ];
}
