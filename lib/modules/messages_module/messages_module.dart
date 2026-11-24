import 'package:flutter_modular/flutter_modular.dart';

import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/message_repository.dart';
import '../../data/services/message_api.dart';
import '../core/user_socket_cubit.dart';
import '../core_module.dart';
import 'cubits/messages/messages_cubit.dart';
import 'messages_routes_config.dart';
import 'screens/messages/messages_screen.dart';

/// The messages feature: its own api, repository, cubit and screen.
///
/// It depends on [CoreModule] for `AuthRepository` (the token).
class MessagesModule extends Module {
  @override
  List<Module> get imports => [CoreModule()];

  @override
  void binds(i) {
    i.addLazySingleton(MessageApi.new);
    i.addLazySingleton(
      () => MessageRepository(
        api: i<MessageApi>(),
        auth: i<AuthRepository>(),
      ),
    );
    i.addLazySingleton(
      () => MessagesCubit(
        repository: i<MessageRepository>(),
        // The user socket from the core: the list updates live on changes.
        userSocket: i<UserSocketCubit>(),
      ),
    );
  }

  @override
  void routes(r) {
    r.child(
      MessagesListRoute.scheme,
      child: (_) => const MessagesScreen(),
    );
  }
}
