import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:flutter_starter/data/repositories/encryption_key_repository.dart';
import 'package:flutter_starter/data/repositories/key_vault_repository.dart';
import 'package:flutter_starter/domain/models/encryption_key.dart';
import 'package:flutter_starter/modules/encryption_keys_module/cubits/encryption_keys_cubit.dart';
import 'package:flutter_starter/utils/cryptojs_aes.dart';
import 'package:flutter_starter/widgets/app_core/encrypted_text_field.dart';
import 'package:flutter_test/flutter_test.dart';
/// Guards the create-mode text against being wiped by the password dialog.
///
/// The bug: on a create screen the user types a text, then picks an
/// encryption key. The field asks for the key password (`DecryptKeyDialog`)
/// and `_decrypt` did `_text.text = _initialText ?? ''`. When creating there is
/// no `initialValue`, so `_initialText` is always `null` — the input
/// disappeared right after the password was entered.
void main() {
  setUpAll(() {
    Modular.init(_TestModule(_FakeKeyRepository()));
  });

  tearDownAll(Modular.dispose);

  setUp(() {
    Modular.get<KeyVaultRepository>().clear();
  });

  testWidgets('the text typed before picking a key survives the password',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EncryptedTextField(
            label: 'notes.text',
            onChanged: (_) {},
          ),
        ),
      ),
    );
    // The key list arrives after the widget is on screen (the real flow: the
    // cubit loads it at start-up and the field listens to the state).
    await Modular.get<EncryptionKeysCubit>().load();
    await tester.pumpAndSettle();

    // The user types the text first.
    await tester.enterText(find.byType(TextField).first, 'my secret note');
    await tester.pump();

    // Then picks the key: the dropdown opens on a tap, the list itself is an
    // overlay shown only after that.
    await tester.tap(find.byIcon(Icons.arrow_drop_down));
    await tester.pumpAndSettle();
    await tester.tap(find.text('main key'));
    await tester.pumpAndSettle();

    // The password for the key, as the dialog asks it.
    await tester.enterText(
      find.byType(TextField).last,
      'password',
    );
    await tester.tap(find.text('common.ok'));
    await tester.pumpAndSettle();

    // The typed text is still in the field.
    expect(find.text('my secret note'), findsOneWidget);
  });
}

/// A stub repository: one key with a check phrase the dialog accepts.
class _FakeKeyRepository implements EncryptionKeyRepository {
  @override
  Future<List<EncryptionKey>> fetchKeys() async => [
        EncryptionKey(
          id: 1,
          name: 'main key',
          // The dialog decrypts this with the password the test types.
          checkPhrase: CryptoJsAes.encrypt('check', 'password'),
        ),
      ];

  @override
  Future<EncryptionKey> createKey({
    required String name,
    String? checkPhrase,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> deleteKey(int id) => throw UnimplementedError();
}

/// A stub module: the vault + the key list the widget asks for.
class _TestModule extends Module {
  _TestModule(this.repository);

  final EncryptionKeyRepository repository;

  @override
  void binds(i) {
    i.addSingleton(KeyVaultRepository.new);
    i.addSingleton(
      () => EncryptionKeysCubit(repository: repository),
    );
  }
}

