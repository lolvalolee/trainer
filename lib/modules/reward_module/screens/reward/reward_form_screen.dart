import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../domain/models/localized_value.dart';
import '../../../../domain/models/reward.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../../widgets/app_core/encrypted_text_field.dart';
import '../../cubits/reward_cubit.dart';
import '../../../../widgets/app_core/submit_button.dart';

/// The reward form — a standalone screen shared by creating and editing.
///
/// There is a single field, the name (encrypted). An empty [rewardId] means
/// create, otherwise edit (the reward is taken from the cubit state by id).
/// There are no tabs: a reward has no `extra_data`.
class RewardFormScreen extends StatefulWidget {
  const RewardFormScreen({super.key, this.rewardId});

  final int? rewardId;

  @override
  State<RewardFormScreen> createState() => _RewardFormScreenState();
}

class _RewardFormScreenState extends State<RewardFormScreen> {
  final RewardCubit _cubit = Modular.get<RewardCubit>();

  /// The value ready to send (or `null` when the field was not filled in).
  LocalizedValue? _name;

  /// The original name (for editing) — `EncryptedTextField` renders it
  /// itself.
  LocalizedValue? _initialName;

  bool _saving = false;

  bool get _isEdit => widget.rewardId != null;

  @override
  void initState() {
    super.initState();
    _initialName = _findReward()?.name;
    // The keys are loaded at app start (`App._initialise`), so the list is
    // already there by the time the user starts typing the name.
  }

  /// Finds the reward in the cubit state by id (the list is already
  /// loaded).
  Reward? _findReward() {
    final id = widget.rewardId;
    if (id == null) return null;
    return _cubit.findById(id);
  }

  /// The field changed: an encrypted value, "cleared" or "not touched".
  void _onNameChanged(EncryptedFieldValue value) {
    setState(() {
      _name = switch (value) {
        EncryptedValueChanged(:final value) => value,
        _ => null,
      };
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    final name = _name;
    if (name == null || name.value.trim().isEmpty) return;

    setState(() => _saving = true);
    final ok = await _cubit.save(id: widget.rewardId, name: name);
    if (!mounted) return;
    setState(() => _saving = false);

    if (ok) {
      Modular.to.pop();
    } else {
      // The error text is the one the server returned (`detail`).
      AppNotice.error(_cubit.takeError() ?? 'common.saveError'.tr());
    }
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: _isEdit ? 'rewards.editTitle'.tr() : 'rewards.createTitle'.tr(),
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: EncryptedTextField(
                  label: 'common.name'.tr(),
                  initialValue: _initialName,
                  autofocus: !_isEdit,
                  enabled: !_saving,
                  onChanged: _onNameChanged,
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
