import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:pointycastle/export.dart';

/// Encryption compatible with `CryptoJS.AES.encrypt(phrase, key)`.
///
/// When `key` is a string, CryptoJS treats it as a password and applies the
/// OpenSSL format: a random 8-byte salt, the key and IV derived from the
/// password via EVP_BytesToKey (MD5), the cipher AES-256-CBC, and the result
/// wrapped as `"Salted__" + salt + ciphertext` and Base64-encoded. That is why
/// such strings start with `U2FsdGVkX1` — it is Base64 of "Salted__".
///
/// This format is reproduced step by step; otherwise the server could not
/// decrypt.
abstract final class CryptoJsAes {
  static const int _saltLength = 8;
  static const int _keyLength = 32; // AES-256
  static const int _ivLength = 16;
  // "Salted__" is exactly 8 bytes, including the two underscores (0x5F 0x5F).
  static const List<int> _saltedPrefix = [
    0x53, 0x61, 0x6C, 0x74, 0x65, 0x64, 0x5F, 0x5F,
  ];

  /// Encrypts [plainText] with the [passphrase].
  ///
  /// Returns a Base64 string in the exact format of `CryptoJS.AES.encrypt`.
  static String encrypt(String plainText, String passphrase) {
    final salt = _randomBytes(_saltLength);
    final material = _evpBytesToKey(
      utf8.encode(passphrase),
      salt,
      _keyLength + _ivLength,
    );
    final key = material.sublist(0, _keyLength);
    final iv = material.sublist(_keyLength, _keyLength + _ivLength);

    final cipher = CBCBlockCipher(AESEngine())
      ..init(
        true,
        ParametersWithIV<KeyParameter>(
          KeyParameter(Uint8List.fromList(key)),
          Uint8List.fromList(iv),
        ),
      );

    final input = Uint8List.fromList(utf8.encode(plainText));
    final padded = _pkcs7Pad(input, AESEngine().blockSize);

    final output = Uint8List(padded.length);
    for (var offset = 0; offset < padded.length; offset += cipher.blockSize) {
      cipher.processBlock(padded, offset, output, offset);
    }

    // "Salted__" + salt + ciphertext.
    final result = BytesBuilder()
      ..add(_saltedPrefix)
      ..add(salt)
      ..add(output);

    return base64.encode(result.toBytes());
  }

  /// Decrypts a string produced by [encrypt] (or `CryptoJS.AES.encrypt`).
  ///
  /// Needed for compatibility checks and for the cases where the original text
  /// has to be recovered from `check_phrase`.
  static String decrypt(String cipherText, String passphrase) {
    final raw = base64.decode(cipherText);
    if (raw.length < _saltedPrefix.length + _saltLength) {
      throw const FormatException('The cipher text is too short');
    }

    final hasSalt = _saltedPrefix.asMap().entries.every(
          (e) => raw[e.key] == e.value,
        );
    if (!hasSalt) {
      throw const FormatException('No "Salted__" prefix');
    }

    final salt = raw.sublist(_saltedPrefix.length, _saltedPrefix.length + _saltLength);
    final body = raw.sublist(_saltedPrefix.length + _saltLength);

    final material = _evpBytesToKey(
      utf8.encode(passphrase),
      salt,
      _keyLength + _ivLength,
    );
    final key = material.sublist(0, _keyLength);
    final iv = material.sublist(_keyLength, _keyLength + _ivLength);

    final cipher = CBCBlockCipher(AESEngine())
      ..init(
        false,
        ParametersWithIV<KeyParameter>(
          KeyParameter(Uint8List.fromList(key)),
          Uint8List.fromList(iv),
        ),
      );

    final output = Uint8List(body.length);
    for (var offset = 0; offset < body.length; offset += cipher.blockSize) {
      cipher.processBlock(body, offset, output, offset);
    }

    return utf8.decode(_pkcs7Unpad(output));
  }

  /// Derives key+IV from the password and salt exactly as OpenSSL
  /// EVP_BytesToKey with a single MD5 iteration: MD5(password + salt + previous
  /// block) until [length] bytes are collected.
  static List<int> _evpBytesToKey(
    List<int> passphrase,
    List<int> salt,
    int length,
  ) {
    final result = <int>[];
    List<int> previous = const [];

    while (result.length < length) {
      final digest = md5.convert([...previous, ...passphrase, ...salt]);
      final bytes = digest.bytes;
      result.addAll(bytes);
      previous = bytes;
    }

    return result.sublist(0, length);
  }

  /// Pads the data to a multiple of [blockSize] per PKCS#7.
  static Uint8List _pkcs7Pad(Uint8List data, int blockSize) {
    final padding = blockSize - (data.length % blockSize);
    final padded = Uint8List(data.length + padding);
    padded.setRange(0, data.length, data);
    for (var i = data.length; i < padded.length; i++) {
      padded[i] = padding;
    }
    return padded;
  }

  /// Removes the PKCS#7 padding and **verifies it fully**.
  ///
  /// Checking the length alone is not enough: with a wrong password AES returns
  /// random bytes, and roughly once in 256 the last byte looks like valid
  /// padding. Then `decrypt` would return garbage **without throwing**, and
  /// [LocalizedValue.deciphered] would cache it as real text — shown instead of
  /// "not decrypted" until the session ends. So every padding byte is required
  /// to equal the padding length.
  static Uint8List _pkcs7Unpad(Uint8List data) {
    if (data.isEmpty) {
      throw const FormatException('Empty cipher text');
    }
    final padding = data.last;
    if (padding < 1 || padding > data.length) {
      throw const FormatException('Invalid padding');
    }
    for (var i = data.length - padding; i < data.length; i++) {
      if (data[i] != padding) {
        // Not our padding: almost certainly a wrong password.
        throw const FormatException('Некоректне доповнення');
      }
    }
    return Uint8List.sublistView(data, 0, data.length - padding);
  }

  /// Cryptographically random bytes (the salt).
  static List<int> _randomBytes(int length) {
    final random = Random.secure();
    return List<int>.generate(length, (_) => random.nextInt(256));
  }
}
