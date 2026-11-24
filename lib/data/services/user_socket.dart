import 'dart:async';

import 'package:web_socket_channel/web_socket_channel.dart';

/// The address of the user's WebSocket channel.
///
/// Turns the backend's base HTTP URL into `ws`/`wss` and adds the path
/// `/ws/user/<id>/`. Auth is carried by the Django cookie session — the browser
/// sends it along with the upgrade, so no tokens are needed in the URL.
///
/// An empty [baseUrl] means "the same host as the page": the origin comes from
/// [Uri.base] (on web, the app address) — so the socket works behind
/// ngrok/proxies without an explicit server address.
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

/// The connection state of the user's channel.
enum UserSocketStatus { connecting, connected, disconnected }

/// A thin wrapper over the `/ws/user/<id>/` WebSocket channel.
///
/// It opens, keeps and reopens the connection itself, exposing a message stream
/// and a status stream. It knows neither auth nor UI — that keeps the network
/// logic in one place and easy to swap.
///
/// Auth is the **Django cookie**: the browser adds it to the handshake itself.
/// On web WebSocket headers cannot be set, and there is no need.
class UserSocket {
  UserSocket({required this.baseUrl});

  /// The backend's base HTTP address (e.g. `http://127.0.0.1:8000`).
  final String baseUrl;

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _reconnectTimer;

  /// How many connection attempts failed in a row — for the backoff.
  int _attempt = 0;

  /// The user id the channel is kept for. `null` means no channel is needed.
  int? _userId;

  /// Whether the user asked to disconnect (then no reconnect is needed).
  bool _disposed = false;

  final _messages = StreamController<dynamic>.broadcast();
  final _statuses = StreamController<UserSocketStatus>.broadcast();

  UserSocketStatus _status = UserSocketStatus.disconnected;

  /// Messages from the server (usually a JSON string).
  Stream<dynamic> get messages => _messages.stream;

  /// Connection state changes.
  Stream<UserSocketStatus> get statuses => _statuses.stream;

  UserSocketStatus get status => _status;

  /// Connects the channel for the user [userId].
  ///
  /// A repeated call with the same [userId] does nothing; with another one the
  /// previous channel is closed first.
  void connect(int userId) {
    _disposed = false;
    if (_userId == userId && _channel != null) return;

    _closeChannel();
    _userId = userId;
    _attempt = 0;
    _open();
  }

  /// Disconnects the channel and forbids automatic reconnection.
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

      // `ready` completes once the handshake is done (or fails with an error).
      channel.ready.then((_) {
        if (_disposed || _channel != channel) return;
        _attempt = 0;
        _setStatus(UserSocketStatus.connected);
      }).catchError((_) {
        // The handshake error is swallowed — the stream closing reports it.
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

  /// The channel closed: update the status and, unless the user signed out,
  /// try to open it again.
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
    // A simple exponential backoff with a cap: 1s, 2s, 4s… up to 30s.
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

  /// Sends a message into the channel when the connection is open.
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
