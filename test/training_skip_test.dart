// Літерали JSON у тесті навмисно не робимо const: вони імітують обʼєкти,
// які приходить з `json.decode`, а той const не дає.
// ignore_for_file: prefer_const_literals_to_create_immutables
import 'package:flutter_starter/domain/models/training.dart';
import 'package:flutter_starter/utils/json.dart';
import 'package:flutter_test/flutter_test.dart';

/// Перевіряє, що `extra_data.skipped` доходить до моделі.
///
/// Саме на web-збірці ця перевірка раніше ламалась: `is Map<String, dynamic>`
/// хибно давав `false`, і пропущені вправи лишались у списку.
void main() {
  test('isSkipped == true, коли extra_data.skipped = "on"', () {
    final exercise = TrainingExercise.fromJson({
      'id': 45,
      'count': 8,
      'position': 1,
      'count_done': 0,
      'done': false,
      'extra_data': asMap(const {'skipped': 'on'}),
      'user_exercise': {'id': 1, 'name': {'value': 'приседания'}},
    });

    expect(exercise.isSkipped, isTrue);
  });

  test('isSkipped == false без extra_data', () {
    final exercise = TrainingExercise.fromJson({
      'id': 46,
      'count': 4,
      'position': 2,
      'count_done': 0,
      'done': false,
      'extra_data': null,
      'user_exercise': {'id': 7, 'name': {'value': 'test1'}},
    });

    expect(exercise.isSkipped, isFalse);
  });

  test('extraDataWithSkipped не стирає наявні ключі', () {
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
