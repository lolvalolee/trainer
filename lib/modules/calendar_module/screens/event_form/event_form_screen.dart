import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../data/repositories/key_vault_repository.dart';
import '../../../../data/repositories/regular_event_repository.dart';
import '../../../../domain/models/event.dart';
import '../../../../domain/models/extra_field.dart';
import '../../../../domain/models/regular_event.dart';
import '../../../../utils/timezone_iso.dart';
import '../../../../widgets/app_core/app_message.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../domain/models/localized_value.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../../widgets/app_core/datetime_field.dart';
import '../../../../widgets/app_core/encrypted_text_field.dart';
import '../../../../widgets/app_core/extra_field_row.dart';
import '../../../core/auth_cubit.dart';
import '../../cubits/event_form/event_form_cubit.dart';

/// Форма события — створення й редагування в одному екрані.
///
/// Поля: `title` (шифроване — `TextField` + набір ключів), `start`, `end`,
/// `regular_event` (вибір регулярної події) і `extra_data` (довільні поля).
/// [eventId] порожній — створення; інакше — редагування, событие довантажує
/// [EventFormCubit] за id.
class EventFormScreen extends StatefulWidget {
  const EventFormScreen({super.key, this.eventId, this.regularEventId});

  /// Событие для редагування; `null` — режим створення.
  final int? eventId;

  /// Попередньо вибрана регулярна подія (коли прийшли з її екрана).
  final int? regularEventId;

  @override
  State<EventFormScreen> createState() => _EventFormScreenState();
}

class _EventFormScreenState extends State<EventFormScreen> {
  final EventFormCubit _cubit = Modular.get<EventFormCubit>();
  final KeyVaultRepository _keyVault = Modular.get<KeyVaultRepository>();
  final AuthCubit _auth = Modular.get<AuthCubit>();

  /// Репозиторій регулярних подій — лише заради списку для поля
  /// `regular_event`. Оголошений у модулі календаря (див. `CalendarModule`).
  late final RegularEventRepository _regularEvents =
      Modular.get<RegularEventRepository>();

  /// Что поля формы отправят в `title`: не трогали / очистили / поменяли.
  EncryptedFieldValue _title = const EncryptedValueUnchanged();

  /// Начальное значение для [EncryptedTextField] (в режиме редактирования).
  LocalizedValue? _initialTitle;

  /// Довільні поля `extra_data` з унікальним id для стабільних ключів.
  final List<_ExtraEntry> _extraFields = [];
  int _nextExtraId = 0;

  /// Обраний час у **локальних** компонентах; ISO з офсетом будуємо при
  /// збереженні, як `AssignToMainPageTab`.
  DateTime? _start;
  DateTime? _end;

  /// Вибрана регулярна подія (id).
  int? _regularEventId;

  /// Список регулярних подій для випадаючого поля.
  List<RegularEvent> _regularEventOptions = const [];

  bool _saving = false;

  /// Чи вже заповнили поля з завантаженого события (щоб не робити це двічі).
  bool _filled = false;

  /// Чужі id — щоб понимать, чи змінилися `start`/`end`/`regular_event`
  /// відносно того, що прийшло з сервера (в `PATCH` іде лише диф).
  String? _initialStart;
  String? _initialEnd;
  int? _initialRegularEvent;

  bool get _isEdit => widget.eventId != null;

  @override
  void initState() {
    super.initState();
    _regularEventId = widget.regularEventId;
    _loadRegularEvents();
    if (_isEdit) {
      _cubit.load(widget.eventId!);
    }
  }

  @override
  void dispose() {
    super.dispose();
  }

  /// Вантажить регулярні події для поля `regular_event`.
  Future<void> _loadRegularEvents() async {
    try {
      final events = await _regularEvents.fetchEvents();
      if (!mounted) return;
      setState(() => _regularEventOptions = events);
    } catch (_) {
      // Просто лишимо поле порожнім — событие все одно можна зберегти.
    }
  }

