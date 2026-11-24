import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:flutter_starter/data/repositories/key_vault_repository.dart';
import 'package:flutter_starter/domain/models/localized_value.dart';
import 'package:flutter_starter/utils/cryptojs_aes.dart';
import 'package:flutter_starter/widgets/app_core/deciphered_text.dart';
import 'package:flutter_test/flutter_test.dart';

/// Checks that [DecipheredText] rebuilds itself when a password is entered.
///
/// The reason this belongs in a test: `EncryptionKeysCubit` emits nothing when
/// a password is typed (it only knows the key list), so the event comes from
/// `KeyVaultRepository`. If someone removes `notifyListeners()` there or the
/// subscription in the widget, the "not decrypted" placeholder stays on screen
/// and no other check would notice.
void main() {
  setUpAll(() {
    Modular.init(_TestModule());
  });

  tearDownAll(Modular.dispose);

  // Every test starts with an empty vault: a password from the previous one
  // must not leak in.
  setUp(() => Modular.get<KeyVaultRepository>().clear());

  testWidgets('the text is deciphered after the password is saved',
      (tester) async {
    final vault = Modular.get<KeyVaultRepository>();
    final value = LocalizedValue(
      value: CryptoJsAes.encrypt('Secret', 'password'),
      keys: const ['k'],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: DecipheredText(value: value)),
      ),
    );

    // No password yet — the placeholder, not the text.
    expect(find.text('not decrypted'), findsOneWidget);
    expect(find.text('Secret'), findsNothing);

    // A password was entered: the event comes from the vault, the screen is
    // not rebuilt as a whole.
    await vault.save('k', 'password');
    await tester.pump();

    expect(find.text('Secret'), findsOneWidget);
    expect(find.text('not decrypted'), findsNothing);
  });

  testWidgets('emptyText is shown instead of an empty result', (tester) async {
    final vault = Modular.get<KeyVaultRepository>();
    final value = LocalizedValue(
      value: CryptoJsAes.encrypt('   ', 'password'),
      keys: const ['k'],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DecipheredText(value: value, emptyText: 'no name'),
        ),
      ),
    );

    await vault.save('k', 'password');
    await tester.pump();

    expect(find.text('no name'), findsOneWidget);
  });
}

/// A stub module: the password vault only, the widget needs nothing else.
class _TestModule extends Module {
  @override
  void binds(i) => i.addSingleton(KeyVaultRepository.new);
}
