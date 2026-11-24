import '../../domain/models/point_record.dart';
import '../services/point_record_api.dart';
import 'auth_repository.dart';

/// The source of the points movements (`/api/point-record/`).
class PointRecordRepository {
  PointRecordRepository({
    required PointRecordApi api,
    required AuthRepository auth,
  })  : _api = api,
        _auth = auth;

  final PointRecordApi _api;
  final AuthRepository _auth;

  /// Writes off [record] points of the type [pointTypeId].
  Future<PointRecord> create({
    required int pointTypeId,
    required double record,
  }) =>
      _api.createRecord(
        accessToken: _auth.tokenOrThrow,
        pointTypeId: pointTypeId,
        record: record,
      );
}
