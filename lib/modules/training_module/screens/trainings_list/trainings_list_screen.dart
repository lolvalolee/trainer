import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../domain/models/related_object.dart';
import '../../../../domain/models/training.dart';
import '../../../../resources/constants.dart';
import '../../../../widgets/app_core/app_button.dart';
import '../../../../widgets/app_core/actions_dialog.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../notes_module/notes_routes_config.dart';
import '../../cubits/training/training_cubit.dart';
import '../../training_routes_config.dart';

/// The training list screen.
///
/// The list used to live on the dashboard; now it is a screen of its own, opened
/// from the side menu. It takes the state from [TrainingCubit] and draws the
/// cards.
class TrainingsListScreen extends StatefulWidget {
  const TrainingsListScreen({super.key});

  @override
  State<TrainingsListScreen> createState() => _TrainingsListScreenState();
}

class _TrainingsListScreenState extends State<TrainingsListScreen> {
  final TrainingCubit _trainings = Modular.get<TrainingCubit>();

  @override
  void initState() {
    super.initState();
    // Load only when there is no data yet. After a training is created
    // `TrainingCubit.add` has already reloaded the list (the `Ready` state) — a
    // second request would be redundant and used to produce a duplicate when
    // navigating here.
    if (_trainings.state is! TrainingReady) _trainings.load();
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'training.listTitle'.tr(),
        child: Column(
          children: [
            const SizedBox(height: 16),
            AppButton(
              label: 'dashboard.addTraining'.tr(),
              onPressed: () =>
                  Modular.to.pushNamed(TrainingCreateRoute().path()),
            ),
            const SizedBox(height: 16),
            const Expanded(child: _TrainingsList()),
          ],
        ),
      );
}

/// The training list: takes the state from [TrainingCubit] and draws the
/// cards.
class _TrainingsList extends StatelessWidget {
  const _TrainingsList();

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<TrainingCubit, TrainingState>(
        bloc: Modular.get<TrainingCubit>(),
        builder: (context, state) => switch (state) {
          TrainingLoading() => const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator()),
            ),
          TrainingFailed(:final message) => Text(message),
          TrainingReady(:final trainings) => trainings.isEmpty
              ? Text('dashboard.noTrainings'.tr())
              : ListView(
                  children: [
                    for (final training in trainings)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _TrainingCard(training),
                      ),
                  ],
                ),
        },
      );
}

/// A single training card. A tap opens the details screen; the action icon
/// opens the note form linked to this training.
class _TrainingCard extends StatelessWidget {
  const _TrainingCard(this.training);

  final Training training;

  /// The title text. Localisation lives here rather than in the model: the model
  /// has no `context`, so it returns raw data and the UI translates it.
  String get _title {
    if (training.hasEventTitle) return training.event!.title.text;
    return 'dashboard.todoTrainingName'.tr();
  }

  /// Opens the note form linked to this training.
  void _comment(BuildContext context) {
    Modular.to.pushNamed(
      NoteCreateRoute().path(),
      arguments: RelatedObject(
        title: _title,
        objectId: training.id,
        contentTypeName: Training.verboseName,
      ),
    );
  }

  /// The action dialog for a training. For now it holds the note item only.
  Future<void> _openActions(BuildContext context) async {
    final action = await showActionsDialog<_TrainingAction>(
      context,
      actions: [
        DialogAction(
          label: 'notes.comment'.tr(),
          icon: Icons.comment_outlined,
          value: _TrainingAction.comment,
        ),
      ],
    );
    if (action == null || !context.mounted) return;

    switch (action) {
      case _TrainingAction.comment:
        _comment(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(cardRadius),
      child: InkWell(
        borderRadius: BorderRadius.circular(cardRadius),
        onTap: () =>
            Modular.to.pushNamed(TrainingDetailRoute(training.id).path()),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(_title, style: theme.textTheme.bodyMedium),
              ),
              IconButton(
                icon: const Icon(Icons.settings_outlined),
                tooltip: 'common.settings'.tr(),
                onPressed: () => _openActions(context),
              ),
              Icon(Icons.chevron_right, color: theme.colorScheme.outline),
            ],
          ),
        ),
      ),
    );
  }
}

/// The actions available for a training from the action dialog.
enum _TrainingAction { comment }
