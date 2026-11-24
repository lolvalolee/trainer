import 'dart:async';

import 'package:flutter/material.dart';

/// Shows how much time has passed since the event started.
///
/// When [startedAt] is empty nothing is drawn. Otherwise the difference between
/// the start time and "now" is recomputed every second and drawn as `HH:MM:SS`
/// (the hours may exceed 24).
class ElapsedSinceStart extends StatefulWidget {
  const ElapsedSinceStart({super.key, required this.startedAt});

  /// The start time (an ISO string as it came from the server) or `null`.
  final String? startedAt;

  @override
  State<ElapsedSinceStart> createState() => _ElapsedSinceStartState();
}

class _ElapsedSinceStartState extends State<ElapsedSinceStart> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.startedAt != null) _startTimer();
  }

  @override
  void didUpdateWidget(covariant ElapsedSinceStart old) {
    super.didUpdateWidget(old);
    // The start time may have appeared or gone — restart the timer when
    // needed.
    if (old.startedAt != widget.startedAt) {
      _timer?.cancel();
      _timer = null;
      if (widget.startedAt != null) _startTimer();
    }
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final start = DateTime.tryParse(widget.startedAt ?? '');
    if (start == null) return const SizedBox.shrink();

    final elapsed = DateTime.now().difference(start);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Icon(Icons.timer_outlined, size: 14, color: theme.colorScheme.outline),
          const SizedBox(width: 6),
          Text(_format(elapsed), style: theme.textTheme.labelSmall),
        ],
      ),
    );
  }

  /// `HH:MM:SS` without a limit on the number of hours.
  String _format(Duration elapsed) {
    final seconds = elapsed.isNegative ? Duration.zero : elapsed;
    final h = seconds.inHours.toString().padLeft(2, '0');
    final m = (seconds.inMinutes % 60).toString().padLeft(2, '0');
    final s = (seconds.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }
}
