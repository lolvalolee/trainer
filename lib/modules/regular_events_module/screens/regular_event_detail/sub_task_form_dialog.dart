import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../domain/models/localized_value.dart';
import '../../../../domain/models/sub_task.dart';
import '../../../../widgets/app_core/encrypted_text_field.dart';

/// The sub-task form in a dialog — shared by creating and editing.
///
/// Three fields: the title and the description (encrypted, through
/// [EncryptedTextField]) and the status (a pick from [SubTask.statuses]). It
/// sends nothing itself: it returns a `SubTaskDraft` through `Navigator.pop`,
/// and the cubit decides which request saves it. So the form knows neither about
/// `create` nor about `PUT`.
class SubTaskFormDialog extends StatefulWidget {
  const SubTaskFormDialog({super.key, this.initial});

  /// `null` creates; otherwise [initial] is edited.
  final SubTask? initial;

  /// Opens the dialog and returns what was entered (or `null` when
  /// cancelled).
  static Future<SubTaskDraft?> show(BuildContext context, {SubTask? initial}) =>
      showDialog<SubTaskDraft>(
        context: context,
        builder: (_) => SubTaskFormDialog(initial: initial),
      );

  @override
  State<SubTaskFormDialog> createState() => _SubTaskFormDialogState();
}

class _SubTaskFormDialogState extends State<SubTaskFormDialog> {
  /// "Not touched" — the value from [SubTaskFormDialog.initial] is sent.
  EncryptedFieldValue? _title;
  EncryptedFieldValue? _description;

  late String _status = widget.initial?.status ?? SubTask.statusNew;

  /// `true` when the title ends up empty — then there is nothing to save.
  bool _titleMissing = false;

  /// The field's resulting value: changed, cleared (`null`) or the previous
  /// one.
  LocalizedValue? _resolved(EncryptedFieldValue? changed, LocalizedValue? old) =>
      switch (changed) {
        EncryptedValueChanged(:final value) => value,
        EncryptedValueCleared() => null,
        _ => old,
      };

  void _submit() {
    final title = _resolved(_title, widget.initial?.title);
    if (title == null || title.value.trim().isEmpty) {
      setState(() => _titleMissing = true);
      return;
    }
    Navigator.of(context).pop(
      SubTaskDraft(
        title: title,
        description: _resolved(_description, widget.initial?.description),
        status: _status,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(
          widget.initial == null
              ? 'regularEvents.subTasks.create'.tr()
              : 'regularEvents.subTasks.edit'.tr(),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              EncryptedTextField(
                label: 'regularEvents.subTasks.title'.tr(),
                initialValue: widget.initial?.title,
                autofocus: widget.initial == null,
                onChanged: (value) => setState(() {
                  _title = value;
                  _titleMissing = false;
                }),
              ),
              if (_titleMissing)
                Padding(
                  padding: const EdgeInsets.only(left: 12, top: 4),
                  child: Text(
                    'regularEvents.subTasks.titleRequired'.tr(),
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              EncryptedTextField(
                label: 'regularEvents.subTasks.description'.tr(),
                initialValue: widget.initial?.description,
                maxLines: null,
                minLines: 2,
                onChanged: (value) => setState(() => _description = value),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _status,
                decoration: InputDecoration(
                  labelText: 'regularEvents.subTasks.status'.tr(),
                  border: const OutlineInputBorder(),
                ),
                items: [
                  for (final status in SubTask.statuses)
                    DropdownMenuItem(
                      value: status,
                      child: Text('regularEvents.subTasks.status_$status'.tr()),
                    ),
                ],
                onChanged: (value) =>
                    setState(() => _status = value ?? _status),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('common.cancel'.tr()),
          ),
          FilledButton(
            onPressed: _submit,
            child: Text('common.save'.tr()),
          ),
        ],
      );
}

/// What was entered in the sub-task form. The cubit turns it into a request.
class SubTaskDraft {
  const SubTaskDraft({
    required this.title,
    this.description,
    required this.status,
  });

  final LocalizedValue title;

  /// `null` means the description was cleared (or was never there).
  final LocalizedValue? description;

  final String status;
}
