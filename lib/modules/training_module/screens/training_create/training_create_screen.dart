import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../data/repositories/key_vault_repository.dart';
import '../../../../domain/models/encryption_key.dart';
import '../../../../domain/models/regular_event.dart';
import '../../../../domain/models/user_exercise.dart';
import '../../../../utils/cryptojs_aes.dart';
import '../../../../utils/timezone_iso.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/assign_to_main_page_tab.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../../widgets/app_core/datetime_field.dart';
import '../../../../widgets/app_core/decrypt_key_dialog.dart';
import '../../../../widgets/app_core/keys_multi_select.dart';
import '../../../core/auth_cubit.dart';
import '../../../encryption_keys_module/cubits/encryption_keys_cubit.dart';
import '../../../exercises_module/cubits/exercises/exercises_cubit.dart';
import '../../cubits/regular_events/regular_events_cubit.dart';
import '../../cubits/training/training_cubit.dart';
import '../../training_routes_config.dart';

/// Екран створення тренування.
///
/// Два таби: «Вправи» (список вправ) і «Подія» (зашифрований заголовок і
/// час початку/кінця). Збереження — на `POST /api/user-training/`.
class TrainingCreateScreen extends StatefulWidget {
  const TrainingCreateScreen({super.key});

  @override
  State<TrainingCreateScreen> createState() => _TrainingCreateScreenState();
}

class _TrainingCreateScreenState extends State<TrainingCreateScreen> {
  final ExercisesCubit _exercises = Modular.get<ExercisesCubit>();
  final TrainingCubit _cubit = Modular.get<TrainingCubit>();
  final AuthCubit _auth = Modular.get<AuthCubit>();
  final EncryptionKeysCubit _keysCubit = Modular.get<EncryptionKeysCubit>();
  final RegularEventsCubit _regularEvents = Modular.get<RegularEventsCubit>();
  final KeyVaultRepository _keyVault = Modular.get<KeyVaultRepository>();

  final TextEditingController _title = TextEditingController();

  /// Вибрані ключі шифрування заголовка — списком, бо важливий порядок.
  final List<int> _selectedKeys = [];

  /// Обраний час початку й завершення події — локальні дати без зони.
  DateTime? _start;
  DateTime? _end;

  /// id обраної регулярної події, якщо користувач її вибрав.
  int? _regularEventId;

  /// Межі показу на головній (ISO з офсетом) — з таба «assign to main page».
  String? _displayFrom;
  String? _displayTo;

