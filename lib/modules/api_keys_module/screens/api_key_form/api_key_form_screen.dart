import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../cubits/api_keys_cubit.dart';
import '../../../../widgets/app_core/submit_button.dart';

/// The API key creation screen.
///
/// The server expects `{ name, key }` — both fields are required. Editing a
/// created key is not supported: only creating and deleting from the list.
class ApiKeyFormScreen extends StatefulWidget {
  const ApiKeyFormScreen({super.key});

  @override
  State<ApiKeyFormScreen> createState() => _ApiKeyFormScreenState();
}

class _ApiKeyFormScreenState extends State<ApiKeyFormScreen> {
  final ApiKeysCubit _cubit = Modular.get<ApiKeysCubit>();

  final _name = TextEditingController();
  final _key = TextEditingController();

  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _key.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final name = _name.text.trim();
    final key = _key.text.trim();
    if (name.isEmpty || key.isEmpty) return;

    setState(() => _busy = true);
    final ok = await _cubit.add(name: name, key: key);
    if (!mounted) return;
    setState(() => _busy = false);

    if (ok) {
      Modular.to.pop();
    } else {
      // The error text is the server's own (`detail`).
      AppNotice.error(_cubit.takeError() ?? 'common.error'.tr());
    }
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'apiKeys.createTitle'.tr(),
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 24),
          children: [
            TextField(
              controller: _name,
              autofocus: true,
              decoration: InputDecoration(labelText: 'common.name'.tr()),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _key,
              maxLines: 5,
              minLines: 3,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: 'apiKeys.key'.tr(),
                alignLabelWithHint: true,
              ),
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
