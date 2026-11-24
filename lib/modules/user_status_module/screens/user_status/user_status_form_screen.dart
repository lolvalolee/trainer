import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../domain/models/localized_value.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../../widgets/app_core/encrypted_text_field.dart';
import '../../cubits/user_status_cubit.dart';
import '../../../../widgets/app_core/submit_button.dart';

/// The status creation screen (`POST /api/user-status/`).
///
/// The name is an encrypted field: [EncryptedTextField] keeps the key choice,
/// encrypts the text with their passwords and hands over a ready
/// `{value, keys}`. There are no other fields: `on` is set by the server's own
/// default and toggled from the list.
class UserStatusFormScreen extends StatefulWidget {
  const UserStatusFormScreen({super.key});

  @override
  State<UserStatusFormScreen> createState() => _UserStatusFormScreenState();
}

class _UserStatusFormScreenState extends State<UserStatusFormScreen> {
  final UserStatusCubit _cubit = Modular.get<UserStatusCubit>();

  /// The value ready to be sent (`null` when the field was left empty).
  LocalizedValue? _name;

  bool _busy = false;

  Future<void> _submit() async {
    if (_busy) return;
    final name = _name;
    if (name == null || name.value.trim().isEmpty) return;

    setState(() => _busy = true);
    final ok = await _cubit.create(name);
    if (!mounted) return;
    setState(() => _busy = false);

    if (ok) {
      Modular.to.pop();
    } else {
      // The error text is the server's own (`detail`).
      AppNotice.error(_cubit.takeError() ?? 'common.error'.tr());
    }
  }

  /// The field changed: an encrypted value, cleared, or not touched.
  void _onNameChanged(EncryptedFieldValue value) {
    setState(() {
      _name = switch (value) {
        EncryptedValueChanged(:final value) => value,
        _ => null,
      };
    });
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'userStatus.createTitle'.tr(),
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 24),
          children: [
            EncryptedTextField(
              label: 'common.name'.tr(),
              autofocus: true,
              onChanged: _onNameChanged,
            ),
            const SizedBox(height: 32),
            SubmitButton(
              label: 'common.add'.tr(),
              saving: _busy,
              onPressed: _busy ? null : _submit,
            ),
          ],
        ),
      );
}
