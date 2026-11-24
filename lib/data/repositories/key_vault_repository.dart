import 'package:flutter/foundation.dart';

/// The local vault of key passwords the user has entered.
///
/// The password that encrypts/decrypts text is kept **in memory**, so it can be
/// used again without retyping for as long as the window lives. A password is
/// bound to the key **name** (`EncryptionKey.name`): that is what the user sees
/// and types, so the binding stays clear on both the client and the server.
///
/// Passwords are **not** written to disk: the vault lives exactly as long as the
/// open window/tab. A page reload (`Ctrl+F5`) wipes them.
///
/// [clear] is called on sign-out: another user must not see these passwords.
///
/// This is a [ChangeNotifier]: `EncryptionKeysCubit` holds only the **list** of
/// keys and emits nothing when a password is typed. So the listeners are
/// notified here — `DecipheredText` and `EncryptedTextField` rebuild on it, and
/// the "not decrypted" placeholder turns into decrypted text without rebuilding
/// the screen.
class KeyVaultRepository extends ChangeNotifier {
  /// Key name → password. Kept in memory so the UI can read it without an
  /// await.
  Map<String, String> _passwords = {};

  Map<String, String> get all => Map.unmodifiable(_passwords);

  /// Does nothing: the passwords live in memory only now and are not read from
  /// disk. The method stays for the places that used to call `load()` at
  /// start.
  Future<void> load() async {}

  /// The password for the key named [name], when stored.
  String? passwordFor(String name) => _passwords[name];

  /// Stores the password for the key named [name].
  ///
  /// Notifies the listeners: every screen showing "not decrypted"
  /// (`DecipheredText`, `EncryptedTextField`) rebuilds when a password is
  /// entered.
  Future<void> save(String name, String password) async {
    _passwords = {..._passwords, name: password};
    notifyListeners();
  }

  /// Forgets the password for the key named [name].
  Future<void> remove(String name) async {
    _passwords = Map<String, String>.from(_passwords)..remove(name);
    notifyListeners();
  }

  /// Wipes every password. Called on sign-out.
  Future<void> clear() async {
    _passwords = {};
    notifyListeners();
  }
}
