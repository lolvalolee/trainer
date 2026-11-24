import 'package:flutter_starter/utils/cryptojs_aes.dart';
import 'package:flutter_test/flutter_test.dart';

/// Перевіряє сумісність із `CryptoJS.AES.encrypt(phrase, key)`.
///
/// Еталон нижче згенеровано справжнім crypto-js у Node:
///   CryptoJS.AES.encrypt("hello world", "secret").toString()
///   → U2FsdGVkX1/i7pQPSBk+nktzfXs7Q/WNtwmqxmzhSgU=
/// Якщо наш decrypt його читає, значить формат (EVP_BytesToKey + AES-256-CBC +
/// «Salted__») збігається з CryptoJS.
void main() {
  const jsCipher = 'U2FsdGVkX1/i7pQPSBk+nktzfXs7Q/WNtwmqxmzhSgU=';

  test('decrypt читає рядок, створений CryptoJS', () {
    final plain = CryptoJsAes.decrypt(jsCipher, 'secret');
    expect(plain, 'hello world');
  });

  test('encrypt → decrypt повертає вихідний текст', () {
    final cipher = CryptoJsAes.encrypt('привіт світ', 'пароль');
    expect(CryptoJsAes.decrypt(cipher, 'пароль'), 'привіт світ');
  });

  test('result має префікс Salted__ (U2FsdGVkX1)', () {
    final cipher = CryptoJsAes.encrypt('x', 'k');
    expect(cipher.startsWith('U2FsdGVkX1'), isTrue);
  });

  test('дві шифровки одного тексту відрізняються (випадкова сіль)', () {
    final a = CryptoJsAes.encrypt('same', 'key');
    final b = CryptoJsAes.encrypt('same', 'key');
    expect(a, isNot(b));
  });

  group('хибний пароль кидає виняток, а не повертає сміття', () {
    // Регресія: раніше `_pkcs7Unpad` перевіряв лише, що байт доповнення в
    // межах 1..16. З хибним паролем AES дає випадкові байти, і приблизно в
    // 16 випадках із 256 (6%) така «розшифровка» проходила без винятку —
    // `decrypt` повертав сміття, і `LocalizedValue` кешував його як справжній
    // текст замість «not decrypted». Тепер усі байти доповнення мусять
    // дорівнювати його довжині.
    //
    // Нижче — **конкретна пара зі старого бага**: цей шифротекст із паролем
    // `wrong` старий код розшифровував у сміття `[127, 32]` **без винятку**.
    // Сіль випадкова, тож випадкова генерація ловила б баг лише ймовірно;
    // фіксований приклад робить тест детермінованим.
    const slippingCipher = 'U2FsdGVkX1/rP28ElrkoQKE3BE1o6NS3EAtoO6QCunA=';

    test('відомий приклад зі старого бага тепер кидає FormatException', () {
      expect(
        () => CryptoJsAes.decrypt(slippingCipher, 'wrong'),
        throwsA(isA<FormatException>()),
      );
    });

    test('decrypt із хибним паролем кидає FormatException', () {
      final cipher = CryptoJsAes.encrypt('hello world', 'correct');

      expect(
        () => CryptoJsAes.decrypt(cipher, 'wrong'),
          throwsA(isA<FormatException>()),
        );
    });

    test('рядок без префікса Salted__ кидає FormatException', () {
      expect(
        () => CryptoJsAes.decrypt('AAAAAAAAAAAAAAAAAAAAAA==', 'k'),
        throwsA(isA<FormatException>()),
      );
    });
  });
}

