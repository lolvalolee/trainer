import 'dart:async';

import 'package:flutter/material.dart';

/// Вид сповіщення — визначає іконку й колір.
enum AppNoticeType { success, error, info }

/// Сповіщення застосунку: коротка картка вгорі по центру, поверх усіх екранів.
///
/// Це не `SnackBar` (той завжди внизу й привʼязаний до `Scaffold`). Тут —
/// власний оверлей, щоб показувати повідомлення з будь-якого місця, навіть
/// якщо екран змінюється. Показ — через [AppNotice.show], а малює його
/// [AppNoticeHost], який стоїть над усім деревом (див. `App`).
class AppNotice {
  AppNotice._();

  /// Поточне сповіщення або `null`. [AppNoticeHost] слухає й анімує його.
  static final ValueNotifier<_Notice?> _current =
      ValueNotifier<_Notice?>(null);

  /// Показує сповіщення [text] типу [type].
  static void show(String text, {AppNoticeType type = AppNoticeType.info}) {
    _current.value = _Notice(text: text, type: type, id: _nextId++);
  }

  /// Показує сповіщення про успіх.
  static void success(String text) => show(text, type: AppNoticeType.success);

  /// Показує сповіщення про помилку.
  static void error(String text) => show(text, type: AppNoticeType.error);

  /// Ховає поточне сповіщення (напр. після свайпу).
  static void hide() => _current.value = null;

  static int _nextId = 0;
}

/// Дані сповіщення. [id] потрібен, щоб хост відрізняв нове повідомлення від
/// того самого тексту й заново запускав таймер/анімацію.
class _Notice {
  const _Notice({required this.text, required this.type, required this.id});

  final String text;
  final AppNoticeType type;
  final int id;
}

/// Хост сповіщень: малює поточне [AppNotice.current] поверх усього вмісту.
///
/// Ставиться в `MaterialApp.builder`, тож живе над усіма екранами й не
/// зникає при навігації.
class AppNoticeHost extends StatefulWidget {
  const AppNoticeHost({super.key, required this.child});

  final Widget child;

  @override
  State<AppNoticeHost> createState() => _AppNoticeHostState();
}

class _AppNoticeHostState extends State<AppNoticeHost> {
  /// Тривалість показу до автозакриття. Поки константа; згодом братиметься
  /// з налаштувань (`GET /api/private-settings/`).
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

  /// Нове сповіщення — запускаємо таймер автозакриття; `null` — скасовуємо.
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
                  // Ключ за id — нове повідомлення будує банер заново,
                  // тож анімація появи відтворюється з нуля.
                  key: ValueKey(notice?.id),
                  notice: notice,
                ),
              ),
            ),
          ),
        ],
      );
}

/// Сам банер: анімація зсуву/прозорості, свайп угору — закрити.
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
    // Немає повідомлення — нічого не малюємо (порожній слот).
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
