import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../data/repositories/key_vault_repository.dart';
import '../../../../utils/cryptojs_aes.dart';
import '../../../../widgets/app_core/app_button.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../cubits/encryption_keys_cubit.dart';

/// The encryption key creation screen.
///
/// The fields: the name and the check phrase (the server accepts them) and the
/// key — it is used only to encrypt the phrase and is never sent to the
/// server.
class EncryptionKeyFormScreen extends StatefulWidget {
  const EncryptionKeyFormScreen({super.key});

  @override
  State<EncryptionKeyFormScreen> createState() =>
      _EncryptionKeyFormScreenState();
}

class _EncryptionKeyFormScreenState extends State<EncryptionKeyFormScreen> {
  final EncryptionKeysCubit _cubit = Modular.get<EncryptionKeysCubit>();
  final KeyVaultRepository _keyVault = Modular.get<KeyVaultRepository>();

  final _name = TextEditingController();
  final _checkPhrase = TextEditingController();
  final _key = TextEditingController();

  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _checkPhrase.dispose();
    _key.dispose();
    super.dispose();
  }

  /// Saves the key: the check phrase is encrypted with the entered key (like
  /// `CryptoJS.AES.encrypt`) and the ciphertext is sent to the server.
  ///
  /// The entered key password is remembered in the vault by name — to encrypt
  /// and decipher with it later without typing it again.
  Future<void> _submit() async {
    if (_busy) return;
    final name = _name.text.trim();
    if (name.isEmpty) return;

    final phrase = _checkPhrase.text;
    final key = _key.text;
    final encryptedPhrase =
        phrase.isEmpty ? null : CryptoJsAes.encrypt(phrase, key);

    setState(() => _busy = true);
    final ok = await _cubit.add(name: name, checkPhrase: encryptedPhrase);
    if (ok && key.isNotEmpty) {
      await _keyVault.save(name, key);
    }
    if (!mounted) return;
    setState(() => _busy = false);

    if (ok) {
      Modular.to.pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('common.unknownError'.tr())),
      );
    }
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'encryptionKeys.createTitle'.tr(),
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 24),
          children: [
            TextField(
              controller: _name,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'encryptionKeys.name'.tr(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _checkPhrase,
              decoration: InputDecoration(
                labelText: 'encryptionKeys.checkPhrase'.tr(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _key,
              maxLines: 5,
              minLines: 3,
              decoration: InputDecoration(
                labelText: 'encryptionKeys.key'.tr(),
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 32),
            AppButton(
              label: 'common.add'.tr(),
              busy: _busy,
              onPressed: _submit,
            ),
          ],
        ),
      );
}
