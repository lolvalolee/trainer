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
import '../../../../widgets/app_core/submit_button.dart';

/// The note creation form: the text (with encryption) and the tags.
///
/// Encryption — the whole logic lives in [EncryptedTextField] (key selection,
/// disabled without a password, the encrypted value). The form only collects
/// the result and sends it to the cubit.
///
/// [related] is an optional object the comment is linked to (a training, say,
/// when the form was opened from its list). When it is set, "what the comment
/// is about" is shown and `object_id` + `content_type_id` are sent.
class NoteCreateScreen extends StatefulWidget {
  const NoteCreateScreen({super.key, this.related});

  final RelatedObject? related;

  @override
  State<NoteCreateScreen> createState() => _NoteCreateScreenState();
}

class _NoteCreateScreenState extends State<NoteCreateScreen> {
  final NotesCubit _cubit = Modular.get<NotesCubit>();

  /// What the field will send as `value`: untouched / cleared / changed.
  EncryptedFieldValue _value = const EncryptedValueUnchanged();

  /// The chosen tags by name (the server creates the missing ones itself).
  final List<String> _tags = [];

  /// The existing tags used as suggestions.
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
    // Creation only: "untouched" means empty, there is nothing to send.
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
                    // What the comment is about — only when a target is
                    // passed.
                    if (widget.related case final related?) ...[
                      _RelatedBanner(title: related.title),
                      const SizedBox(height: 16),
                    ],
                    // The encrypted field — the whole logic lives in
                    // `EncryptedTextField` (disabled without a password, the
                    // placeholder is never saved).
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
            // The save button — shared, at the bottom.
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

/// The "what the comment is about" banner — shows the target object's
/// title.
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
