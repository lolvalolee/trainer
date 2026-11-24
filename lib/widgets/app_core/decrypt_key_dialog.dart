import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../utils/cryptojs_aes.dart';

/// The decryption dialog: asks for a password and tries to decipher the given
/// ciphertext with it.
///
/// It closes only when the decryption succeeds, and returns the entered
/// password. Otherwise it shows an error and stays open, so another password
/// can be tried.
///
/// Shared by the keys screen and the key selection in the exercise form — so
/// the password check lives in one place.
class DecryptKeyDialog extends StatefulWidget {
  const DecryptKeyDialog(
      {super.key, required this.cipherText, this.initialKey});

  /// The encrypted `check_phrase`.
  final String cipherText;

  /// A previously saved password — put into the field, so it does not have to
  /// be typed again.
  final String? initialKey;

  @override
  State<DecryptKeyDialog> createState() => _DecryptKeyDialogState();
}

class _DecryptKeyDialogState extends State<DecryptKeyDialog> {
  late final TextEditingController _key =
      TextEditingController(text: widget.initialKey);
  bool _wrongKey = false;

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  void _tryDecrypt() {
    try {
      CryptoJsAes.decrypt(widget.cipherText, _key.text);
      // It worked — close the dialog and return the password.
      Navigator.of(context).pop(_key.text);
    } catch (_) {
      // A wrong password or a broken string — keep the dialog, show an error.
      setState(() => _wrongKey = true);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text('encryptionKeys.decryptTitle'.tr()),
        content: TextField(
          controller: _key,
          autofocus: true,
          onSubmitted: (_) => _tryDecrypt(),
          decoration: InputDecoration(
            labelText: 'encryptionKeys.key'.tr(),
            errorText: _wrongKey ? 'encryptionKeys.decryptFailed'.tr() : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('common.cancel'.tr()),
          ),
          FilledButton(
            onPressed: _tryDecrypt,
            child: Text('common.ok'.tr()),
          ),
        ],
      );
}
