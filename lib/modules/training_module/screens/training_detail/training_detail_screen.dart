import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../domain/models/training.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../cubits/training/training_detail_cubit.dart';

/// Тривалість одного підходу в секундах.
/// Тимчасово 10 — щоб не чекати цілу хвилину під час тестів.
const _exerciseDuration = 10;

/// Екран тренировки: показує поточну вправу кругом і веде таймер.
///
/// Дані (яку вправу показувати) бере з [TrainingDetailCubit] — окремий запит
/// за цією тренировкою. Сам таймер — це тимчасовий стан віджета, тому живе
/// тут, а не в кубіті: після виходу з екрана він не потрібен.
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

/// Що вибрав користувач у діалозі після відліку.
enum _FinishAction { done, skip, cancel }

/// Тіло екрана для завантаженої тренировки: вибирає вправу й малює круг.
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

  /// Активна вправа: серед невиконаних і непропущених беремо ту, у якої
  /// найменший `position`. Якщо таких немає — `null` (усі виконано чи
  /// пропущено): показувати першу пропущену було б неправильно.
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
    // Після «Зроблено» приходить оновлене тренування (вправа стала done).
    // Скидаємо таймер, щоб нову вправу показувати з повним відліком.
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

  /// Запускає відлік на [_exerciseDuration] секунд.
  ///
  /// Поки таймер іде, повторні натискання ігноруються. Коли час вийшов —
  /// показуємо діалог і скидаємо відлік, щоб вправу можна було повторити.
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

    // «Скасувати» або закриття діалогу (null) нічого не змінюють — лишаємо ту
    // саму вправу зі свіжим відліком.
    if (action == null || action == _FinishAction.cancel) {
      _resetTimer();
      return;
    }

    final ok = action == _FinishAction.done
        ? await widget.cubit.markDone(widget.trainingId, exercise)
        : await widget.cubit.markSkipped(widget.trainingId, exercise);

    // Кубит при успіху сам принесе оновлене тренування, відлік скине
    // didUpdateWidget. При невдачі просто показуємо підказку.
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
      // Немає вправ узагалі або всі виконані/пропущені — це різні підказки.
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

/// Круг із прогрес-кільцем навколо, назвою вправи та таймером усередині.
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
            // Фон кільця.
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
            // Прогрес.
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
