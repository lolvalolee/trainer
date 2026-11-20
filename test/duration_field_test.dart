import 'package:flutter/material.dart';
import 'package:flutter_starter/widgets/app_core/duration_field.dart';
import 'package:flutter_test/flutter_test.dart';

/// Перевіряє, що `DurationField` збирає дні, години й хвилини в один
/// `Duration`.
///
/// Чому це варто тримати в тесті: форми умов надсилають `Duration.inSeconds`
/// у `extra_data.duration`, і помилка «години як дні» тут не видна очима —
/// число все одно ціле, сервер його прийме.
void main() {
  testWidgets('дні, години й хвилини складаються в Duration', (tester) async {
    Duration? last;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => DurationField(
              label: 'Тривалість',
              onChanged: (value) => last = value,
            ),
          ),
        ),
      ),
    );

    await tester.enterText(find.byKey(const ValueKey('duration-days')), '2');
    await tester.enterText(find.byKey(const ValueKey('duration-hours')), '5');
    await tester.enterText(
      find.byKey(const ValueKey('duration-minutes')),
      '30',
    );
    await tester.pump();

    // 2 доби + 5 годин + 30 хвилин = 2 * 24 * 60 + 5 * 60 + 30 = 3210 хвилин.
    expect(last, const Duration(days: 2, hours: 5, minutes: 30));
    expect(last!.inMinutes, 2 * 24 * 60 + 5 * 60 + 30);
  });

  testWidgets('години обрізаються до 23, хвилини — до 59', (tester) async {
    Duration? last;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DurationField(
            label: 'Тривалість',
            onChanged: (value) => last = value,
          ),
        ),
      ),
    );

    // У полі годин не може опинитись «24»: інакше дві години можна записати
    // двома способами, і різниця мовчки поїде в сервер.
    await tester.enterText(find.byKey(const ValueKey('duration-hours')), '24');
    await tester.enterText(
      find.byKey(const ValueKey('duration-minutes')),
      '60',
    );
    await tester.pump();

    expect(last, const Duration(hours: 23, minutes: 59));
  });
}
