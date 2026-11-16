import '../../domain/models/point_record.dart';
import '../services/point_record_api.dart';
import 'auth_repository.dart';

/// Джерело рухів балів (`/api/point-record/`).
class PointRecordRepository {
  PointRecordRepository({
    required PointRecordApi api,
    required AuthRepository auth,
  })  : _api = api,
        _auth = auth;

  final PointRecordApi _api;
  final AuthRepository _auth;

  /// Списує [record] балів типу [pointTypeId].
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
