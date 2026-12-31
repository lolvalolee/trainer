import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../data/repositories/key_vault_repository.dart';
import '../../domain/models/encryption_key.dart';
import '../../domain/models/localized_value.dart';
import '../../modules/encryption_keys_module/cubits/encryption_keys_cubit.dart';
import '../../utils/cryptojs_aes.dart';
import 'decrypt_key_dialog.dart';
import 'keys_multi_select.dart';

/// What happened to an encrypted field — what the form puts into the body.
///
/// Three states, exactly the ones `AGENTS.md` describes: not touched → the
/// field is absent from `PATCH`; cleared → `null`; changed → a new
/// `{value, keys}`.
sealed class EncryptedFieldValue extends Equatable {
  const EncryptedFieldValue();

  @override
  List<Object?> get props => const [];
}

/// The field was not touched (or was unavailable): it is **not** in the body.
class EncryptedValueUnchanged extends EncryptedFieldValue {
  const EncryptedValueUnchanged();
}

/// The field was cleared (empty after `trim()`): `null` goes to the server.
class EncryptedValueCleared extends EncryptedFieldValue {
  const EncryptedValueCleared();
}

/// The field was changed: ready-to-send `{value, keys}`.
class EncryptedValueChanged extends EncryptedFieldValue {
  const EncryptedValueChanged(this.value);

  final LocalizedValue value;

  @override
  List<Object?> get props => [value];
}

/// A value the form injects into [EncryptedTextField] programmatically.
///
/// Needed where the text comes not from the user but from another object (the
/// training form copies a regular event's title). Compared by value: repeating
/// the same object does not overwrite the field.
class EncryptedFieldPrefill extends Equatable {
  const EncryptedFieldPrefill({required this.text, this.keys = const []});

  /// Text already decrypted by the form.
  final String text;

  /// Key names — which keys to select (in selection order).
  final List<String> keys;

  @override
  List<Object?> get props => [text, ...keys];
}

/// An encrypted input field: `TextField` + key selection, all in one.
///
/// Shared by every form — **all** the encryption rules from `AGENTS.md` live
/// here so forms do not repeat them:
///
/// - keys are restored from [value]`.keys` **when the key list loads** (not in
///   `initState`), in selection order;
/// - if a password is missing for at least one key the field is `disabled`,
///   and the `"not decrypted"` placeholder is **not** put into the controller
///   (it stays empty);
/// - [onChanged] receives an [EncryptedFieldValue]: not touched → `_Unchanged`,
///   cleared → `_Cleared`, changed → `_Changed` with the encrypted value;
/// - a key without a password is shown red in [KeysMultiSelect].
///
/// This widget is the reference for an "encrypted field"; the event and
/// regular event forms use it and know nothing about encryption.
class EncryptedTextField extends StatefulWidget {
  const EncryptedTextField({
    super.key,
    required this.label,
    this.initialValue,
    this.onChanged,
    this.autofocus = false,
    this.enabled = true,
    this.prefill,
    this.textCapitalization = TextCapitalization.sentences,
    this.textInputAction,
    this.maxLines = 1,
    this.minLines,
    this.border,
    this.alignLabelWithHint = false,
  });

  /// Field label.
  final String label;

  /// The original from the server (`value` + `keys`); `null` when creating.
  final LocalizedValue? initialValue;

  /// Called when the value changed (or was cleared).
  /// Never called for "not touched".
  final ValueChanged<EncryptedFieldValue>? onChanged;

  final bool autofocus;

  /// External input lock (e.g. a form in the `saving` state).
  final bool enabled;

  /// Inject a value from outside (e.g. "take the title from a regular event").
  ///
  /// Changes only when the object changes: `text` + `keys` (key names — their
  /// ids are resolved from the loaded list). The text is injected only when all
  /// keys are decrypted — same as on first fill.
  final EncryptedFieldPrefill? prefill;

  final TextCapitalization textCapitalization;
  final TextInputAction? textInputAction;

  /// Field size: `1` — a single line (default), `null` — multiline (a note
  /// body). Passed to `TextField` as is.
  final int? maxLines;
  final int? minLines;

  /// The field border, when the form draws it itself (`OutlineInputBorder`).
  final InputBorder? border;

  /// Lift the label above a multiline field.
  final bool alignLabelWithHint;

  @override
  State<EncryptedTextField> createState() => _EncryptedTextFieldState();
}

