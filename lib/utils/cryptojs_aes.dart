import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:pointycastle/export.dart';

/// Шифрування, сумісне з `CryptoJS.AES.encrypt(phrase, key)`.
///
/// Коли `key` — рядок, CryptoJS трактує його як пароль і застосовує
/// OpenSSL-формат: випадкова сіль 8 байт, ключ і IV виводяться з пароля через
/// EVP_BytesToKey (MD5), шифр — AES-256-CBC, а результат загортається як
/// `"Salted__" + salt + ciphertext` і кодується в Base64. Саме тому такі рядки
/// починаються з `U2FsdGVkX1` — це Base64 від «Salted__».
///
/// Повторюємо цей формат покроково, інакше сервер не зможе розшифрувати.
abstract final class CryptoJsAes {
  static const int _saltLength = 8;
  static const int _keyLength = 32; // AES-256
  static const int _ivLength = 16;
  // «Salted__» — рівно 8 байт, включно з двома підкресленнями (0x5F 0x5F).
  static const List<int> _saltedPrefix = [
    0x53, 0x61, 0x6C, 0x74, 0x65, 0x64, 0x5F, 0x5F,
  ];

  /// Шифрує [plainText] паролем [passphrase].
  ///
  /// Повертає Base64-рядок у форматі, ідентичному `CryptoJS.AES.encrypt`.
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

    // «Salted__» + сіль + шифротекст.
    final result = BytesBuilder()
      ..add(_saltedPrefix)
      ..add(salt)
      ..add(output);

    return base64.encode(result.toBytes());
  }

  /// Розшифровує рядок, створений [encrypt] (або `CryptoJS.AES.encrypt`).
  ///
  /// Потрібен для перевірки сумісності та для сценаріїв, де треба відновити
  /// вихідний текст із `check_phrase`.
  static String decrypt(String cipherText, String passphrase) {
    final raw = base64.decode(cipherText);
    if (raw.length < _saltedPrefix.length + _saltLength) {
      throw const FormatException('Зашифрований рядок закороткий');
    }

    final hasSalt = _saltedPrefix.asMap().entries.every(
          (e) => raw[e.key] == e.value,
        );
    if (!hasSalt) {
      throw const FormatException('Немає префікса «Salted__»');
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

  /// Виводить ключ+IV з пароля й солі так само, як OpenSSL EVP_BytesToKey
  /// з однією ітерацією MD5: MD5(пароль + сіль + попередній блок), поки не
  /// набереться [length] байт.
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

  /// Доповнює дані до кратності [blockSize] за PKCS#7.
  static Uint8List _pkcs7Pad(Uint8List data, int blockSize) {
    final padding = blockSize - (data.length % blockSize);
    final padded = Uint8List(data.length + padding);
    padded.setRange(0, data.length, data);
    for (var i = data.length; i < padded.length; i++) {
      padded[i] = padding;
    }
    return padded;
  }

  /// Знімає PKCS#7-доповнення і **перевіряє його повністю**.
  ///
  /// Перевіряти лише довжину недостатньо: з хибним паролем AES дає випадкові
  /// байти, і приблизно в 1 випадку з 256 останній байт виглядає як законне
  /// доповнення. Тоді `decrypt` повертав би сміття **без винятку**, а
  /// [LocalizedValue.deciphered] кешував би його як справжній текст — і показував
  /// би замість «not decrypted» до кінця сеансу. Тож вимагаємо, щоб усі байти
  /// доповнення дорівнювали його довжині.
  static Uint8List _pkcs7Unpad(Uint8List data) {
    if (data.isEmpty) {
      throw const FormatException('Порожній шифротекст');
    }
    final padding = data.last;
    if (padding < 1 || padding > data.length) {
      throw const FormatException('Некоректне доповнення');
    }
    for (var i = data.length - padding; i < data.length; i++) {
      if (data[i] != padding) {
        // Не наше доповнення: майже напевно хибний пароль.
        throw const FormatException('Некоректне доповнення');
      }
    }
    return Uint8List.sublistView(data, 0, data.length - padding);
  }

  /// Криптографічно випадкові байти (сіль).
  static List<int> _randomBytes(int length) {
    final random = Random.secure();
    return List<int>.generate(length, (_) => random.nextInt(256));
  }
}
