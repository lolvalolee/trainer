import 'package:flutter_starter/utils/cryptojs_aes.dart';
import 'package:flutter_test/flutter_test.dart';

/// Checks compatibility with `CryptoJS.AES.encrypt(phrase, key)`.
///
/// The reference below was produced by the real crypto-js in Node:
///   CryptoJS.AES.encrypt("hello world", "secret").toString()
///   → U2FsdGVkX1/i7pQPSBk+nktzfXs7Q/WNtwmqxmzhSgU=
/// If our decrypt reads it, the format (EVP_BytesToKey + AES-256-CBC +
/// "Salted__") matches CryptoJS.
void main() {
  const jsCipher = 'U2FsdGVkX1/i7pQPSBk+nktzfXs7Q/WNtwmqxmzhSgU=';

  test('decrypt reads a string produced by CryptoJS', () {
    final plain = CryptoJsAes.decrypt(jsCipher, 'secret');
    expect(plain, 'hello world');
  });

  test('encrypt → decrypt returns the original text', () {
    final cipher = CryptoJsAes.encrypt('hello world', 'password');
    expect(CryptoJsAes.decrypt(cipher, 'password'), 'hello world');
  });

  test('the result has the Salted__ prefix (U2FsdGVkX1)', () {
    final cipher = CryptoJsAes.encrypt('x', 'k');
    expect(cipher.startsWith('U2FsdGVkX1'), isTrue);
  });

  test('two encryptions of one text differ (random salt)', () {
    final a = CryptoJsAes.encrypt('same', 'key');
    final b = CryptoJsAes.encrypt('same', 'key');
    expect(a, isNot(b));
  });

  group('a wrong password throws instead of returning garbage', () {
    // Regression: `_pkcs7Unpad` used to check only that the padding byte was
    // within 1..16. With a wrong password AES yields random bytes, and in
    // about 16 cases out of 256 (6%) such a "decryption" passed without an
    // exception — `decrypt` returned garbage and `LocalizedValue` cached it as
    // real text instead of "not decrypted". Now every padding byte must equal
    // the padding length.
    //
    // Below is a **concrete pair from the old bug**: the old code deciphered
    // this ciphertext with the password `wrong` into the garbage `[127, 32]`
    // **without an exception**. The salt is random, so generating one would
    // catch the bug only by chance; a fixed example keeps the test
    // deterministic.
    const slippingCipher = 'U2FsdGVkX1/rP28ElrkoQKE3BE1o6NS3EAtoO6QCunA=';

    test('the known example from the old bug now throws FormatException', () {
      expect(
        () => CryptoJsAes.decrypt(slippingCipher, 'wrong'),
        throwsA(isA<FormatException>()),
      );
    });

    test('decrypt with a wrong password throws FormatException', () {
      final cipher = CryptoJsAes.encrypt('hello world', 'correct');

      expect(
        () => CryptoJsAes.decrypt(cipher, 'wrong'),
        throwsA(isA<FormatException>()),
      );
    });

    test('a string without the Salted__ prefix throws FormatException', () {
      expect(
        () => CryptoJsAes.decrypt('AAAAAAAAAAAAAAAAAAAAAA==', 'k'),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
