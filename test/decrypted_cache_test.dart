import 'package:flutter_starter/domain/models/localized_value.dart';
import 'package:flutter_starter/utils/cryptojs_aes.dart';
import 'package:flutter_starter/utils/decrypted_cache.dart';
import 'package:flutter_test/flutter_test.dart';

/// Regression tests for the decryption cache.
///
/// They guard two concrete bugs:
///
/// 1. **The cache ignored the password.** An entry was keyed by
///    `(value, keys)` only. After a password change (the key re-encrypted, the
///    key deleted and re-created under the same name) `deciphered()` returned
///    the old text from the cache without even looking at `passwordFor`. Now
///    the passwords are part of the entry's signature.
///
/// 2. **A wrong password could cache garbage.** Only the absence of an
///    exception from `decrypt` was checked. While `_pkcs7Unpad` did not verify
///    the padding fully, in ~1/256 cases a "decryption" with a wrong password
///    passed without an error and the random bytes were stored as real text —
///    instead of "not decrypted" until the end of the session.
void main() {
  setUp(() {
    // The singleton lives for the whole run — otherwise tests would leak into
    // each other.
    DecryptedCache.instance.clear();
  });

  group('the cache takes the password into account', () {
    test('the same ciphertext with a new password is not taken from the cache',
        () {
      const plain = 'secret text';
      final cipher = CryptoJsAes.encrypt(plain, 'old-password');
      final value = LocalizedValue(value: cipher, keys: const ['main']);

      // The first password — the decryption is cached.
      expect(value.deciphered((_) => 'old-password'), plain);

      // The password changed (the key was re-encrypted) — the old text must
      // not come back from the cache. A wrong password gives the placeholder,
      // not `plain`.
      expect(value.deciphered((_) => 'new-password'), 'not decrypted');
    });

    test('the same password is taken from the cache (second call)', () {
      final cipher = CryptoJsAes.encrypt('hello', 'k');
      final value = LocalizedValue(value: cipher, keys: const ['main']);

      final first = value.deciphered((_) => 'k');
      // The cache already holds the answer — a second decryption is not
      // needed.
      final cached = DecryptedCache.instance.get(
        cipher,
        const ['main'],
        const ['k'],
      );

      expect(first, 'hello');
      expect(cached, 'hello');
    });

    test('clear() wipes both different passwords and different keys', () {
      final cipher = CryptoJsAes.encrypt('x', 'k');
      DecryptedCache.instance.put(cipher, const ['a'], const ['k'], 'x');
      expect(
          DecryptedCache.instance.get(cipher, const ['a'], const ['k']), 'x');

      DecryptedCache.instance.clear();
      expect(
        DecryptedCache.instance.get(cipher, const ['a'], const ['k']),
        isNull,
      );
    });
  });

  group('a wrong password does not reach the cache', () {
    test('a wrong password gives the placeholder and caches nothing', () {
      final cipher = CryptoJsAes.encrypt('correct text', 'right');
      final value = LocalizedValue(value: cipher, keys: const ['main']);

      expect(value.deciphered((_) => 'wrong'), 'not decrypted');

      // Nothing was remembered — the right password can still decipher it.
      expect(
        DecryptedCache.instance.get(cipher, const ['main'], const ['wrong']),
        isNull,
      );
      expect(value.deciphered((_) => 'right'), 'correct text');
    });

    test('consecutive wrong passwords always give the placeholder', () {
      // Every attempt has its own salt, so the garbage from a wrong password
      // is new each time and a `(value, keys)` cache would not hide it. Check
      // that none of the attempts passes as a successful decryption.
      final value = LocalizedValue(
        value: CryptoJsAes.encrypt('a secret', 'correct'),
        keys: const ['main'],
      );

      for (var i = 0; i < 50; i++) {
        expect(value.deciphered((_) => 'guess-$i'), 'not decrypted');
      }
    });
  });
}
