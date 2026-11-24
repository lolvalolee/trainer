import 'package:equatable/equatable.dart';

import '../../utils/cryptojs_aes.dart';
import '../../utils/decrypted_cache.dart';

/// Текст із бекенду, який приходить обʼєктом `{ "value": "...", "keys": ... }`.
///
/// Якщо присутній ключ `keys` — значення **зашифроване** послойно паролями цих
/// ключів (у порядку з `keys`). Якщо `keys` немає — `value` звичайний текст.
/// `value` завжди рядок (навіть base64).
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

  /// Намагається розшифрувати `value`, беручи паролі через [passwordFor].
  ///
  /// `value` зашифровано послойно в порядку `keys`: спершу ключем `keys[0]`,
  /// потім `keys[1]` і т.д. Тому розшифровуємо **у зворотному порядку**.
  ///
  /// Якщо для якогось ключа пароля немає ([passwordFor] повернув `null`) або
  /// розшифрувати не вдалося — повертаємо заглушку «not decrypted». Якщо
  /// ключів немає — значення вже відкрите.
  String deciphered(String? Function(String name) passwordFor) {
    if (!isEncrypted) return value;

    // Паролі для всіх ключів; будь-який відсутній — не розшифровуємо.
    final passwords = <String>[];
    for (final name in keys!) {
      final password = passwordFor(name);
      if (password == null || password.isEmpty) return 'not decrypted';
      passwords.add(password);
    }

    // Раніше вже розшифровували це саме значення тими самими ключами
    // **і паролями**? Паролі в підписі — щоб зміна пароля не повертала
    // старий текст зі кеша (див. `DecryptedCache`).
    final cached = DecryptedCache.instance.get(value, keys!, passwords);
    if (cached != null) return cached;

    var result = value;
    for (final password in passwords.reversed) {
      try {
        result = CryptoJsAes.decrypt(result, password);
      } catch (_) {
        // Невдачу не кешуємо: пароль міг бути хибним і його введуть знову.
        return 'not decrypted';
      }
    }

    // Запамʼятовуємо лише успішну розшифровку.
    DecryptedCache.instance.put(value, keys!, passwords, result);
    return result;
  }

  /// Текст для показу без розшифровки. Зашифроване дає заглушку.
  String get text => isEncrypted ? 'not decrypted' : value;

  /// Тіло для сервера: `{value, keys}`. Без ключів `keys` не додаємо.
  Map<String, dynamic> toJson() => {
        'value': value,
        if (keys != null) 'keys': keys,
      };

  @override
  List<Object?> get props => [value, keys];
}
