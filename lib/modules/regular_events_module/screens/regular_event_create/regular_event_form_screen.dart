import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../domain/models/regular_event.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../../widgets/app_core/encrypted_text_field.dart';
import '../../../../widgets/app_core/tags_multi_select.dart';
import '../../cubits/regular_events/regular_events_cubit.dart';

/// Форма регулярної події — створення або редагування.
///
/// Назва (з шифруванням, як у привычок/вправ), теги й ознака «публічна».
/// Якщо передано [event] — це режим редагування: поля заповнюються з події,
/// а «Зберегти» робить `PATCH`. Інакше — створення (`POST`).
class RegularEventFormScreen extends StatefulWidget {
  const RegularEventFormScreen({super.key, this.event});

  /// Подія для редагування; `null` — режим створення.
  final RegularEvent? event;

  @override
  State<RegularEventFormScreen> createState() => _RegularEventFormScreenState();
}

class _RegularEventFormScreenState extends State<RegularEventFormScreen> {
  final RegularEventsCubit _cubit = Modular.get<RegularEventsCubit>();

  /// Що поле назви віддасть у `PATCH`: не трогали / очистили / поменяли.
  /// Вся логіка шифрування — всередині [EncryptedTextField].
  EncryptedFieldValue _name = const EncryptedValueUnchanged();

  /// вибрані назви тегів.
  final List<String> _tags = [];

  /// Наявні теги — для підказок у мультиселекті.
  List<String> _tagSuggestions = const [];

  bool _public = false;
  bool _saving = false;

  /// Режим редагування (передано [widget.event]).
  bool get _isEdit => widget.event != null;

  @override
  void initState() {
    super.initState();
    final event = widget.event;
    if (event != null) {
      // Режим редагування: заповнюємо решту полів з події. Назва — у
      // `EncryptedTextField`, який сам відновить текст і ключі.
      _tags.addAll(event.tags);
      _public = event.public;
    }
    _loadTags();
  }

  Future<void> _loadTags() async {
    final tags = await _cubit.loadTags();
    if (!mounted) return;
    setState(() => _tagSuggestions = [for (final tag in tags) tag.name]);
  }

  Future<void> _save() async {
    if (_saving) return;

    final event = widget.event;
    final change = _name;

    setState(() => _saving = true);
    final bool ok;
    if (event == null) {
      // Створення: назва обовʼязкова. Якщо її не ввели (тільки пробільні) —
      // одразу помилка, без запиту: сервер тут нічого нового не скаже.
      if (change is! EncryptedValueChanged) {
        setState(() => _saving = false);
        AppNotice.error('Введіть назву');
        return;
      }
      ok = await _cubit.add(
        value: change.value.value,
        keys: change.value.keys ?? const [],
        tags: _tags,
        public: _public,
      );
    } else {
      // `PATCH` — диф: не трогали — поля в тілі немає; очистили — `null`.
      ok = await _cubit.update(
        id: event.id,
        value: change is EncryptedValueChanged ? change.value.value : null,
        keys: change is EncryptedValueChanged ? change.value.keys : null,
        clearName: change is EncryptedValueCleared,
        tags: _tags,
        public: _public,
      );
    }
    _finish(ok, isCreate: event == null);
  }

  /// Показує результат збереження й закриває форму при успіху.
  void _finish(bool ok, {required bool isCreate}) {
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      AppNotice.success(
        (isCreate ? 'regularEvents.created' : 'regularEvents.updated').tr(),
      );
      Navigator.of(context).pop();
    } else {
      AppNotice.error(
        (isCreate ? 'regularEvents.createError' : 'regularEvents.updateError')
            .tr(),
      );
    }
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: _isEdit ? 'Редагувати подію' : 'regularEvents.createTitle'.tr(),
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Шифроване поле — уся логіка в `EncryptedTextField`.
                    EncryptedTextField(
                      label: 'regularEvents.name'.tr(),
                      initialValue: widget.event?.name,
                      autofocus: true,
                      enabled: !_saving,
                      onChanged: (v) => setState(() => _name = v),
                    ),
                    const SizedBox(height: 16),
                    TagsMultiSelect(
                      label: 'regularEvents.tags'.tr(),
                      selected: _tags,
                      suggestions: _tagSuggestions,
                      onAdd: (tag) => setState(() => _tags.add(tag)),
                      onRemove: (tag) => setState(() => _tags.remove(tag)),
                    ),
                    const SizedBox(height: 16),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('regularEvents.public'.tr()),
                      value: _public,
                      onChanged: (value) => setState(() => _public = value),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text('common.save'.tr()),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      );
}