  /// Вправи тренування з унікальним id для стабільних ключів у списку.
  final List<_TrainEntry> _entries = [];
  int _nextEntryId = 0;

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // Вправи, ключі й регулярні події могли ще не завантажитись — підстрахуємось.
    // Кубіти — singleton, тож якщо дані вже є, показуємо їх і тихо перечитуємо
    // (без спінера), а повну загрузку робимо лише на перший раз.
    _ensureLoaded(
      ready: _exercises.state is ExercisesReady,
      load: _exercises.load,
      refresh: _exercises.refresh,
    );
    _ensureLoaded(
      ready: _keysCubit.state is EncryptionKeysReady,
      load: _keysCubit.load,
      refresh: _keysCubit.refresh,
    );
    _ensureLoaded(
      ready: _regularEvents.state is RegularEventsReady,
      load: _regularEvents.load,
      refresh: _regularEvents.refresh,
    );
  }

  /// Перший захід — повна загрузка зі спінером; повторний — тихе оновлення.
  void _ensureLoaded({
    required bool ready,
    required Future<void> Function() load,
    required Future<void> Function() refresh,
  }) {
    if (ready) {
      refresh();
    } else {
      load();
    }
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  /// Обробляє вибір ключа: нерасшифрований спершу проводить через вікно.
  Future<void> _toggleKey(EncryptionKey key) async {
    if (_selectedKeys.contains(key.id)) {
      setState(() => _selectedKeys.remove(key.id));
      return;
    }
    if (_keyVault.passwordFor(key.name) == null) {
      final ok = await _decrypt(key);
      if (!ok || !mounted) return;
    }
    setState(() => _selectedKeys.add(key.id));
  }

  Future<bool> _decrypt(EncryptionKey key) async {
    final password = await showDialog<String>(
      context: context,
      builder: (context) => DecryptKeyDialog(
        cipherText: key.checkPhrase ?? '',
        initialKey: _keyVault.passwordFor(key.name),
      ),
    );
    if (password == null) return false;
    await _keyVault.save(key.name, password);
    return true;
  }

  /// Шифрує значення паролями вибраних ключів — по черзі, у порядку вибору.
  String _encrypt(String value, List<String> keys) {
    var result = value;
    for (final name in keys) {
      final password = _keyVault.passwordFor(name);
      if (password == null || password.isEmpty) continue;
      result = CryptoJsAes.encrypt(result, password);
    }
    return result;
  }

  /// Назви вибраних ключів у порядку вибору — саме їх чекає сервер.
  List<String> _selectedKeyNames() {
    final state = _keysCubit.state;
    final byId = state is EncryptionKeysReady
        ? {for (final key in state.keys) key.id: key.name}
        : const <int, String>{};
    return [
      for (final id in _selectedKeys)
        if (byId[id] case final name?) name,
    ];
  }

  /// Застосовує обране регулярне событие: копіює його назву в поле заголовка
  /// й обирає його ключі шифрування (з вимогою пароля).
  ///
  /// Назву копіюємо лише якщо вона **розшифрована** — інакше показувати
  /// заглушку «not decrypted» у полі безглуздо. Ключі обираємо завжди, щоб
  /// заголовок шифрувався так само, як було зашифровано джерело.
  Future<void> _applyRegularEvent(RegularEvent event) async {
    setState(() => _regularEventId = event.id);

    // 1) Ключі события — за назвами знаходимо id й обираємо через _toggleKey
    //    (він сам спитає пароль, якщо ключ ще не розшифровано).
    final nameKeys = event.name.keys ?? const <String>[];
    if (nameKeys.isNotEmpty) {
      final state = _keysCubit.state;
      final byName = state is EncryptionKeysReady
          ? {for (final key in state.keys) key.name: key}
          : const <String, EncryptionKey>{};
      for (final keyName in nameKeys) {
        final key = byName[keyName];
        if (key == null || !mounted) continue;
        if (!_selectedKeys.contains(key.id)) {
          await _toggleKey(key);
        }
      }
    }

    // 2) Назва — лише розшифрована.
    final deciphered = event.name.deciphered(_keyVault.passwordFor);
    if (deciphered.isNotEmpty && deciphered != 'not decrypted') {
      setState(() => _title.text = deciphered);
    }
  }

  /// ISO-рядок з офсетом зони профілю; якщо час не обрано — `null`.
  String? _iso(DateTime? value, String? timezone) =>
      value == null ? null : toIsoWithTimezone(value, timezone);

  /// Збирає обʼєкт події або `null`, якщо жодного поля не заповнено.
  Map<String, dynamic>? _buildEvent(String? timezone) {
    final title = _title.text.trim();
    final keys = _selectedKeyNames();
    final start = _iso(_start, timezone);
    final end = _iso(_end, timezone);

    if (title.isEmpty &&
        start == null &&
        end == null &&
        _regularEventId == null) {
      return null;
    }

    return {
      'title': {'value': _encrypt(title, keys), 'keys': keys},
      'start': start,
      'end': end,
      'regular_event': _regularEventId,
    };
  }

  /// Збирає payload і відправляє форму. Порожні рядки вправ ігноруємо.
  Future<void> _save() async {
    if (_saving) return;

    final timezone = _auth.state.user?.timezone;

    final exercises = [
      for (var i = 0; i < _entries.length; i++)
        if (_entries[i].exerciseId case final id?)
          {
            'user_exercise': id,
            'count': int.tryParse(_entries[i].count.trim()) ?? 0,
            'position': i,
          },
    ];

    setState(() => _saving = true);
    final ok = await _cubit.add(
      exercises: exercises,
      event: _buildEvent(timezone),
      mainPageDisplay: _buildMainPageDisplay(),
    );
    if (!mounted) return;

    setState(() => _saving = false);
    if (ok) {
      // Успіх — коротке сповіщення й перехід на список тренувань.
      AppNotice.success('training.created'.tr());
      Modular.to.navigate(TrainingListRoute().path());
    } else {
      AppNotice.error('training.createError'.tr());
    }
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 3,
        child: AppPage(
          title: 'training.createTitle'.tr(),
          bottom: TabBar(
            // Табів може ставати більше — дозволяємо горизонтальний скрол.
            isScrollable: true,
            tabs: [
              Tab(text: 'training.tabExercises'.tr()),
              Tab(text: 'training.tabEvent'.tr()),
              Tab(text: 'training.tabAssignToMainPage'.tr()),
            ],
          ),
          child: Column(
            children: [
              Expanded(
                child: TabBarView(
                  children: [
                    _exercisesTab(),
                    _eventTab(),
                    _assignTab(),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // Кнопка збереження — спільна, внизу, поза табами.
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
        ),
      );

  /// Обʼєкт показу на головній або `null`, якщо обидві межі не задані.
  Map<String, dynamic>? _buildMainPageDisplay() {
    if (_displayFrom == null && _displayTo == null) return null;
    return {
      'display_from': _displayFrom,
      'display_to': _displayTo,
    };
  }

  /// Таб «assign to main page» — універсальний блок із межами показу.
  ///
  /// Результат (ISO з офсетом) складаємо у власні поля — вони підуть у payload.
  Widget _assignTab() => AssignToMainPageTab(
        initialFrom: _displayFrom,
        initialTo: _displayTo,
        onChanged: (from, to) => setState(() {
          _displayFrom = from;
          _displayTo = to;
        }),
      );

  /// Таб «Вправи» — список вправ тренування.
  Widget _exercisesTab() => BlocBuilder<ExercisesCubit, ExercisesState>(
        bloc: _exercises,
        builder: (context, state) {
          final exercises = state is ExercisesReady
              ? state.exercises
              : const <UserExercise>[];
          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'training.exercises'.tr(),
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline),
                      tooltip: 'common.add'.tr(),
                      onPressed: () => setState(
                        () => _entries.add(_TrainEntry(_nextEntryId++)),
                      ),
                    ),
                  ],
                ),
                for (var i = 0; i < _entries.length; i++)
                  _ExerciseRow(
                    key: ValueKey(_entries[i].uid),
                    entry: _entries[i],
                    exercises: exercises,
                    passwordFor: _keyVault.passwordFor,
                    onChanged: (entry) =>
                        setState(() => _entries[i] = entry),
                    onRemove: () => setState(() => _entries.removeAt(i)),
                  ),
              ],
            ),
          );
        },
      );

  /// Таб «Подія» — регулярна подія, зашифрований заголовок і час.
  Widget _eventTab() => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BlocBuilder<RegularEventsCubit, RegularEventsState>(
              bloc: _regularEvents,
              builder: (context, state) {
                final events = state is RegularEventsReady
                    ? state.events
                    : const <RegularEvent>[];
                return _RegularEventPicker(
                  events: events,
                  selectedId: _regularEventId,
                  passwordFor: _keyVault.passwordFor,
                  onSelected: _applyRegularEvent,
                );
              },
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _title,
              decoration: InputDecoration(labelText: 'training.title'.tr()),
            ),
            const SizedBox(height: 16),
            KeysMultiSelect(
              cubit: _keysCubit,
              selected: _selectedKeys,
              onToggle: _toggleKey,
            ),
            const SizedBox(height: 16),
            DateTimeField(
              label: 'training.start'.tr(),
              value: _start?.toIso8601String() ?? '',
              onChanged: (v) => setState(() => _start = DateTime.tryParse(v)),
            ),
            const SizedBox(height: 16),
            DateTimeField(
              label: 'training.end'.tr(),
              value: _end?.toIso8601String() ?? '',
              onChanged: (v) => setState(() => _end = DateTime.tryParse(v)),
            ),
          ],
        ),
      );
}

