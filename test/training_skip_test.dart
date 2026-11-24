// The JSON literals in the test are deliberately not const: they imitate the
// objects `json.decode` returns, and it cannot produce const ones.
// ignore_for_file: prefer_const_literals_to_create_immutables
import 'package:flutter_starter/domain/models/training.dart';
import 'package:flutter_starter/utils/json.dart';
import 'package:flutter_test/flutter_test.dart';

/// Checks that `extra_data.skipped` reaches the model.
///
/// It is the web build where this used to break: `is Map<String, dynamic>`
/// wrongly returned `false` and skipped exercises stayed in the list.
void main() {
  test('isSkipped == true when extra_data.skipped = "on"', () {
    final exercise = TrainingExercise.fromJson({
      'id': 45,
      'count': 8,
      'position': 1,
      'count_done': 0,
      'done': false,
      'extra_data': asMap(const {'skipped': 'on'}),
      'user_exercise': {
        'id': 1,
        'name': {'value': 'squats'}
      },
    });

    expect(exercise.isSkipped, isTrue);
  });

  test('isSkipped == false without extra_data', () {
    final exercise = TrainingExercise.fromJson({
      'id': 46,
      'count': 4,
      'position': 2,
      'count_done': 0,
      'done': false,
      'extra_data': null,
      'user_exercise': {
        'id': 7,
        'name': {'value': 'test1'}
      },
    });

    expect(exercise.isSkipped, isFalse);
  });

  test('extraDataWithSkipped does not wipe the existing keys', () {
    final exercise = TrainingExercise.fromJson(<String, dynamic>{
      'id': 47,
      'user_exercise': <String, dynamic>{
        'id': 1,
        'name': const {'value': 'x'},
      },
      'extra_data': asMap(<String, dynamic>{'turns': '8'}),
    });

    expect(exercise.extraDataWithSkipped['turns'], '8');
    expect(exercise.extraDataWithSkipped['skipped'], 'on');
  });
}
