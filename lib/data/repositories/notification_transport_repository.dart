import '../../domain/models/notification_transport.dart';
import '../services/notification_transport_api.dart';
import 'auth_repository.dart';

/// The source of the notification transport directory
/// (`GET /api/notification-transport/`).
///
/// It does not store the token itself — it takes it from [AuthRepository].
class NotificationTransportRepository {
  NotificationTransportRepository({
    required NotificationTransportApi api,
    required AuthRepository auth,
  })  : _api = api,
        _auth = auth;

  final NotificationTransportApi _api;
  final AuthRepository _auth;

  Future<List<NotificationTransport>> fetchTransports() =>
      _api.fetchTransports(accessToken: _auth.tokenOrThrow);
}
