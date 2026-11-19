import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../domain/models/localized_value.dart';
import '../../../../domain/models/sub_task.dart';
import '../../../../widgets/app_core/encrypted_text_field.dart';

/// Форма подзадачи в модальном окне — общая для создания и редактирования.
///
/// Показывает три поля: заголовок и опис (шифрованные — [EncryptedTextField])
/// и статус (выбор из [SubTask.statuses]). Ничего не отправляет сама:
/// возвращает `SubTaskDraft` через `Navigator.pop`, а кубит решает, каким
/// запросом его сохранить. Так форма не знает ни про `create`, ни про `PUT`.
class SubTaskFormDialog extends StatefulWidget {
  const SubTaskFormDialog({super.key, this.initial});

  /// `null` — создание; иначе — редактирование [initial].
  final SubTask? initial;

  /// Открывает диалог и возвращает введённое (или `null`, если отменили).
  static Future<SubTaskDraft?> show(BuildContext context, {SubTask? initial}) =>
      showDialog<SubTaskDraft>(
        context: context,
        builder: (_) => SubTaskFormDialog(initial: initial),
      );

  @override
  State<SubTaskFormDialog> createState() => _SubTaskFormDialogState();
}

class _SubTaskFormDialogState extends State<SubTaskFormDialog> {
  /// «Поле не трогали» — серверу отдаём значение из [SubTaskFormDialog.initial].
  EncryptedFieldValue? _title;
  EncryptedFieldValue? _description;

  late String _status = widget.initial?.status ?? SubTask.statusNew;

  /// `true`, если заголовок в итоге пуст — тогда сохранять нечего.
  bool _titleMissing = false;

  /// Итоговое значение поля: изменённое, очищенное (`null`) или прежнее.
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

/// То, что ввели в форме подзадачи. Кубит превращает это в запрос.
class SubTaskDraft {
  const SubTaskDraft({
    required this.title,
    this.description,
    required this.status,
  });

  final LocalizedValue title;

  /// `null` — описание очистили (или его не было).
  final LocalizedValue? description;

  final String status;
}
