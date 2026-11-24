import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../domain/models/training.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../cubits/training/training_detail_cubit.dart';

/// The duration of one set in seconds.
/// Temporarily 10 — so nobody waits a whole minute while testing.
const _exerciseDuration = 10;

/// The training screen: shows the current exercise in a circle and runs a
/// timer.
///
/// The data (which exercise to show) comes from [TrainingDetailCubit] — a
/// request of its own for this training. The timer itself is screen-local state,
/// so it lives here rather than in the cubit: it is useless once the screen is
/// gone.
class TrainingDetailScreen extends StatefulWidget {
  const TrainingDetailScreen({super.key, required this.trainingId});

  final int trainingId;

  @override
  State<TrainingDetailScreen> createState() => _TrainingDetailScreenState();
}

class _TrainingDetailScreenState extends State<TrainingDetailScreen> {
  final TrainingDetailCubit _cubit = Modular.get<TrainingDetailCubit>();

  @override
  void initState() {
    super.initState();
    _cubit.load(widget.trainingId);
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'training.title'.tr(),
        child: BlocBuilder<TrainingDetailCubit, TrainingDetailState>(
          bloc: _cubit,
          builder: (context, state) => switch (state) {
            TrainingDetailLoading() => const Center(
                child: CircularProgressIndicator(),
              ),
            TrainingDetailFailed(:final message) =>
              Center(child: Text(message)),
            TrainingDetailReady(:final training) => _TrainingBody(
              training: training,
              trainingId: widget.trainingId,
              cubit: _cubit,
            ),
          },
        ),
      );
}

/// What the user chose in the dialog after the countdown.
enum _FinishAction { done, skip, cancel }

/// The body of the screen for a loaded training: picks the exercise and draws
/// the circle.
class _TrainingBody extends StatefulWidget {
  const _TrainingBody({
    required this.training,
    required this.trainingId,
    required this.cubit,
  });

  final Training training;
  final int trainingId;
  final TrainingDetailCubit cubit;

  @override
  State<_TrainingBody> createState() => _TrainingBodyState();
}

class _TrainingBodyState extends State<_TrainingBody> {
  Timer? _timer;
  int _secondsLeft = _exerciseDuration;

  /// The active exercise: among the not done and not skipped ones the smallest
  /// `position` wins. `null` when there is none (all done or skipped): showing
  /// the first skipped one would be wrong.
  TrainingExercise? get _currentExercise {
    final pending = widget.training.exercises
        .where((e) => !e.done && !e.isSkipped)
        .toList()
      ..sort((a, b) => a.position.compareTo(b.position));

    return pending.isEmpty ? null : pending.first;
  }

  bool get _running => _timer != null;

  @override
  void didUpdateWidget(covariant _TrainingBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    // After "Done" an updated training arrives (the exercise is done now). The
    // timer is reset so the next exercise starts with a full countdown.
    if (!identical(oldWidget.training, widget.training)) {
      _resetTimer();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _resetTimer() {
    _timer?.cancel();
    _timer = null;
    if (mounted) setState(() => _secondsLeft = _exerciseDuration);
  }

  /// Starts the countdown for [_exerciseDuration] seconds.
  ///
  /// While the timer runs, repeated taps are ignored. When the time is up the
  /// dialog is shown and the countdown is reset, so the exercise can be
  /// repeated.
  void _startTimer() {
    if (_running) return;
    setState(() => _secondsLeft = _exerciseDuration);

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) {
        timer.cancel();
        _timer = null;
        _finishExercise();
      }
    });
  }

  Future<void> _finishExercise() async {
    if (!mounted) return;
    final exercise = _currentExercise;
    if (exercise == null) return;

    final action = await showDialog<_FinishAction>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('training.timeUpTitle'.tr()),
        content: Text('training.timeUpQuestion'.tr()),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.of(context).pop(_FinishAction.cancel),
            child: Text('common.cancel'.tr()),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(_FinishAction.skip),
            child: Text('common.skip'.tr()),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(_FinishAction.done),
            child: Text('common.done'.tr()),
          ),
        ],
      ),
    );

    if (!mounted) return;

    // "Cancel" or closing the dialog (`null`) changes nothing — the same
    // exercise stays, with a fresh countdown.
    if (action == null || action == _FinishAction.cancel) {
      _resetTimer();
      return;
    }

    final ok = action == _FinishAction.done
        ? await widget.cubit.markDone(widget.trainingId, exercise)
        : await widget.cubit.markSkipped(widget.trainingId, exercise);

    // On success the cubit brings an updated training and `didUpdateWidget`
    // resets the countdown. On failure a notice is shown.
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('common.unknownError'.tr())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final exercise = _currentExercise;
    if (exercise == null) {
      // No exercises at all, or all done/skipped — two different hints.
      final text = widget.training.exercises.isEmpty
          ? 'training.empty'
          : 'training.allDone';
      return Center(child: Text(text.tr()));
    }

    final title = exercise.exercise.name.text.isEmpty
        ? 'common.noName'.tr()
        : exercise.exercise.name.text;

    return Center(
      child: _ExerciseCircle(
        title: title,
        secondsLeft: _secondsLeft,
        progress: _secondsLeft / _exerciseDuration,
        running: _running,
        onTap: _startTimer,
      ),
    );
  }
}

/// A circle with a progress ring around it, the exercise name and the timer
/// inside.
class _ExerciseCircle extends StatelessWidget {
  const _ExerciseCircle({
    required this.title,
    required this.secondsLeft,
    required this.progress,
    required this.running,
    required this.onTap,
  });

  final String title;
  final int secondsLeft;
  final double progress;
  final bool running;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const size = 240.0;

    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // The ring's background.
            SizedBox(
              width: size,
              height: size,
              child: CircularProgressIndicator(
                value: 1,
                strokeWidth: 8,
                valueColor: AlwaysStoppedAnimation(
                  theme.colorScheme.surface,
                ),
              ),
            ),
            // The progress.
            SizedBox(
              width: size,
              height: size,
              child: CircularProgressIndicator(
                value: running ? progress : 1,
                strokeWidth: 8,
                valueColor: AlwaysStoppedAnimation(
                  theme.colorScheme.primary,
                ),
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  '$secondsLeft',
                  style: theme.textTheme.headlineLarge,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
