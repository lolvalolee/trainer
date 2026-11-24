import 'package:equatable/equatable.dart';

import '../../utils/cryptojs_aes.dart';
import '../../utils/decrypted_cache.dart';

/// A text from the backend that arrives as `{ "value": "...", "keys": ... }`.
///
/// When the `keys` key is present the value is **encrypted**, layer by layer
/// with those keys' passwords (in the order of `keys`). Without `keys` the
/// `value` is plain text. `value` is always a string (even base64).
///
/// The rule is the same for every such field (`name`, `event.title` and so on),
/// so it lives in one place instead of being repeated in every model.
class LocalizedValue extends Equatable {
  const LocalizedValue({this.value = '', this.keys});

  factory LocalizedValue.fromJson(dynamic json) {
    if (json is! Map) return const LocalizedValue();

    final rawKeys = json['keys'];
    return LocalizedValue(
      value: json['value'] as String? ?? '',
      keys: rawKeys is List
          ? rawKeys.whereType<String>().toList()
          : null,
    );
  }

  final String value;
  final List<String>? keys;

  /// Encrypted when the server sent `keys`.
  bool get isEncrypted => keys != null && keys!.isNotEmpty;

  /// Tries to decipher `value`, taking the passwords through [passwordFor].
  ///
  /// `value` was encrypted layer by layer in the order of `keys`: first with
  /// `keys[0]`, then `keys[1]` and so on. So it is deciphered **in reverse
  /// order**.
  ///
  /// When a password is missing for some key ([passwordFor] returned `null`) or
  /// decryption failed, the `not decrypted` placeholder is returned. Without
  /// keys the value is open already.
  String deciphered(String? Function(String name) passwordFor) {
    if (!isEncrypted) return value;

    // Passwords for every key; a single missing one means no decryption.
    final passwords = <String>[];
    for (final name in keys!) {
      final password = passwordFor(name);
      if (password == null || password.isEmpty) return 'not decrypted';
      passwords.add(password);
    }

    // Was this very value deciphered before with the same keys **and
    // passwords**? Passwords are part of the cache key, so changing a password
    // does not bring the old text back from the cache (see `DecryptedCache`).
    final cached = DecryptedCache.instance.get(value, keys!, passwords);
    if (cached != null) return cached;

    var result = value;
    for (final password in passwords.reversed) {
      try {
        result = CryptoJsAes.decrypt(result, password);
      } catch (_) {
        // A failure is not cached: the password may have been wrong and will be
        // entered again.
        return 'not decrypted';
      }
    }

    // Only a successful decryption is remembered.
    DecryptedCache.instance.put(value, keys!, passwords, result);
    return result;
  }

  /// Text to show without deciphering. Encrypted text gives the placeholder.
  String get text => isEncrypted ? 'not decrypted' : value;

  /// The body for the server: `{value, keys}`. Without keys `keys` is omitted.
  Map<String, dynamic> toJson() => {
        'value': value,
        if (keys != null) 'keys': keys,
      };

  @override
  List<Object?> get props => [value, keys];
}
