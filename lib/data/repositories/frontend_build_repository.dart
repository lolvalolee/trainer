import '../services/frontend_build_api.dart';
import 'auth_repository.dart';

/// The source of the frontend fork build.
///
/// It does not store the token itself — it takes it from [AuthRepository]
/// before every request.
class FrontendBuildRepository {
  FrontendBuildRepository({
    required FrontendBuildApi api,
    required AuthRepository auth,
  })  : _api = api,
        _auth = auth;

  final FrontendBuildApi _api;
  final AuthRepository _auth;

  Future<void> startBuild() =>
      _api.startBuild(accessToken: _auth.tokenOrThrow);
}