  /// Заповнює поля з события (один раз, у режимі редагування).
  void _fillFrom(Event event) {
    if (_filled) return;
    _filled = true;

    _initialTitle = event.title;
    _start = _parse(event.start);
    _end = _parse(event.end);
    _regularEventId ??= event.regularEvent;
    _initialStart = event.start;
    _initialEnd = event.end;
    _initialRegularEvent = event.regularEvent;

    final extra = event.extraData;
    if (extra != null) {
      for (final entry in extra.entries) {
        _extraFields.add(
          _ExtraEntry(
            _nextExtraId++,
            ExtraField(
              name: entry.key,
              type: _inferType(entry.value),
              rawValue: '${entry.value}',
            ),
          ),
        );
      }
    }
  }

  DateTime? _parse(String? iso) => iso == null ? null : DateTime.tryParse(iso);

  /// ISO з офсетом зони профілю або `null`, якщо час не обрано.
  String? _iso(DateTime? value) =>
      value == null ? null : toIsoWithTimezone(value, _auth.state.user?.timezone);

  /// Орієнтовний тип значення з `extra_data` (для відображення в редакторі).
  ExtraFieldType _inferType(Object? value) {
    if (value is int) return ExtraFieldType.integer;
    if (value is String && DateTime.tryParse(value) != null) {
      return ExtraFieldType.datetime;
    }
    return ExtraFieldType.string;
  }

  Future<void> _save() async {
    if (_saving) return;

    // Пусто (только пробельные) — отправляем `title: null`, сервер сам
    // решит, принять ли; его `detail` покажем. Своих фраз не придумываем.
    // `null` здесь — «очищено», а `EncryptedValueUnchanged` — «не трогали»:
    // в `PATCH` такое поле в тело не входит вообще.
    final titleValue = _title;
    final Map<String, dynamic>? title =
        titleValue is EncryptedValueChanged ? titleValue.value.toJson() : null;

    if (_start == null) {
      AppNotice.error('Оберіть час початку');
      return;
    }
    final end = _end;
    if (end != null && end.isBefore(_start!)) {
      AppNotice.error('Час завершення раніше за початок');
      return;
    }

    // Лише заповнені поля — порожні рядки у словник не додаємо.
    final extraData = <String, dynamic>{
      for (final entry in _extraFields)
        if (entry.field.isFilled)
          entry.field.name.trim(): entry.field.jsonValue,
    };

    final start = _iso(_start)!;
    final endIso = _iso(end);

    setState(() => _saving = true);

    final Event? saved;
    if (_isEdit) {
      // `PATCH` — це диф: отправляем лишь то, что реально изменили.
      saved = await _cubit.update(
        id: widget.eventId!,
        title: titleValue is EncryptedValueUnchanged ? null : title,
        clearTitle: titleValue is EncryptedValueCleared,
        start: start != _initialStart ? start : null,
        end: endIso != _initialEnd ? endIso : null,
        regularEvent:
            _regularEventId != _initialRegularEvent ? _regularEventId : null,
        extraData: extraData,
      );
    } else {
      saved = await _cubit.create(
        title: title,
        start: start,
        end: endIso,
        regularEvent: _regularEventId,
        extraData: extraData,
      );
    }

    if (!mounted) return;
    setState(() => _saving = false);
    if (saved != null) {
      AppNotice.success(_isEdit ? 'Событие обновлено' : 'Событие создано');
      Navigator.of(context).pop(saved);
    } else {
      AppNotice.error(_cubit.error ?? 'common.unknownError'.tr());
    }
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<EventFormCubit, EventFormState>(
        bloc: _cubit,
        builder: (context, state) {
          if (state is EventFormReady) _fillFrom(state.event);

          return AppPage(
            title: _isEdit ? 'Редагувати событие' : 'Створити событие',
            child: switch (state) {
              EventFormLoading() => const Center(child: CircularProgressIndicator()),
              EventFormFailed(:final message) => AppMessage(
                  icon: Icons.error_outline,
                  title: 'common.unknownError'.tr(),
                  subtitle: message,
                  actionLabel: 'common.retry'.tr(),
                  onAction: () => _cubit.load(widget.eventId!),
                ),
              _ => _form(),
            },
          );
        },
      );

  Widget _form() => Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Шифроване поле — вся логика в `EncryptedTextField`
                  // (disabled без пароля, заглушка не пишется, диф).
                  EncryptedTextField(
                    label: 'Назва',
                    initialValue: _initialTitle,
                    autofocus: !_isEdit,
                    enabled: !_saving,
                    onChanged: (v) => setState(() => _title = v),
                  ),
                  const SizedBox(height: 16),
                  DateTimeField(
                    label: 'Початок',
                    value: _start?.toIso8601String() ?? '',
                    onChanged: (v) => setState(() => _start = _parse(v)),
                  ),
                  const SizedBox(height: 16),
                  DateTimeField(
                    label: 'Завершення',
                    value: _end?.toIso8601String() ?? '',
                    onChanged: (v) => setState(() => _end = _parse(v)),
                  ),
                  const SizedBox(height: 16),
                  _RegularEventPicker(
                    events: _regularEventOptions,
                    selectedId: _regularEventId,
                    passwordFor: _keyVault.passwordFor,
                    onSelected: (id) =>
                        setState(() => _regularEventId = id),
                  ),
                  const SizedBox(height: 16),
                  _ExtraFieldsEditor(
                    entries: _extraFields,
                    onChanged: (index, field) => setState(
                      () => _extraFields[index] =
                          _extraFields[index].copyWith(field: field),
                    ),
                    onAdd: () => setState(
                      () => _extraFields.add(
                        _ExtraEntry(_nextExtraId++, const ExtraField()),
                      ),
                    ),
                    onRemove: (index) =>
                        setState(() => _extraFields.removeAt(index)),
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
      );
}

/// Поле вибору регулярної події (`regular_event`).
///
/// Показує розшифровані назви; «— не привʼязане —» очищає поле.
class _RegularEventPicker extends StatelessWidget {
  const _RegularEventPicker({
    required this.events,
    required this.selectedId,
    required this.onSelected,
    required this.passwordFor,
  });

