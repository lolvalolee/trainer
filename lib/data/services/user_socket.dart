import 'dart:async';

import 'package:web_socket_channel/web_socket_channel.dart';

/// Адреса WebSocket-каналу користувача.
///
/// Перетворює базовий HTTP-URL бекенду на `ws`/`wss` і додає шлях
/// `/ws/user/<id>/`. Авторизацію несе cookie-сесія Django — браузер надсилає
/// її сам разом з апгрейдом, тож у URL жодних токенів не треба.
///
/// Порожній [baseUrl] означає «той самий хост, що й сторінка»: беремо origin
/// з [Uri.base] (у web це адреса застосунку) — так WS працює за ngrok/проксі
/// без явної адреси сервера.
Uri userSocketUri({required String baseUrl, required int userId}) {
  final raw = baseUrl.trim();
  final base = raw.isEmpty ? Uri.base : Uri.parse(raw);

  final scheme = switch (base.scheme) {
    'https' => 'wss',
    'http' => 'ws',
    'ws' => 'ws',
    'wss' => 'wss',
    _ => base.scheme,
  };
  return base.replace(scheme: scheme, path: '/ws/user/$userId/');
}

/// Стан зʼєднання з каналом користувача.
enum UserSocketStatus { connecting, connected, disconnected }

/// Тонка обгортка над WebSocket-каналом `/ws/user/<id>/`.
///
/// Сама відкриває, тримає й перевідкриває зʼєднання, а назовні віддає потік
/// повідомлень і потік статусів. Не знає ні про авторизацію, ні про UI — це
/// дозволяє тримати мережеву логіку в одному місці й легко її підміняти.
///
/// Авторизація — **cookie Django**: браузер додає її до handshake сам. На web
/// заголовки WebSocket задати неможливо, і не треба.
class UserSocket {
  UserSocket({required this.baseUrl});

  /// Базова HTTP-адреса бекенду (напр. `http://127.0.0.1:8000`).
  final String baseUrl;

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _reconnectTimer;

  /// Скільки разів поспіль не вдалося підключитися — для backoff.
  int _attempt = 0;

  /// id користувача, для якого тримаємо канал. `null` — канал не потрібен.
  int? _userId;

  /// Чи користувач сам попросив розʼєднатися (тоді reconnect не потрібен).
  bool _disposed = false;

  final _messages = StreamController<dynamic>.broadcast();
  final _statuses = StreamController<UserSocketStatus>.broadcast();

  UserSocketStatus _status = UserSocketStatus.disconnected;

  /// Повідомлення від сервера (зазвичай JSON-рядок).
  Stream<dynamic> get messages => _messages.stream;

  /// Зміни стану зʼєднання.
  Stream<UserSocketStatus> get statuses => _statuses.stream;

  UserSocketStatus get status => _status;

  /// Підключає канал для користувача [userId].
  ///
  /// Повторний виклик із тим самим [userId] нічого не робить; з іншим —
  /// спершу закриває попередній канал.
  void connect(int userId) {
    _disposed = false;
    if (_userId == userId && _channel != null) return;

    _closeChannel();
    _userId = userId;
    _attempt = 0;
    _open();
  }

  /// Розʼєднує канал і забороняє авто-перепідключення.
  void disconnect() {
    _disposed = true;
    _userId = null;
    _closeChannel();
    _setStatus(UserSocketStatus.disconnected);
  }

  void _open() {
    final userId = _userId;
    if (userId == null || _disposed) return;

    _setStatus(UserSocketStatus.connecting);
    final uri = userSocketUri(baseUrl: baseUrl, userId: userId);

    try {
      final channel = WebSocketChannel.connect(uri);
      _channel = channel;

      // `ready` завершується, коли handshake пройшов (або падає з помилкою).
      channel.ready.then((_) {
        if (_disposed || _channel != channel) return;
        _attempt = 0;
        _setStatus(UserSocketStatus.connected);
      }).catchError((_) {
        // Помилку handshake проковтуємо — про неї скаже закриття потоку.
      });

      _subscription = channel.stream.listen(
        _messages.add,
        onError: (_) => _onClosed(),
        onDone: _onClosed,
        cancelOnError: true,
      );
    } catch (_) {
      _onClosed();
    }
  }

  /// Канал закрився: статус і, якщо користувач не виходив, спроба відкрити знову.
  void _onClosed() {
    _cancelSubscription();
    if (_disposed || _userId == null) {
      _setStatus(UserSocketStatus.disconnected);
      return;
    }
    _setStatus(UserSocketStatus.disconnected);
    _scheduleReconnect();
  }

  void _scheduleReconnect() {
    _reconnectTimer?.cancel();
    // Простий експоненційний backoff із межею: 1с, 2с, 4с… до 30с.
    final seconds = (1 << _attempt.clamp(0, 5)).clamp(1, 30);
    _attempt++;
    _reconnectTimer = Timer(Duration(seconds: seconds), _open);
  }

  void _closeChannel() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _cancelSubscription();
    _channel?.sink.close();
    _channel = null;
  }

  void _cancelSubscription() {
    _subscription?.cancel();
    _subscription = null;
  }

  void _setStatus(UserSocketStatus next) {
    if (_status == next) return;
    _status = next;
    if (!_statuses.isClosed) _statuses.add(next);
  }

  /// Надсилає повідомлення в канал, якщо зʼєднання відкрите.
  void send(Object data) {
    _channel?.sink.add(data);
  }

  Future<void> dispose() async {
    _disposed = true;
    _userId = null;
    _closeChannel();
    await _messages.close();
    await _statuses.close();
  }
}
