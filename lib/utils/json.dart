/// Безпечний розбір JSON-значень для web.
///
/// На web (DDC) обʼєкти з `json.decode` приходять як `ImmutableMap`, тому
/// перевірки `is Map<String, dynamic>` і `whereType<Map<String, dynamic>>`
/// хибно дають `false` — дані зникають. Приведення через
/// `Map<String, dynamic>.from` працює на всіх платформах.
library;

/// Приводить значення до `Map<String, dynamic>` або `null`, якщо це не мапа.
Map<String, dynamic>? asMap(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : null;

/// Розбирає список обʼєктів, викидаючи все, що не є мапою.
List<Map<String, dynamic>> asMapList(Object? value) {
  if (value is! List) return const [];
  return [
    for (final item in value)
      if (item is Map) Map<String, dynamic>.from(item),
  ];
}
