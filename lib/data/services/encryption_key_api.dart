import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';

import '../../domain/models/encryption_key.dart';
import '../../utils/json.dart';
import 'api_error.dart';
import 'auth_api.dart';
import 'base_api.dart';

/// A wrapper over `GET/POST/DELETE /api/encryption-key/`.
///
/// The endpoint is protected — an `access` token in the `Authorization` header
/// is required. The token arrives as a ready argument: the api layer knows
/// nothing about storage.
///
/// Editing (PUT/PATCH) is deliberately not implemented — a key is either created
/// or deleted.
class EncryptionKeyApi extends BaseApi {
  EncryptionKeyApi({super.dio, super.baseUrl});

  static const String _path = '/api/encryption-key/';

  /// Loads the first page of the key list.
  ///
  /// Pagination is not walked yet: only the first page's `results` are taken.
  Future<List<EncryptionKey>> fetchKeys({required String accessToken}) async {
    try {
      final response = await dio.get<Map<String, dynamic>>(
        url(_path),
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return asMapList(response.data?['results'])
          .map(EncryptionKey.fromJson)
          .toList();
    } on DioException catch (e) {
      throw apiException(e, what: 'apiError.requestFailed'.tr());
    }
  }

  /// Creates a key. Returns the created object (with the server's `id`).
  Future<EncryptionKey> createKey({
    required String accessToken,
    required String name,
    String? checkPhrase,
  }) async {
    try {
      final response = await dio.post<Map<String, dynamic>>(
        url(_path),
        data: {
          'name': name,
          if (checkPhrase != null && checkPhrase.isNotEmpty)
            'check_phrase': checkPhrase,
        },
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      final data = asMap(response.data);
      if (data == null) {
        throw AuthApiException('apiError.emptyResponse'.tr());
      }
      return EncryptionKey.fromJson(data);
    } on DioException catch (e) {
      throw apiException(e, what: 'apiError.requestFailed'.tr());
    }
  }

  /// Deletes a key by id (`DELETE /api/encryption-key/{id}/`).
  Future<void> deleteKey({
    required String accessToken,
    required int id,
  }) async {
    try {
      await dio.delete<void>(
        '${url(_path)}$id/',
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
    } on DioException catch (e) {
      throw apiException(e, what: 'apiError.requestFailed'.tr());
    }
  }
}
