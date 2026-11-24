import 'package:flutter_starter/domain/models/localized_value.dart';
import 'package:flutter_starter/utils/cryptojs_aes.dart';
import 'package:flutter_starter/utils/decrypted_cache.dart';
import 'package:flutter_test/flutter_test.dart';

/// Регресійні тести на кеш розшифровок.
///
/// Охороняють два конкретні баги:
///
/// 1. **Кеш не враховував пароль.** Запис прив'язувався лише до `(value, keys)`.
///    Після зміни пароля (ключ перешифровано, ключ видалено й створено заново
///    з тією ж назвою) `deciphered()` віддавав старий текст із кеша, навіть не
///    заглядаючи в `passwordFor`. Тепер паролі входять у підпис запису.
///
/// 2. **Хибний пароль міг закешувати сміття.** Перевірялося лише те, що
///    `decrypt` не кинув винятку. Поки `_pkcs7Unpad` не перевіряв доповнення
///    повністю, у ~1/256 випадків «розшифровка» хибним паролем проходила
///    без помилки, і випадкові байти запамʼятовувались як справжній текст —
///    замість «not decrypted» до кінця сеансу.
void main() {
  setUp(() {
    // Синглтон живе весь прогін — інакше тести протікали б один в одного.
    DecryptedCache.instance.clear();
  });

  group('кеш враховує пароль', () {
    test('той самий шифротекст із новим паролем не береться з кеша', () {
      const plain = 'секретний текст';
      final cipher = CryptoJsAes.encrypt(plain, 'old-password');
      final value = LocalizedValue(value: cipher, keys: const ['main']);

      // Перший пароль — розшифровка кешується.
      expect(value.deciphered((_) => 'old-password'), plain);

      // Пароль змінився (ключ перешифрували) — старий текст із кеша
      // повертати не можна. Хибний пароль дає заглушку, а не `plain`.
      expect(value.deciphered((_) => 'new-password'), 'not decrypted');
    });

    test('той самий пароль береться з кеша (повторний виклик)', () {
      final cipher = CryptoJsAes.encrypt('привіт', 'k');
      final value = LocalizedValue(value: cipher, keys: const ['main']);

      final first = value.deciphered((_) => 'k');
      // Кеш уже має відповідь — друга розшифровка не потрібна.
      final cached = DecryptedCache.instance.get(
        cipher,
        const ['main'],
        const ['k'],
      );

      expect(first, 'привіт');
      expect(cached, 'привіт');
    });

    test('clear() стирає і різні паролі, і різні ключі', () {
      final cipher = CryptoJsAes.encrypt('x', 'k');
      DecryptedCache.instance.put(cipher, const ['a'], const ['k'], 'x');
      expect(DecryptedCache.instance.get(cipher, const ['a'], const ['k']), 'x');

      DecryptedCache.instance.clear();
      expect(
        DecryptedCache.instance.get(cipher, const ['a'], const ['k']),
        isNull,
      );
    });
  });

  group('хибний пароль не потрапляє в кеш', () {
    test('хибний пароль дає заглушку й нічого не кешує', () {
      final cipher = CryptoJsAes.encrypt('правильний текст', 'right');
      final value = LocalizedValue(value: cipher, keys: const ['main']);

      expect(value.deciphered((_) => 'wrong'), 'not decrypted');

      // Нічого не запамʼятано — правильний пароль ще зможе розшифрувати.
      expect(
        DecryptedCache.instance.get(cipher, const ['main'], const ['wrong']),
        isNull,
      );
      expect(value.deciphered((_) => 'right'), 'правильний текст');
    });

    test('послідовні хибні паролі завжди дають заглушку', () {
      // Кожна спроба — своя сіль, тож сміття від хибного пароля щоразу нове,
      // і кеш з `(value, keys)` його б не приховував. Перевіряємо, що жодна
      // зі спроб не проходить як успішна розшифровка.
      final value = LocalizedValue(
        value: CryptoJsAes.encrypt('таємниця', 'correct'),
        keys: const ['main'],
      );

      for (var i = 0; i < 50; i++) {
        expect(value.deciphered((_) => 'guess-$i'), 'not decrypted');
      }
    });
  });
}
