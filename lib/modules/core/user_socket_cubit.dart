import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/auth_repository.dart';
import '../../data/services/user_socket.dart';
import '../../domain/models/user_socket_message.dart';
import 'auth_cubit.dart';

part 'user_socket_state.dart';

/// Тримає WebSocket-канал користувача у відповідності до сесії.
///
/// Слухає [AuthCubit]: щойно зʼявляється залогінений профіль з `id` —
/// підключається до `/ws/user/<id>/`, а при виході — розʼєднується. Так канал
/// живе рівно стільки, скільки триває сесія, і не потребує ручних викликів з
/// екранів.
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
    // Підхоплюємо поточний стан одразу: кубіт може створитися, коли сесія
    // вже відновлена з диска (заставка відпрацювала раніше).
    _onAuth(_auth.state);
  }

  final AuthCubit _auth;
  late final UserSocket _socket;
  late final StreamSubscription<UserSocketStatus> _statusSub;
  late final StreamSubscription<dynamic> _messageSub;
  late final StreamSubscription<AuthState> _authSub;

  /// Розібрані корисні повідомлення (`items-change`) — для кубітів екранів.
  ///
  /// Саме тут фільтруємо кадри за `action`; споживачі вже отримують лише те,
  /// що має сенс, і далі фільтрують за своїм `objectType`.
  final _itemsChanged = StreamController<UserSocketMessage>.broadcast();

  /// Потік змін обʼєктів (`items-change`). Підписники отримують розібране
  /// повідомлення й самі вирішують, чи це їхній тип.
  Stream<UserSocketMessage> get itemsChanged => _itemsChanged.stream;

  /// Чи вже попросили довантажити профіль — щоб не зациклити запити.
  bool _profileRequested = false;

  /// Реагує на стан авторизації: підключає канал за `user.id` або рве його.
  void _onAuth(AuthState state) {
    final id = state.user?.id;
    if (state.isLoggedIn && id != null) {
      _profileRequested = false;
      _socket.connect(id);
      return;
    }
    // Сесія є, але профіль ще не завантажений — просимо його тут (один раз).
    // Інакше канал не підніметься, доки якийсь екран сам не догрузить профіль.
    // Після завантаження прийде новий AuthState з `user.id`, і ми підключимось.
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
    // Пробуємо розібрати кадр; усе, що не `items-change`, лишається лише в
    // стані як «останнє сире повідомлення» — споживачам його не віддаємо.
    final parsed = UserSocketMessage.tryParse(message);
    emit(state.copyWith(lastMessage: message));
    if (parsed != null && !_itemsChanged.isClosed) {
      _itemsChanged.add(parsed);
    }
  }

  /// Надіслати повідомлення в канал (якщо відкрито).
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