class _EncryptedTextFieldState extends State<EncryptedTextField> {
  final TextEditingController _text = TextEditingController();
  final KeyVaultRepository _keyVault = Modular.get<KeyVaultRepository>();
  final EncryptionKeysCubit _keysCubit = Modular.get<EncryptionKeysCubit>();

  /// Selected keys as a list, because encryption order matters.
  final List<int> _selectedKeys = [];

  /// The initial text; `null` when not set yet (we come to fill from [value])
  /// or when it cannot be shown (not decrypted).
  String? _initialText;

  /// The key list has loaded — the selection can be restored.
  bool _keysLoaded = false;

  bool get _isEdit => widget.initialValue != null;

  /// Whether the key [name] has a password.
  bool _hasPassword(String name) {
    final password = _keyVault.passwordFor(name);
    return password != null && password.isNotEmpty;
  }

  /// Whether editing is allowed: all keys of the value are decrypted.
  ///
  /// `true` when the field was not filled yet (creating): nothing is protected.
  bool get _canEdit {
    final value = widget.initialValue;
    if (value == null || !value.isEncrypted) return true;
    final keys = value.keys ?? const <String>[];
    for (final name in keys) {
      if (!_hasPassword(name)) return false;
    }
    return true;
  }

  @override
  void initState() {
    super.initState();
    // A snapshot of "what was" — compared in `_emit()`.
    final value = widget.initialValue;
    if (value != null && _canEdit) {
      _initialText = value.deciphered(_keyVault.passwordFor);
      _text.text = _initialText!;
    }

    // The key list may already be here — restore right away then.
    _keysLoaded = _keysCubit.state is EncryptionKeysReady;
    if (_keysLoaded) _restoreKeysOnReady();

    _keysCubit.load();
    // Not `initState` but a state change: `load()` is async, so the key
    // selection is made exactly when the keys arrive.
    _keysSub = _keysCubit.stream.listen((_) {
      if (!mounted || _keysLoaded) return;
      if (_keysCubit.state is! EncryptionKeysReady) return;
      setState(() {
        _keysLoaded = true;
        _restoreKeysOnReady();
      });
    });
  }

  StreamSubscription<EncryptionKeysState>? _keysSub;

  @override
  void didUpdateWidget(EncryptedTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    final prefill = widget.prefill;
    if (prefill == null || prefill == oldWidget.prefill) return;
    _applyPrefill(prefill);
  }

  /// Applies [EncryptedFieldPrefill]: selects keys by name and sets the text.
  /// The text only when all keys are available, otherwise the `"not decrypted"`
  /// placeholder would end up in the field.
  Future<void> _applyPrefill(EncryptedFieldPrefill prefill) async {
    for (final name in prefill.keys) {
      if (_hasPassword(name)) continue;
      // No password — the prompt dialog is shown only on an explicit request
      // from the form; here we silently leave the field as is, no key selected.
      return;
    }

    final state = _keysCubit.state;
    final byName = state is EncryptionKeysReady
        ? {for (final key in state.keys) key.name: key.id}
        : const <String, int>{};

    if (!mounted) return;
    setState(() {
      _selectedKeys
        ..clear()
        ..addAll([
          for (final name in prefill.keys)
            if (byName[name] case final id?) id,
        ]);
      _initialText = prefill.text;
      _text.text = prefill.text;
    });
    _emit();
  }

  /// Restores the key selection and the title text from [widget.initialValue].
  ///
  /// The text is set only when the title is decrypted (otherwise the
  /// `"not decrypted"` placeholder would end up in the field).
  void _restoreKeysOnReady() {
    final value = widget.initialValue;
    if (value == null) return;

    final state = _keysCubit.state;

    // Key selection — once, in the order of `keys`.
    if (_selectedKeys.isEmpty && value.keys?.isNotEmpty == true) {
      if (state is EncryptionKeysReady) {
        final byName = {for (final key in state.keys) key.name: key.id};
        for (final name in value.keys!) {
          final id = byName[name];
          if (id != null) _selectedKeys.add(id);
        }
      }
    }

    if (_initialText == null && _canEdit) {
      _initialText = value.deciphered(_keyVault.passwordFor);
      _text.text = _initialText!;
    }
  }

  @override
  void dispose() {
    _keysSub?.cancel();
    _text.dispose();
    super.dispose();
  }