/// Одна вправа тренування: вибір вправи та кількість.
class _TrainEntry {
  _TrainEntry(this.uid, {this.exerciseId, this.count = ''});

  final int uid;
  final int? exerciseId;
  final String count;

  _TrainEntry copyWith({int? exerciseId, String? count}) => _TrainEntry(
        uid,
        exerciseId: exerciseId ?? this.exerciseId,
        count: count ?? this.count,
      );
}

/// Рядок: випадаючий список вправ і поле кількості.
class _ExerciseRow extends StatelessWidget {
  const _ExerciseRow({
    super.key,
    required this.entry,
    required this.exercises,
    required this.passwordFor,
    required this.onChanged,
    required this.onRemove,
  });

  final _TrainEntry entry;
  final List<UserExercise> exercises;
  final String? Function(String name) passwordFor;
  final ValueChanged<_TrainEntry> onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: DropdownButtonFormField<int>(
              initialValue: entry.exerciseId,
              isDense: true,
              decoration: InputDecoration(
                labelText: 'training.exercise'.tr(),
                isDense: true,
              ),
              items: [
                for (final exercise in exercises)
                  DropdownMenuItem(
                    value: exercise.id,
                    child: Text(
                      exercise.name.deciphered(passwordFor).isEmpty
                          ? 'common.noName'.tr()
                          : exercise.name.deciphered(passwordFor),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (id) => onChanged(entry.copyWith(exerciseId: id)),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: TextFormField(
              initialValue: entry.count,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'training.count'.tr(),
                isDense: true,
              ),
              onChanged: (v) => onChanged(entry.copyWith(count: v)),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.remove_circle_outline),
            color: Theme.of(context).colorScheme.error,
            onPressed: onRemove,
          ),
        ],
      ),
    );
  }
}

/// Випадаючий список регулярних подій — першим полем таба «Подія».
///
/// Показує розшифровані назви; вибір віддає батько ([onChanged]).
/// Показується завжди, навіть поки список порожній.
class _RegularEventPicker extends StatelessWidget {
  const _RegularEventPicker({
    required this.events,
    required this.selectedId,
    required this.passwordFor,
    required this.onSelected,
  });

  final List<RegularEvent> events;
  final int? selectedId;
  final String? Function(String name) passwordFor;
  final ValueChanged<RegularEvent> onSelected;

  @override
  Widget build(BuildContext context) {
    final hasEvents = events.isNotEmpty;

    return DropdownButtonFormField<int>(
      initialValue: hasEvents ? selectedId : null,
      isDense: true,
      decoration: InputDecoration(
        labelText: 'training.regularEvent'.tr(),
        isDense: true,
      ),
      hint: Text(
        hasEvents ? 'training.selectRegularEvent'.tr() : 'training.noEvents'.tr(),
      ),
      items: [
        for (final event in events)
          DropdownMenuItem(
            value: event.id,
            child: Text(
              event.name.deciphered(passwordFor).isEmpty
                  ? 'common.noName'.tr()
                  : event.name.deciphered(passwordFor),
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: hasEvents
          ? (id) {
              if (id == null) return;
              for (final event in events) {
                if (event.id == id) {
                  onSelected(event);
                  return;
                }
              }
            }
          : null,
    );
  }
}
