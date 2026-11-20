import 'package:flutter/foundation.dart';

/// Локальне сховище введених користувачем ключів-паролів.
///
/// Пароль, яким користувач шифрує/розшифровує текст, тримаємо в **памʼяті**,
/// щоб використати його знову без повторного вводу в межах поточного вікна.
/// Пароль прив'язуємо до **назви** ключа ([EncryptionKey.name]): саме назву
/// користувач бачить і вводить, тож зв'язок лишається зрозумілим і на клієнті,
/// і на сервері.
///
/// На диск паролі **не пишемо**: сховище живе рівно стільки, скільки відкрите
/// вікно/вкладка. Перезавантаження сторінки (`Ctrl+F5`) їх стирає.
///
/// [clear] викликається при виході з акаунта: чужому користувачу ці паролі
/// бачити не можна.
///
/// Це [ChangeNotifier]: `EncryptionKeysCubit` знає лише **список** ключів і про
/// введений пароль не повідомляє нічого. Тож саме тут повідомляємо слухачів —
/// на це перебудовуються [DecipheredText] і `EncryptedTextField`, і заглушка
/// «not decrypted» замінюється розшифрованим текстом без перебудови екрана.
class KeyVaultRepository extends ChangeNotifier {
  /// назва ключа → пароль. Тримаємо в пам'яті, щоб читати без await із UI.
  Map<String, String> _passwords = {};

  Map<String, String> get all => Map.unmodifiable(_passwords);

  /// Нічого не робить: паролі тепер живуть лише в памʼяті й не читаються з
  /// диска. Метод лишається для сумісності з місцями, де раніше викликався
  /// `load()` на старті.
  Future<void> load() async {}
  /// Пароль для ключа з назвою [name], якщо збережений.
  String? passwordFor(String name) => _passwords[name];

  /// Зберігає пароль для ключа з назвою [name].
  ///
  /// Повідомляє слухачів: на введений пароль перебудовуються всі екрани, які
  /// показували «not decrypted» ([DecipheredText], `EncryptedTextField`).
  Future<void> save(String name, String password) async {
    _passwords = {..._passwords, name: password};
    notifyListeners();
  }

  /// Забуває пароль для ключа з назвою [name].
  Future<void> remove(String name) async {
    _passwords = Map<String, String>.from(_passwords)..remove(name);
    notifyListeners();
  }

  /// Стирає всі паролі. Викликається при виході з акаунта.
  Future<void> clear() async {
    _passwords = {};
    notifyListeners();
  }
}

