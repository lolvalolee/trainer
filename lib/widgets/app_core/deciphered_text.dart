import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../data/repositories/key_vault_repository.dart';
import '../../domain/models/encryption_key.dart';
import '../../domain/models/localized_value.dart';
import '../../modules/encryption_keys_module/cubits/encryption_keys_cubit.dart';
import 'decrypt_key_dialog.dart';

/// Text of an encrypted field that refreshes itself once a password is entered.
///
/// Shows `value.deciphered(...)`: the decrypted text, or the `"not decrypted"`
/// placeholder when no password is available. When the user enters a password,
/// [KeyVaultRepository] notifies its listeners and **only this** text rebuilds:
/// the whole screen does not have to be repainted.
///
/// Why not through `EncryptionKeysCubit`: the cubit holds only the key list
/// (`id`, name, check phrase) and emits nothing when a password is typed.
/// Passwords live in [KeyVaultRepository] — it is the source of events.
///
/// With no password a lock icon appears next to the placeholder — a **separate**
/// password entry button ([DecryptKeyDialog]). After success the text rebuilds
/// in place; there is no need to leave the screen.
///
/// The text itself stays non-clickable: if the parent wrapped it in a link (a
/// list row leading to a details screen), a tap on the text should do what the
/// link does, not open a dialog.
///
/// ```dart
/// DecipheredText(value: reward.name, style: theme.textTheme.bodyMedium)
/// ```
class DecipheredText extends StatefulWidget {
  const DecipheredText({
    super.key,
    required this.value,
    this.style,
    this.maxLines,
    this.overflow,
    this.textAlign,
    this.emptyText,
    this.textKey,
  });

  /// The value from the model: `name`, `title`, `description` — anything that
  /// is a [LocalizedValue].
  final LocalizedValue value;

  /// The text style. `null` inherits the parent's `DefaultTextStyle`.
  final TextStyle? style;

  /// How many lines to show; `null` means as many as fit.
  final int? maxLines;
  final TextOverflow? overflow;
  final TextAlign? textAlign;

  /// What to show when the decrypted text is empty (e.g. `common.noName`).
  /// `null` shows the empty string as is.
  final String? emptyText;

  /// A key for the `Text` itself (lookup in tests and `find.text`).
  final Key? textKey;

  @override
  State<DecipheredText> createState() => _DecipheredTextState();
}

class _DecipheredTextState extends State<DecipheredText> {
  /// The placeholder for a value without a password — what `deciphered`
  /// returns.
  static const String _placeholder = 'not decrypted';

  late final KeyVaultRepository _vault = Modular.get<KeyVaultRepository>();

  @override
  void initState() {
    super.initState();
    _vault.addListener(_onPasswordsChanged);
  }

  @override
  void dispose() {
    _vault.removeListener(_onPasswordsChanged);
    super.dispose();
  }

  /// A password was entered or removed — recompute this text.
  ///
  /// The empty `setState` rebuilds this element only; `deciphered` returns a
  /// cached result, so no extra AES runs.
  void _onPasswordsChanged() {
    if (mounted) setState(() {});
  }

  /// The first key with no password. `null` means every key has one.
  String? get _missingPasswordKey {
    for (final name in widget.value.keys ?? const <String>[]) {
      final password = _vault.passwordFor(name);
      if (password == null || password.isEmpty) return name;
    }
    return null;
  }

  /// Asks for the password of the missing key.
  ///
  /// The check phrase comes from the key list ([EncryptionKeysCubit]); without
  /// it a password cannot be verified, so nothing is done.
  Future<void> _askPassword(String keyName) async {
    final keysCubit = Modular.tryGet<EncryptionKeysCubit>();
    final state = keysCubit?.state;
    if (state is! EncryptionKeysReady) return;

    EncryptionKey? key;
    for (final candidate in state.keys) {
      if (candidate.name == keyName) {
        key = candidate;
        break;
      }
    }
    final phrase = key?.checkPhrase;
    if (key == null || phrase == null || phrase.isEmpty || !mounted) return;

    final password = await showDialog<String>(
      context: context,
      builder: (context) => DecryptKeyDialog(
        cipherText: phrase,
        initialKey: _vault.passwordFor(key!.name),
      ),
    );
    if (password == null) return;
    // The vault notifies its listeners — the text rebuilds itself.
    await _vault.save(key.name, password);
  }

  @override
  Widget build(BuildContext context) {
    final text = widget.value.deciphered(_vault.passwordFor);
    final empty = widget.emptyText;
    final shown = text.trim().isEmpty && empty != null ? empty : text;

    final content = Text(
      shown,
      key: widget.textKey,
      style: widget.style,
      maxLines: widget.maxLines,
      overflow: widget.overflow,
      textAlign: widget.textAlign,
    );

    // The text stays non-clickable: a tap on it does what the parent does (a
    // list row leads to a details screen).
    final missingKey = text == _placeholder ? _missingPasswordKey : null;
    if (missingKey == null) return content;

    // The lock is a separate password entry button, next to the placeholder.
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: content),
        const SizedBox(width: 4),
        IconButton(
          icon: const Icon(Icons.lock_outline, size: 18),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          visualDensity: VisualDensity.compact,
          tooltip: 'encryptionKeys.decryptTitle'.tr(),
          onPressed: () => _askPassword(missingKey),
        ),
      ],
    );
  }
}
