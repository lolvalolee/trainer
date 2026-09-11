import 'package:equatable/equatable.dart';

/// Текст із бекенду, який приходить обʼєктом `{ "value": "...", "keys": ... }`.
///
/// Якщо присутній ключ `keys` — значення **зашифроване**, і алгоритму
/// розшифровки в застосунку поки немає, тож віддаємо заглушку. Якщо `keys`
/// немає — `value` звичайний текст. `value` завжди рядок (навіть base64).
///
/// Правило однакове для будь-якого такого поля (`name`, `event.title` тощо),
/// тому воно живе в одному місці, а не дублюється в кожній моделі.
class LocalizedValue extends Equatable {
  const LocalizedValue({this.value = '', this.keys});

  factory LocalizedValue.fromJson(dynamic json) {
    if (json is! Map) return const LocalizedValue();

    final rawKeys = json['keys'];
    return LocalizedValue(
      value: json['value'] as String? ?? '',
      keys: rawKeys is List
          ? rawKeys.whereType<String>().toList()
          : null,
    );
  }

  final String value;
  final List<String>? keys;

  /// Зашифроване, якщо сервер надіслав `keys`.
  bool get isEncrypted => keys != null && keys!.isNotEmpty;

  /// Текст для показу. Зашифроване поки що не розшифровуємо.
  String get text => isEncrypted ? 'not decrypted' : value;

  @override
  List<Object?> get props => [value, keys];
}
