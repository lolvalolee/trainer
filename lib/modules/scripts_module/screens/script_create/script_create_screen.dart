import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../cubits/scripts/scripts_cubit.dart';
import '../../../../widgets/app_core/submit_button.dart';

/// The form creating a script handler.
///
/// The fields follow the `POST /api/handler/` contract:
/// - `path` — the script path (required);
/// - `name` — the name (required);
/// - `description` — the description (optional);
/// - `max_outgoing_requests` — the request limit (`null` when not set);
/// - `disabled` — whether the script is disabled.
class ScriptCreateScreen extends StatefulWidget {
  const ScriptCreateScreen({super.key});

  @override
  State<ScriptCreateScreen> createState() => _ScriptCreateScreenState();
}

class _ScriptCreateScreenState extends State<ScriptCreateScreen> {
  final ScriptsCubit _cubit = Modular.get<ScriptsCubit>();

  final TextEditingController _path = TextEditingController();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _description = TextEditingController();
  final TextEditingController _maxOutgoingRequests = TextEditingController();

  /// Whether the script is disabled. Enabled by default.
  bool _disabled = false;

  bool _saving = false;

  @override
  void dispose() {
    _path.dispose();
    _name.dispose();
    _description.dispose();
    _maxOutgoingRequests.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;

    final path = _path.text.trim();
    final name = _name.text.trim();
    if (path.isEmpty || name.isEmpty) {
      AppNotice.error('scripts.pathAndNameRequired'.tr());
      return;
    }

    // An empty limit is sent as `null` (the server falls back to its own).
    final maxRaw = _maxOutgoingRequests.text.trim();
    final maxOutgoingRequests = maxRaw.isEmpty ? null : int.tryParse(maxRaw);
    if (maxRaw.isNotEmpty && maxOutgoingRequests == null) {
      AppNotice.error('scripts.limitNotNumber'.tr());
      return;
    }

    setState(() => _saving = true);
    final ok = await _cubit.create(
      path: path,
      name: name,
      description: _description.text.trim(),
      maxOutgoingRequests: maxOutgoingRequests,
      disabled: _disabled,
    );
    if (!mounted) return;

    setState(() => _saving = false);
    if (ok) {
      AppNotice.success('scripts.handlerCreated'.tr());
      Navigator.of(context).pop();
    } else {
      // The error text is the server's own (`detail`).
      AppNotice.error(_cubit.takeError() ?? 'common.error'.tr());
    }
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'scripts.createTitle'.tr(),
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _path,
                      decoration: InputDecoration(
                        labelText: 'scripts.path'.tr(),
                        hintText: 'dev/test.py',
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _name,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        labelText: 'common.name'.tr(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _description,
                      minLines: 1,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        labelText: 'common.description'.tr(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _maxOutgoingRequests,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      decoration: InputDecoration(
                        labelText: 'scripts.maxOutgoing'.tr(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('scripts.disabled'.tr()),
                      value: _disabled,
                      onChanged: (value) =>
                          setState(() => _disabled = value),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            SubmitButton(
              label: 'common.save'.tr(),
              saving: _saving,
              onPressed: _saving ? null : _save,
            ),
            const SizedBox(height: 12),
          ],
        ),
      );
}
