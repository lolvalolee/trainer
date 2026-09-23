import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../utils/cryptojs_aes.dart';

/// Модальне вікно розшифрування: просить пароль і пробує ним розшифрувати
/// переданий шифротекст.
///
/// Закривається лише тоді, коли розшифрування вдалося, і повертає введений
/// пароль. Інакше показує помилку й лишається відкритим, щоб можна було
/// спробувати інший пароль.
///
/// Спільне для екрана ключів і вибору ключів у формі вправи — щоб логіка
/// перевірки пароля жила в одному місці.
class DecryptKeyDialog extends StatefulWidget {
  const DecryptKeyDialog({super.key, required this.cipherText, this.initialKey});

  /// Зашифрована `check_phrase`.
  final String cipherText;

  /// Раніше збережений пароль — підставляємо в поле, щоб не вводити знову.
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
      // Вдалося — закриваємо вікно й повертаємо пароль.
      Navigator.of(context).pop(_key.text);
    } catch (_) {
      // Невірний пароль або пошкоджений рядок — лишаємо вікно, показуємо помилку.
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
