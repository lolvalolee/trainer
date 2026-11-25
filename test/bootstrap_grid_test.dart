import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_starter/widgets/app_core/bootstrap_grid.dart';

/// Cells of one row are as tall as the tallest one.
///
/// This broke when the grid was a `Wrap`: it measures every child on its own,
/// so a card with a two-line title stood taller than its neighbours and the
/// row came out ragged on a wide screen.
void main() {
  /// A cell of a known height — stands in for a card whose title wrapped.
  Widget cell(double height, {int span = 3}) => BootstrapCol(
        sm: span,
        child: SizedBox(height: height),
      );

  Future<void> pump(WidgetTester tester, List<Widget> cells) async {
    // Wide enough for four spans of 3 (the desktop breakpoint is 1200+).
    tester.view.physicalSize = const Size(1400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(width: 1200, child: BootstrapGrid(children: cells)),
          ),
        ),
      ),
    );
  }

  testWidgets('cells of one row share the height of the tallest',
      (tester) async {
    await pump(tester, [cell(40), cell(90), cell(60)]);

    // A cell is stretched by the Row, so its own SizedBox has no height of its
    // own — what matters is the size it is rendered at.
    final sizes = tester
        .widgetList<BootstrapCol>(find.byType(BootstrapCol))
        .map((col) => tester.getSize(find.byWidget(col)).height)
        .toSet();

    expect(sizes.length, 1, reason: 'every cell of the row must be as tall');
    expect(sizes.single, 90);
  });

  testWidgets('a cell that does not fit moves to the next row',
      (tester) async {
    // Five cells of a quarter-row each: four in the first row, one in the
    // second — and the lone cell of the second row is not stretched to the
    // height of the first.
    await pump(tester, [cell(40), cell(40), cell(40), cell(40), cell(70)]);

    final sizes = tester
        .widgetList<BootstrapCol>(find.byType(BootstrapCol))
        .map((col) => tester.getSize(find.byWidget(col)).height)
        .toList();

    expect(sizes, [40, 40, 40, 40, 70]);
  });
}
