import 'package:flutter/material.dart';

/// A Bootstrap-like 12-column grid.
///
/// The point is the same as `col-*` in Bootstrap: a cell takes a share of the
/// row — a span of 3 means 3 columns of 12, so four cells fit in a row — and
/// the number of columns actually available depends on the screen width, like
/// `xs`/`sm`/`md`/`lg`/`xl` do there.
///
/// ```dart
/// BootstrapGrid(
///   children: [
///     BootstrapCol(sm: 3, child: someCard),   // four in a row from 576 px up
///     BootstrapCol(sm: 6, child: bigCard),    // two in a row
///   ],
/// )
/// ```
///
/// Only the spans are per breakpoint, so a cell is one [BootstrapCol] with the
/// span of each breakpoint rather than five separate classes.
///
/// The difference from Bootstrap that matters: cells are laid out **row by
/// row**, so a cell that does not fit the rest of the row moves to the next one
/// instead of leaving a hole. That is why a span cannot exceed the number of
/// columns of the current breakpoint — it is clamped to it.
///
/// Cells of one row are always **as tall as the tallest of them**: a card with
/// a two-line title does not make its neighbours shorter than itself. The rows
/// are laid out by hand ([IntrinsicHeight] per row) rather than by a [Wrap]:
/// `Wrap` measures each child on its own, so a row would come out ragged.
class BootstrapGrid extends StatelessWidget {
  const BootstrapGrid({
    super.key,
    required this.children,
    this.spacing = 12,
    this.runSpacing = 12,
  });

  final List<Widget> children;

  /// Horizontal gap between the cells of a row.
  final double spacing;

  /// Vertical gap between rows.
  final double runSpacing;

  @override
  Widget build(BuildContext context) {
    final breakpoint = BootstrapBreakpoint.of(context);
    final columns = breakpoint.columns;

    return LayoutBuilder(
      builder: (context, constraints) {
        final available = constraints.maxWidth;
        // The row width minus all horizontal gaps; the rest is shared equally
        // between the columns of this breakpoint.
        final unit = available <= 0
            ? 0.0
            : ((available - spacing * (columns - 1)) / columns)
                .clamp(0.0, available);

        // Width of a cell: its span's share of the row, gaps included.
        double widthOf(Widget child) {
          if (child is! BootstrapCol) return available; // col-12
          final span = child.span(breakpoint);
          return unit * span + spacing * (span - 1);
        }

        // Group the children into rows. A cell starts a row when the cells
        // before it already fill the row's width.
        final rows = <List<Widget>>[];
        var row = <Widget>[];
        var used = 0.0;
        for (final child in children) {
          final width = widthOf(child);
          if (row.isNotEmpty && used + spacing + width > available + 0.01) {
            rows.add(row);
            row = <Widget>[];
            used = 0;
          }
          row.add(child);
          used += (row.length > 1 ? spacing : 0) + width;
        }
        if (row.isNotEmpty) rows.add(row);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) SizedBox(height: runSpacing),
              // IntrinsicHeight gives every cell of the row the height of the
              // tallest one; `stretch` then makes the cards themselves fill it.
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var j = 0; j < rows[i].length; j++) ...[
                      if (j > 0) SizedBox(width: spacing),
                      SizedBox(width: widthOf(rows[i][j]), child: rows[i][j]),
                    ],
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// One cell of a [BootstrapGrid]: the span of each breakpoint.
///
/// The fields follow Bootstrap's classes:
///
/// | field | Bootstrap class | from the width |
/// |-------|-----------------|----------------|
/// | [xs]  | `col-*`         | 0              |
/// | [sm]  | `col-sm-*`      | [BootstrapBreakpoint.smWidth] |
/// | [md]  | `col-md-*`      | [BootstrapBreakpoint.mdWidth] |
/// | [lg]  | `col-lg-*`      | [BootstrapBreakpoint.lgWidth] |
/// | [xl]  | `col-xl-*`      | [BootstrapBreakpoint.xlWidth] |
///
/// A field left `null` means "keep the span of the smaller breakpoint": set
/// only [sm] and the cell keeps that span at `md`/`lg`/`xl` too.
class BootstrapCol extends StatelessWidget {
  const BootstrapCol({
    super.key,
    required this.child,
    this.xs,
    this.sm,
    this.md,
    this.lg,
    this.xl,
  });

  final Widget child;

  /// Span below [BootstrapBreakpoint.smWidth]. `null` means the cell fills the
  /// row on a phone.
  final int? xs;
  final int? sm;
  final int? md;
  final int? lg;
  final int? xl;

  /// The span for [breakpoint], clamped to its number of columns.
  ///
  /// The largest set span at or below [breakpoint] wins; when every larger
  /// breakpoint has one, it is the smallest — that is how `col-sm-3` behaves:
  /// 3 from `sm` up, `xs` (or the full row) below it.
  int span(BootstrapBreakpoint breakpoint) {
    final span = switch (breakpoint) {
      BootstrapBreakpoint.xl => xl ?? lg ?? md ?? sm ?? xs ?? 12,
      BootstrapBreakpoint.lg => lg ?? md ?? sm ?? xs ?? 12,
      BootstrapBreakpoint.md => md ?? sm ?? xs ?? 12,
      BootstrapBreakpoint.sm => sm ?? xs ?? 12,
      BootstrapBreakpoint.xs => xs ?? 12,
    };
    return span.clamp(1, breakpoint.columns);
  }

  @override
  Widget build(BuildContext context) => child;
}

/// The breakpoints of [BootstrapGrid], at the same widths Bootstrap uses.
///
/// A breakpoint also says how many columns the grid lays out at that width:
/// the Bootstrap 12 from [mdWidth] up, fewer on a phone — 12 columns do not fit
/// a 360 px screen without turning every cell into a sliver.
enum BootstrapBreakpoint {
  /// Below [smWidth]: a phone.
  xs(4),

  /// From [smWidth]: a large phone, a small tablet.
  sm(6),

  /// From [mdWidth]: a tablet.
  md(12),

  /// From [lgWidth]: a desktop.
  lg(12),

  /// From [xlWidth]: a wide desktop.
  xl(12);

  const BootstrapBreakpoint(this.columns);

  /// How many columns the grid has at this breakpoint. A cell can take at most
  /// this many, whatever its span says.
  final int columns;

  static const double smWidth = 576;
  static const double mdWidth = 768;
  static const double lgWidth = 992;
  static const double xlWidth = 1200;

  /// The breakpoint for the current screen width.
  static BootstrapBreakpoint of(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= xlWidth) return BootstrapBreakpoint.xl;
    if (width >= lgWidth) return BootstrapBreakpoint.lg;
    if (width >= mdWidth) return BootstrapBreakpoint.md;
    if (width >= smWidth) return BootstrapBreakpoint.sm;
    return BootstrapBreakpoint.xs;
  }
}
