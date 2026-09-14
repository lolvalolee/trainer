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
}
