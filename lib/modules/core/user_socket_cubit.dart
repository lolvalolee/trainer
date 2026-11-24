import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/auth_repository.dart';
import '../../data/services/user_socket.dart';
import '../../domain/models/user_socket_message.dart';
import 'auth_cubit.dart';

part 'user_socket_state.dart';

/// Keeps the user's WebSocket channel in step with the session.
///
/// It listens to [AuthCubit]: as soon as a signed-in profile with an `id`
/// appears it connects to `/ws/user/<id>/`, and disconnects on sign-out. So the
/// channel lives exactly as long as the session and needs no manual calls from
/// the screens.
class UserSocketCubit extends Cubit<UserSocketState> {
  UserSocketCubit({
    required AuthCubit auth,
    required AuthRepository authRepository,
  })  : _auth = auth,
        super(const UserSocketState.initial()) {
    _socket = UserSocket(baseUrl: authRepository.baseUrl);
    _statusSub = _socket.statuses.listen(_onStatus);
    _messageSub = _socket.messages.listen(_onMessage);
    _authSub = _auth.stream.listen(_onAuth);
    // The current state is picked up at once: the cubit may be created when the
    // session has already been restored from disk (the splash ran earlier).
    _onAuth(_auth.state);
  }

  final AuthCubit _auth;
  late final UserSocket _socket;
  late final StreamSubscription<UserSocketStatus> _statusSub;
  late final StreamSubscription<dynamic> _messageSub;
  late final StreamSubscription<AuthState> _authSub;

  /// The parsed useful messages (`items-change`) — for the screens' cubits.
  ///
  /// The frames are filtered by `action` here; the consumers already get only
  /// what makes sense and filter by their own `objectType` afterwards.
  final _itemsChanged = StreamController<UserSocketMessage>.broadcast();

  /// The stream of object changes (`items-change`). Subscribers get the parsed
  /// message and decide themselves whether it is their type.
  Stream<UserSocketMessage> get itemsChanged => _itemsChanged.stream;

  /// Whether the profile has already been requested — so requests do not loop.
  bool _profileRequested = false;

  /// Reacts to the auth state: connects the channel by `user.id` or drops it.
  void _onAuth(AuthState state) {
    final id = state.user?.id;
    if (state.isLoggedIn && id != null) {
      _profileRequested = false;
      _socket.connect(id);
      return;
    }
    // The session exists but the profile is not loaded yet — it is requested
    // here (once). Otherwise the channel would not come up until some screen
    // loaded the profile itself. After loading, a new AuthState with `user.id`
    // arrives and the channel connects.
    if (state.isLoggedIn && !_profileRequested) {
      _profileRequested = true;
      _auth.loadProfile();
    }
    _socket.disconnect();
  }

  void _onStatus(UserSocketStatus status) {
    if (!isClosed) emit(state.copyWith(status: status));
  }

  void _onMessage(dynamic message) {
    if (isClosed) return;
    // The frame is parsed; anything that is not `items-change` stays in the
    // state as "the last raw message" only — it is not handed to consumers.
    final parsed = UserSocketMessage.tryParse(message);
    emit(state.copyWith(lastMessage: message));
    if (parsed != null && !_itemsChanged.isClosed) {
      _itemsChanged.add(parsed);
    }
  }

  /// Sends a message into the channel (if it is open).
  void send(Object data) => _socket.send(data);

  @override
  Future<void> close() async {
    await _authSub.cancel();
    await _statusSub.cancel();
    await _messageSub.cancel();
    await _itemsChanged.close();
    await _socket.dispose();
    return super.close();
  }
}
