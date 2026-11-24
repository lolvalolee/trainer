import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../data/repositories/key_vault_repository.dart';
import '../../../../domain/models/regular_event.dart';
import '../../../../domain/models/user_exercise.dart';
import '../../../../utils/timezone_iso.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/assign_to_main_page_tab.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../../widgets/app_core/datetime_field.dart';
import '../../../../widgets/app_core/deciphered_text.dart';
import '../../../../widgets/app_core/encrypted_text_field.dart';
import '../../../core/auth_cubit.dart';
import '../../../exercises_module/cubits/exercises/exercises_cubit.dart';
import '../../cubits/regular_events/regular_events_cubit.dart';
import '../../cubits/training/training_cubit.dart';
import '../../training_routes_config.dart';
import '../../../../widgets/app_core/submit_button.dart';

/// The training creation screen.
///
/// Three tabs: exercises (the list of exercises), event (an encrypted title
/// and the start/end time) and the home-page display range. Saving goes to
/// `POST /api/user-training/`.
class TrainingCreateScreen extends StatefulWidget {
  const TrainingCreateScreen({super.key});

  @override
  State<TrainingCreateScreen> createState() => _TrainingCreateScreenState();
}

class _TrainingCreateScreenState extends State<TrainingCreateScreen> {
  final ExercisesCubit _exercises = Modular.get<ExercisesCubit>();
  final TrainingCubit _cubit = Modular.get<TrainingCubit>();
  final AuthCubit _auth = Modular.get<AuthCubit>();
  final RegularEventsCubit _regularEvents = Modular.get<RegularEventsCubit>();
  final KeyVaultRepository _keyVault = Modular.get<KeyVaultRepository>();

  /// What the field will send in `title`: not touched / cleared / changed.
  EncryptedFieldValue _title = const EncryptedValueUnchanged();

  /// What to inject into the title field programmatically (a regular event
  /// pick).
  EncryptedFieldPrefill? _titlePrefill;

  /// The picked event start and end — local dates without a zone.
  DateTime? _start;
  DateTime? _end;

  /// Id of the chosen regular event, when the user picked one.
  int? _regularEventId;

  /// The home-page display range (ISO with an offset) — from the
  /// "assign to main page" tab.
  String? _displayFrom;
  String? _displayTo;

  /// The training exercises with a unique id for stable list keys.
  final List<_TrainEntry> _entries = [];
  int _nextEntryId = 0;

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // Exercises and regular events may not be loaded yet — make sure they
    // are. The cubits are singletons, so if data is already there it is shown
    // and silently refreshed (no spinner); a full load happens only once.
    _ensureLoaded(
      ready: _exercises.state is ExercisesReady,
      load: _exercises.load,
      refresh: _exercises.refresh,
    );
    _ensureLoaded(
      ready: _regularEvents.state is RegularEventsReady,
      load: _regularEvents.load,
      refresh: _regularEvents.refresh,
    );
  }

  /// The first visit does a full load with a spinner; later ones refresh
  /// silently.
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

  /// Applies the chosen regular event: copies its title into the title field
  /// and selects its encryption keys.
  ///
  /// The title is copied only when it is **decrypted** — otherwise the
  /// "not decrypted" placeholder would be pointless in the field. The keys are
  /// always passed, so the title is encrypted exactly as its source was.
  void _applyRegularEvent(RegularEvent event) {
    // The text itself is needed here, not a widget: it goes into an input.
    final deciphered = event.name.deciphered(_keyVault.passwordFor);
    final usable = deciphered.isNotEmpty && deciphered != 'not decrypted';

    setState(() {
      _regularEventId = event.id;
      _titlePrefill = EncryptedFieldPrefill(
        text: usable ? deciphered : '',
        keys: event.name.keys ?? const <String>[],
      );
    });
  }

  /// An ISO string with the profile timezone offset; `null` when no time is
  /// picked.
  String? _iso(DateTime? value, String? timezone) =>
      value == null ? null : toIsoWithTimezone(value, timezone);

  /// Builds the event object, or `null` when no field is filled in.
  Map<String, dynamic>? _buildEvent(String? timezone) {
    final title = _title;
    final start = _iso(_start, timezone);
    final end = _iso(_end, timezone);

    // An empty (after trim) name is `null`: the server decides whether to
    // accept it.
    final titleJson = title is EncryptedValueChanged ? title.value.toJson() : null;
    final cleared = title is EncryptedValueCleared;

    if (!cleared &&
        titleJson == null &&
        start == null &&
        end == null &&
        _regularEventId == null) {
      return null;
    }

    return {
      'title': titleJson,
      'start': start,
      'end': end,
      'regular_event': _regularEventId,
    };
  }

  /// Builds the payload and submits the form. Empty exercise rows are
  /// ignored.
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
      // Success — a short notice and a jump to the training list.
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
            // The number of tabs may grow — allow horizontal scrolling.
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
              // The save button is shared, at the bottom, outside the tabs.
              SubmitButton(
                label: 'common.save'.tr(),
                saving: _saving,
                onPressed: _saving ? null : _save,
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      );

  /// The home-page display object, or `null` when neither bound is set.
  Map<String, dynamic>? _buildMainPageDisplay() {
    if (_displayFrom == null && _displayTo == null) return null;
    return {
      'display_from': _displayFrom,
      'display_to': _displayTo,
    };
  }

  /// The "assign to main page" tab — a shared widget with the display range.
  ///
  /// Its result (ISO with an offset) is stored in local fields — it goes into
  /// the payload.
  Widget _assignTab() => AssignToMainPageTab(
        initialFrom: _displayFrom,
        initialTo: _displayTo,
        onChanged: (from, to) => setState(() {
          _displayFrom = from;
          _displayTo = to;
        }),
      );

  /// The exercises tab — the list of training exercises.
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
                    onChanged: (entry) =>
                        setState(() => _entries[i] = entry),
                    onRemove: () => setState(() => _entries.removeAt(i)),
                  ),
              ],
            ),
          );
        },
      );

  /// The event tab — a regular event, the encrypted title and the time.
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
                  onSelected: _applyRegularEvent,
                );
              },
            ),
            const SizedBox(height: 16),
            // The encrypted field + key selection — together, as one block.
            EncryptedTextField(
              label: 'training.title'.tr(),
              enabled: !_saving,
              prefill: _titlePrefill,
              onChanged: (v) => setState(() => _title = v),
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

/// One training exercise: the exercise pick and the count.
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

/// A row: the exercise dropdown and the count field.
class _ExerciseRow extends StatelessWidget {
  const _ExerciseRow({
    super.key,
    required this.entry,
    required this.exercises,
    required this.onChanged,
    required this.onRemove,
  });

  final _TrainEntry entry;
  final List<UserExercise> exercises;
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
                    child: DecipheredText(
                      value: exercise.name,
                      emptyText: 'common.noName'.tr(),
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

/// The regular event dropdown — the first field of the event tab.
///
/// Shows decrypted titles; the choice is reported to the parent
/// ([onSelected]). Always shown, even while the list is empty.
class _RegularEventPicker extends StatelessWidget {
  const _RegularEventPicker({
    required this.events,
    required this.selectedId,
    required this.onSelected,
  });

  final List<RegularEvent> events;
  final int? selectedId;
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
            child: DecipheredText(
              value: event.name,
              emptyText: 'common.noName'.tr(),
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
