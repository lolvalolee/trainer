import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../data/repositories/key_vault_repository.dart';
import '../../../../domain/models/encryption_key.dart';
import '../../../../domain/models/user_exercise.dart';
import '../../../../utils/cryptojs_aes.dart';
import '../../../../utils/timezone_iso.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../../widgets/app_core/datetime_field.dart';
import '../../../../widgets/app_core/decrypt_key_dialog.dart';
import '../../../../widgets/app_core/keys_multi_select.dart';
import '../../../core/auth_cubit.dart';
import '../../../encryption_keys_module/cubits/encryption_keys_cubit.dart';
import '../../../exercises_module/cubits/exercises/exercises_cubit.dart';
import '../../cubits/training/training_cubit.dart';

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
  final KeyVaultRepository _keyVault = Modular.get<KeyVaultRepository>();

  final TextEditingController _title = TextEditingController();

  /// Вибрані ключі шифрування заголовка — списком, бо важливий порядок.
  final List<int> _selectedKeys = [];

  /// Обраний час початку й завершення події — локальні дати без зони.
  DateTime? _start;
  DateTime? _end;

  /// Вправи тренування з унікальним id для стабільних ключів у списку.
  final List<_TrainEntry> _entries = [];
  int _nextEntryId = 0;

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // Вправи й ключі могли ще не завантажитись — підстрахуємось.
    _exercises.load();
    _keysCubit.load();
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

  /// ISO-рядок з офсетом зони профілю; якщо час не обрано — `null`.
  String? _iso(DateTime? value, String? timezone) =>
      value == null ? null : toIsoWithTimezone(value, timezone);

  /// Збирає обʼєкт події або `null`, якщо жодного поля не заповнено.
  Map<String, dynamic>? _buildEvent(String? timezone) {
    final title = _title.text.trim();
    final keys = _selectedKeyNames();
    final start = _iso(_start, timezone);
    final end = _iso(_end, timezone);

    if (title.isEmpty && start == null && end == null) return null;

    return {
      'title': {'value': _encrypt(title, keys), 'keys': keys},
      'start': start,
      'end': end,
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
    );
    if (!mounted) return;

    setState(() => _saving = false);
    if (ok) {
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('common.unknownError'.tr())),
      );
    }
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 2,
        child: AppPage(
          title: 'training.createTitle'.tr(),
          bottom: TabBar(
            tabs: [
              Tab(text: 'training.tabExercises'.tr()),
              Tab(text: 'training.tabEvent'.tr()),
            ],
          ),
          child: Column(
            children: [
              Expanded(
                child: TabBarView(
                  children: [
                    _exercisesTab(),
                    _eventTab(),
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

  /// Таб «Подія» — зашифрований заголовок і час початку/кінця.
  Widget _eventTab() => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
