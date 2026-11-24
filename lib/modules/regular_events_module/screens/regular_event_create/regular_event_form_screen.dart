import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../domain/models/regular_event.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../../widgets/app_core/encrypted_text_field.dart';
import '../../../../widgets/app_core/tags_multi_select.dart';
import '../../cubits/regular_events/regular_events_cubit.dart';
import '../../../../widgets/app_core/submit_button.dart';

/// The regular event form — creating or editing.
///
/// The name (encrypted, as for habits and exercises), the tags and the "public"
/// flag. When [event] is passed it is the edit mode: the fields are filled in
/// from the event and "Save" sends a `PATCH`. Otherwise it creates (`POST`).
class RegularEventFormScreen extends StatefulWidget {
  const RegularEventFormScreen({super.key, this.event});

  /// The event being edited; `null` means the create mode.
  final RegularEvent? event;

  @override
  State<RegularEventFormScreen> createState() => _RegularEventFormScreenState();
}

class _RegularEventFormScreenState extends State<RegularEventFormScreen> {
  final RegularEventsCubit _cubit = Modular.get<RegularEventsCubit>();

  /// What the name field hands to `PATCH`: not touched, cleared or changed. All
  /// the encryption logic lives inside [EncryptedTextField].
  EncryptedFieldValue _name = const EncryptedValueUnchanged();

  /// The chosen tag names.
  final List<String> _tags = [];

  /// The existing tags — suggestions for the multi-select.
  List<String> _tagSuggestions = const [];

  bool _public = false;
  bool _saving = false;

  /// The edit mode (an event was passed in).
  bool get _isEdit => widget.event != null;

  @override
  void initState() {
    super.initState();
    final event = widget.event;
    if (event != null) {
      // The edit mode: the remaining fields are filled in from the event. The
      // name lives in `EncryptedTextField`, which restores the text and keys
      // itself.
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
      // Creating: the name is required. If it is empty (only spaces) the error
      // is shown at once, without a request: the server has nothing to add
      // here.
      if (change is! EncryptedValueChanged) {
        setState(() => _saving = false);
        AppNotice.error('regularEvents.nameRequired'.tr());
        return;
      }
      ok = await _cubit.add(
        value: change.value.value,
        keys: change.value.keys ?? const [],
        tags: _tags,
        public: _public,
      );
    } else {
      // `PATCH` is a diff: not touched — no field in the body; cleared —
      // `null`.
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

  /// Shows the result of saving and closes the form on success.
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
        title: _isEdit
            ? 'regularEvents.editTitle'.tr()
            : 'regularEvents.createTitle'.tr(),
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // The encrypted field — all the logic is inside
                    // `EncryptedTextField`.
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
