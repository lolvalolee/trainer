/// An app-wide cache of decrypted values.
///
/// Decryption (AES + EVP_BytesToKey) is not free, and `deciphered()` is called
/// from `build` every frame (often twice per list item). So a successful result
/// is remembered under the `(value, keys)` key and returned ready-made.
///
/// **Only successful** decryptions are cached: when a password for some key is
/// still missing, the value is not remembered. So as soon as the user enters a
/// password, the next call tries again and caches — no invalidation is needed.
///
/// **A key's password changes — and the cache with it.** The entry used to be
/// bound to key names only, and after a password change (the key re-encrypted
/// on the server, or deleted and recreated with the same name) the old text came
/// back: `deciphered()` took it from the cache without even looking at
/// `passwordFor`. That is why the entry signature includes the **passwords** —
/// see [get].
///
/// It is a singleton because the `LocalizedValue` model has no DI access, while
/// the cache has to be shared by every screen.
class DecryptedCache {
  DecryptedCache._();

  /// The single instance per app.
  static final DecryptedCache instance = DecryptedCache._();

  final Map<String, String> _values = {};

  /// Gets a previously decrypted value, or `null` when there is none.
  ///
  /// [passwords] are the passwords in [keys] order. They are part of the entry
  /// signature: the same cipher text decrypted with another password is a
  /// different result, and the old one must not be returned.
  String? get(String value, List<String> keys, List<String> passwords) =>
      _values[_keyOf(value, keys, passwords)];

  /// Remembers a decrypted value under the `(value, keys, passwords)` key.
  void put(
    String value,
    List<String> keys,
    List<String> passwords,
    String decrypted,
  ) {
    _values[_keyOf(value, keys, passwords)] = decrypted;
  }

  /// Clears the cache. Needed after signing out: the passwords are gone, so the
  /// old decryptions must not be shown.
  void clear() => _values.clear();

  /// Builds a stable key from [value], [keys] and [passwords]. The `\u0000`
  /// separator occurs neither in base64 nor in key names, so there are no
  /// collisions. The passwords come last, so a password change changes the
  /// key.
  String _keyOf(String value, List<String> keys, List<String> passwords) =>
      '$value\u0000${keys.join('\u0000')}\u0000${passwords.join('\u0000')}';
}

