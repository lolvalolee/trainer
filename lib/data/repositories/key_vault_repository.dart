import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Локальне сховище введених користувачем ключів-паролів.
///
/// Пароль, яким користувач шифрує/розшифровує текст, зберігаємо на пристрої,
/// щоб потім використати його знову без повторного вводу. Пароль прив'язуємо
/// до **назви** ключа ([EncryptionKey.name]): саме назву користувач бачить і
/// вводить, тож зв'язок лишається зрозумілим і на клієнті, і на сервері.
///
/// [clear] викликається при виході з акаунта: чужому користувачу ці паролі
/// бачити не можна.
class KeyVaultRepository {
  static const _kPasswords = 'encryption.passwords';

  SharedPreferences? _prefs;

  /// назва ключа → пароль. Тримаємо в пам'яті, щоб читати без await із UI.
  Map<String, String> _passwords = {};

  Map<String, String> get all => Map.unmodifiable(_passwords);

  /// Читає збережені пароли з диска. Викликається під час старту.
  Future<void> load() async {
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    final raw = prefs.getString(_kPasswords);
    if (raw == null || raw.isEmpty) {
      _passwords = {};
      return;
    }

    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    _passwords = {
      for (final entry in decoded.entries)
        if (entry.value is String) entry.key: entry.value as String,
    };
  }

  /// Пароль для ключа з назвою [name], якщо збережений.
  String? passwordFor(String name) => _passwords[name];

  /// Зберігає пароль для ключа з назвою [name] і пише на диск.
  Future<void> save(String name, String password) async {
    _passwords = {..._passwords, name: password};
    await _persist();
  }

  /// Забуває пароль для ключа з назвою [name].
  Future<void> remove(String name) async {
    final next = Map<String, String>.from(_passwords)..remove(name);
    _passwords = next;
    await _persist();
  }

  /// Стирає всі пароли. Викликається при виході з акаунта.
  Future<void> clear() async {
    _passwords = {};
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    await prefs.remove(_kPasswords);
  }

  Future<void> _persist() async {
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    await prefs.setString(_kPasswords, jsonEncode(_passwords));
  }
}
