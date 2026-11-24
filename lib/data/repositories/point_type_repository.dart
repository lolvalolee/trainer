import '../../domain/models/localized_value.dart';
import '../../domain/models/point_type.dart';
import '../services/point_type_api.dart';
import 'auth_repository.dart';

/// The point type source (`/api/point-type/`).
///
/// The token is taken from [AuthRepository] before every request, so it is
/// always current, as in the other repositories.
class PointTypeRepository {
  PointTypeRepository({
    required PointTypeApi api,
    required AuthRepository auth,
  })  : _api = api,
        _auth = auth;

  final PointTypeApi _api;
  final AuthRepository _auth;

  Future<List<PointType>> fetchAll() =>
      _api.fetchPointTypes(accessToken: _auth.tokenOrThrow);

  /// Creates a point type with the name [name] (already encrypted when
  /// needed).
  Future<PointType> create(
    LocalizedValue name,
    Map<String, dynamic> extraData,
  ) =>
      _api.createPointType(
        accessToken: _auth.tokenOrThrow,
        name: name,
        extraData: extraData,
      );

  /// Updates the point type [pk]. `total_amount` is maintained by the server.
  Future<PointType> update(
    int pk,
    LocalizedValue name,
    Map<String, dynamic> extraData,
  ) =>
      _api.updatePointType(
        accessToken: _auth.tokenOrThrow,
        pk: pk,
        name: name,
        extraData: extraData,
      );

  Future<void> delete(int pk) =>
      _api.deletePointType(accessToken: _auth.tokenOrThrow, pk: pk);
}
