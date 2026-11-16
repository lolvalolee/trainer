import '../../domain/models/localized_value.dart';
import '../../domain/models/point_type.dart';
import '../services/point_type_api.dart';
import 'auth_repository.dart';

/// Джерело типів нагород (`/api/point-type/`).
///
/// Токен бере з [AuthRepository] перед кожним запитом — тож він завжди
/// актуальний, як і в інших репозиторіях.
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

  /// Створює тип нагороди з назвою [name] (вже зашифрованою, якщо треба).
  Future<PointType> create(
    LocalizedValue name,
    Map<String, dynamic> extraData,
  ) =>
      _api.createPointType(
        accessToken: _auth.tokenOrThrow,
        name: name,
        extraData: extraData,
      );

  /// Оновлює тип нагороди [pk]. `total_amount` сервер веде сам.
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
