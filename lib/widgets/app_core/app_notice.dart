import 'dart:async';

import 'package:flutter/material.dart';

/// The notice kind — it decides the icon and the colour.
enum AppNoticeType { success, error, info }

/// An app notice: a short card at the top centre, above every screen.
///
/// It is not a `SnackBar` (that one is always at the bottom and tied to a
/// `Scaffold`). This is a custom overlay, so a message can be shown from
/// anywhere even when the screen changes. It is shown through [AppNotice.show]
/// and drawn by [AppNoticeHost], which sits above the whole tree (see `App`).
class AppNotice {
  AppNotice._();

  /// The current notice, or `null`. [AppNoticeHost] listens to and animates
  /// it.
  static final ValueNotifier<_Notice?> _current =
      ValueNotifier<_Notice?>(null);

  /// Shows a notice with the [text] and the [type].
  static void show(String text, {AppNoticeType type = AppNoticeType.info}) {
    _current.value = _Notice(text: text, type: type, id: _nextId++);
  }

  /// Shows a success notice.
  static void success(String text) => show(text, type: AppNoticeType.success);

  /// Shows an error notice.
  static void error(String text) => show(text, type: AppNoticeType.error);

  /// Hides the current notice (after a swipe, for example).
  static void hide() => _current.value = null;

  static int _nextId = 0;
}

/// Notice data. The id lets the host tell a new message from the very same text
/// and restart the timer/animation.
class _Notice {
  const _Notice({required this.text, required this.type, required this.id});

  final String text;
  final AppNoticeType type;
  final int id;
}

/// The notice host: draws the current notice above all content.
///
/// Placed in `MaterialApp.builder`, so it lives above every screen and survives
/// navigation.
class AppNoticeHost extends StatefulWidget {
  const AppNoticeHost({super.key, required this.child});

  final Widget child;

  @override
  State<AppNoticeHost> createState() => _AppNoticeHostState();
}

class _AppNoticeHostState extends State<AppNoticeHost> {
  /// How long a notice stays before closing itself. A constant for now; it will
  /// come from the settings later (`GET /api/private-settings/`).
  static const Duration _visibleFor = Duration(seconds: 3);

  Timer? _timer;

  @override
  void initState() {
    super.initState();
    AppNotice._current.addListener(_onNotice);
  }

  @override
  void dispose() {
    _timer?.cancel();
    AppNotice._current.removeListener(_onNotice);
    super.dispose();
  }

  /// A new notice starts the auto-close timer; `null` cancels it.
  void _onNotice() {
    _timer?.cancel();
    if (AppNotice._current.value == null) return;
    _timer = Timer(_visibleFor, AppNotice.hide);
  }

  @override
  Widget build(BuildContext context) => Stack(
        children: [
          widget.child,
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: ValueListenableBuilder<_Notice?>(
              valueListenable: AppNotice._current,
              builder: (context, notice, _) => SafeArea(
                child: _NoticeBanner(
                  // The key is the id — a new message rebuilds the banner, so
                  // the entrance animation plays from the start.
                  key: ValueKey(notice?.id),
                  notice: notice,
                ),
              ),
            ),
          ),
        ],
      );
}

/// The banner itself: a slide/fade animation, a swipe up closes it.
class _NoticeBanner extends StatefulWidget {
  const _NoticeBanner({super.key, required this.notice});

  final _Notice? notice;

  @override
  State<_NoticeBanner> createState() => _NoticeBannerState();
}

class _NoticeBannerState extends State<_NoticeBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );

  late final Animation<Offset> _slide = Tween<Offset>(
    begin: const Offset(0, -1),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

  @override
  void initState() {
    super.initState();
    if (widget.notice != null) _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final notice = widget.notice;
    // No notice — draw nothing (an empty slot).
    if (notice == null) return const SizedBox.shrink();

    final scheme = Theme.of(context).colorScheme;
    final (color, icon) = switch (notice.type) {
      AppNoticeType.success => (Colors.green.shade600, Icons.check_circle),
      AppNoticeType.error => (scheme.error, Icons.error_outline),
      AppNoticeType.info => (scheme.primary, Icons.info_outline),
    };

    return Align(
      alignment: Alignment.topCenter,
      child: SlideTransition(
        position: _slide,
        child: FadeTransition(
          opacity: _controller,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Dismissible(
              key: ValueKey('notice-${notice.id}'),
              direction: DismissDirection.up,
              onDismissed: (_) => AppNotice.hide(),
              child: Material(
                color: color,
                borderRadius: BorderRadius.circular(12),
                elevation: 4,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, color: Colors.white, size: 20),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          notice.text,
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
