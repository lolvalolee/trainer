import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../domain/models/related_object.dart';
import '../../../../domain/models/tag.dart';
import '../../../../resources/constants.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../../widgets/app_core/encrypted_text_field.dart';
import '../../../../widgets/app_core/tags_multi_select.dart';
import '../../cubits/notes/notes_cubit.dart';

/// Форма створення записки: текст (з шифруванням) і теги.
///
/// Шифрування — вся логіка в [EncryptedTextField] (вибір ключів, disabled без
/// пароля, зашифроване значення). Форма лише збирає результат і шле в кубіт.
///
/// [related] — необовʼязковий обʼєкт, до якого привʼязуємо коментар (напр.
/// тренування, коли форму відкрили зі списку). Якщо заданий — показуємо «на що
/// коментар» і шлемо `object_id` + `content_type_id`.
class NoteCreateScreen extends StatefulWidget {
  const NoteCreateScreen({super.key, this.related});

  final RelatedObject? related;

  @override
  State<NoteCreateScreen> createState() => _NoteCreateScreenState();
}

class _NoteCreateScreenState extends State<NoteCreateScreen> {
  final NotesCubit _cubit = Modular.get<NotesCubit>();

  /// Что поле отправит в `value`: не трогали / очистили / поменяли.
  EncryptedFieldValue _value = const EncryptedValueUnchanged();

  /// Вибрані теги — назвами (сервер сам створює відсутні).
  final List<String> _tags = [];

  /// Наявні теги для підказок.
  List<String> _suggestions = const [];

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadTags();
  }

  Future<void> _loadTags() async {
    final tags = await _cubit.loadTags();
    if (!mounted) return;
    setState(() => _suggestions = [for (final Tag tag in tags) tag.name]);
  }

  Future<void> _save() async {
    // Здесь только создание: «не трогали» = пусто, отправлять нечего.
    final value = _value;
    if (value is! EncryptedValueChanged || _saving) return;

    setState(() => _saving = true);
    final ok = await _cubit.add(
      value: value.value.value,
      keys: value.value.keys ?? const [],
      tags: _tags,
      related: widget.related,
    );
    if (!mounted) return;

    setState(() => _saving = false);
    if (ok) {
      AppNotice.success('notes.created'.tr());
      Navigator.of(context).pop();
    } else {
      AppNotice.error('notes.createError'.tr());
    }
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'notes.createTitle'.tr(),
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // До чого коментар — показуємо, лише якщо ціль передано.
                    if (widget.related case final related?) ...[
                      _RelatedBanner(title: related.title),
                      const SizedBox(height: 16),
                    ],
                    // Шифроване поле — вся логика в `EncryptedTextField`
                    // (disabled без пароля, заглушка не пишется).
                    EncryptedTextField(
                      label: 'notes.text'.tr(),
                      autofocus: true,
                      enabled: !_saving,
                      maxLines: null,
                      minLines: 3,
                      border: const OutlineInputBorder(),
                      alignLabelWithHint: true,
                      onChanged: (v) => setState(() => _value = v),
                    ),
                    const SizedBox(height: 16),
                    TagsMultiSelect(
                      label: 'notes.tags'.tr(),
                      selected: _tags,
                      suggestions: _suggestions,
                      onAdd: (name) => setState(() => _tags.add(name)),
                      onRemove: (name) => setState(() => _tags.remove(name)),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Кнопка збереження — спільна, внизу.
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

/// Плашка «до чого коментар» — показує заголовок цільового обʼєкта.
class _RelatedBanner extends StatelessWidget {
  const _RelatedBanner({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(cardRadius),
      ),
      child: Row(
        children: [
          Icon(Icons.link, size: 20, color: theme.colorScheme.outline),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.bodyMedium,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