  final List<RegularEvent> events;

  /// Вибраний id; `null` — не привʼязане ні до чого.
  final int? selectedId;
  final ValueChanged<int?> onSelected;
  final String? Function(String name) passwordFor;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<int?>(
        initialValue: selectedId,
        isExpanded: true,
        decoration: const InputDecoration(
          labelText: 'Регулярна подія',
          isDense: true,
        ),
        items: [
          const DropdownMenuItem<int?>(
            value: null,
            child: Text('— не привʼязане —'),
          ),
          for (final event in events)
            DropdownMenuItem<int?>(
              value: event.id,
              child: Text(
                _label(event),
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
        onChanged: onSelected,
      );

  String _label(RegularEvent event) {
    final name = event.name.deciphered(passwordFor);
    return name.isEmpty ? 'common.noName'.tr() : name;
  }
}

/// Рядок `extra_data` з унікальним id для стабільного ключа у списку.
class _ExtraEntry {
  const _ExtraEntry(this.uid, this.field);

  final int uid;
  final ExtraField field;

  _ExtraEntry copyWith({ExtraField? field}) =>
      _ExtraEntry(uid, field ?? this.field);
}

/// Редактор довільних даних `extra_data`.
class _ExtraFieldsEditor extends StatelessWidget {
  const _ExtraFieldsEditor({
    required this.entries,
    required this.onChanged,
    required this.onAdd,
    required this.onRemove,
  });

  final List<_ExtraEntry> entries;
  final void Function(int index, ExtraField field) onChanged;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Додаткові дані (extra_data)',
              style: Theme.of(context).textTheme.labelSmall,
            ),
            IconButton(
              icon: const Icon(Icons.add_circle_outline),
              tooltip: 'common.add'.tr(),
              onPressed: onAdd,
            ),
          ],
        ),
        for (var i = 0; i < entries.length; i++)
          ExtraFieldRow(
            key: ValueKey(entries[i].uid),
            field: entries[i].field,
            onChanged: (field) => onChanged(i, field),
            onRemove: () => onRemove(i),
          ),
      ],
    );
  }
}