  /// Compares the field text with the initial one and builds the form result.
  ///
  /// If the text did not change — report nothing (the field is not sent).
  void _emit() {
    final text = _text.text;

    // Creating: there is and cannot be an initial value — so whatever was
    // entered is already new. Without this branch the field would always stay
    // silent when creating (`_initialText == null`), and the form would save
    // with nothing.
    if (!_isEdit) {
      if (text.trim().isEmpty) return; // nothing entered yet
      final keys = _keyNames;
      widget.onChanged?.call(
        EncryptedValueChanged(
          LocalizedValue(value: _encrypt(text, keys), keys: keys),
        ),
      );
      return;
    }

    // Editing, but the text cannot be shown (not decrypted) — the field is
    // `disabled`, there is nothing to compare.
    if (_initialText == null) return;

    if (text == _initialText) return;

    if (text.trim().isEmpty) {
      widget.onChanged?.call(const EncryptedValueCleared());
      return;
    }

    final keys = _keyNames;
    widget.onChanged?.call(
      EncryptedValueChanged(
        LocalizedValue(value: _encrypt(text, keys), keys: keys),
      ),
    );
  }

  /// Encrypts with the passwords of the selected keys — in selection order.
  String _encrypt(String value, List<String> keys) {
    var result = value;
    for (final name in keys) {
      final password = _keyVault.passwordFor(name);
      if (password == null || password.isEmpty) continue;
      result = CryptoJsAes.encrypt(result, password);
    }
    return result;
  }

  /// Names of the selected keys in selection order — what the server expects.
  List<String> get _keyNames {
    final state = _keysCubit.state;
    final byId = state is EncryptionKeysReady
        ? {for (final key in state.keys) key.id: key.name}
        : const <int, String>{};
    return [
      for (final id in _selectedKeys)
        if (byId[id] case final name?) name,
    ];
  }

  /// Toggles a key; an undecrypted one first goes through the dialog.
  Future<void> _toggleKey(EncryptionKey key) async {
    if (_selectedKeys.contains(key.id)) {
      setState(() => _selectedKeys.remove(key.id));
      _emit();
      return;
    }
    if (!_hasPassword(key.name)) {
      final ok = await _decrypt(key);
      if (!ok || !mounted) return;
    }
    setState(() => _selectedKeys.add(key.id));
    _emit();
  }

  Future<bool> _decrypt(EncryptionKey key) async {
    final password = await showDialog<String>(
      context: context,
      builder: (context) => DecryptKeyDialog(
        cipherText: key.checkPhrase ?? '',
        initialKey: _keyVault.passwordFor(key.name),
      ),
    );
    if (password == null) return false;
    await _keyVault.save(key.name, password);
    // The password is here — the value may have become editable.
    //
    // Only the text of an **existing** value is restored here. When creating
    // there is no `initialValue`, `_initialText` stays `null`, and the old
    // `_text.text = _initialText ?? ''` wiped what the user had typed before
    // picking the key.
    if (mounted) {
      setState(() {
        if (_initialText == null &&
            _canEdit &&
            widget.initialValue != null) {
          _initialText =
              widget.initialValue!.deciphered(_keyVault.passwordFor);
          _text.text = _initialText ?? '';
        }
      });
    }
    // `save` notified the vault's listeners, and that rebuild happened
    // **before** the caller adds this key to `_selectedKeys`. Without a fresh
    // report the form keeps the value from before the key was picked — the key
    // is shown as selected and is not applied on save. The caller calls
    // `_emit()` once more after adding the key; this one is for the case when
    // the password was entered for an already selected key.
    _emit();
    return true;
  }

  @override
  Widget build(BuildContext context) {
    // The "not decrypted" placeholder is not put into the field: the
    // controller stays empty and unavailability shows as the disabled state.
    final canEdit = _canEdit && widget.enabled;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _text,
          enabled: canEdit,
          autofocus: widget.autofocus,
          maxLines: widget.maxLines,
          minLines: widget.minLines,
          textCapitalization: widget.textCapitalization,
          textInputAction: widget.textInputAction,
          onChanged: (_) => _emit(),
          decoration: InputDecoration(
            labelText: widget.label,
            hintText:
                _isEdit && !_canEdit ? 'encryptedField.encrypted'.tr() : null,
            border: widget.border,
            alignLabelWithHint: widget.alignLabelWithHint,
          ),
        ),
        const SizedBox(height: 16),
        KeysMultiSelect(
          cubit: _keysCubit,
          selected: _selectedKeys,
          onToggle: _toggleKey,
        ),
      ],
    );
  }
}
