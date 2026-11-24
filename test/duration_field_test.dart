import 'package:flutter/material.dart';
import 'package:flutter_starter/widgets/app_core/duration_field.dart';
import 'package:flutter_test/flutter_test.dart';

/// Checks that `DurationField` assembles days, hours and minutes into one
/// `Duration`.
///
/// The reason this belongs in a test: the condition forms send
/// `Duration.inSeconds` in `extra_data.duration`, and a "hours as days" mistake
/// is invisible to the eye here — the number is an integer either way and the
/// server accepts it.
void main() {
  testWidgets('days, hours and minutes add up into a Duration', (tester) async {
    Duration? last;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => DurationField(
              label: 'Duration',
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

    // 2 days + 5 hours + 30 minutes = 2 * 24 * 60 + 5 * 60 + 30 = 3210
    // minutes.
    expect(last, const Duration(days: 2, hours: 5, minutes: 30));
    expect(last!.inMinutes, 2 * 24 * 60 + 5 * 60 + 30);
  });

  testWidgets('hours are clipped to 23, minutes to 59', (tester) async {
    Duration? last;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DurationField(
            label: 'Duration',
            onChanged: (value) => last = value,
          ),
        ),
      ),
    );

    // The hours field must never hold "24": otherwise an hour and a day can be
    // written two ways and the difference silently reaches the server.
    await tester.enterText(find.byKey(const ValueKey('duration-hours')), '24');
    await tester.enterText(
      find.byKey(const ValueKey('duration-minutes')),
      '60',
    );
    await tester.pump();

    expect(last, const Duration(hours: 23, minutes: 59));
  });
}
