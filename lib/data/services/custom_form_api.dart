import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';

import '../../domain/models/custom_form.dart';
import '../../utils/json.dart';
import 'api_error.dart';
import 'auth_api.dart';
import 'base_api.dart';

/// A wrapper over `/api/custom-form/`.
///
/// The endpoint is protected — an `access` token in the `Authorization` header
/// is required. The token arrives as a ready argument: the api layer does not
/// know where it comes from.
class CustomFormApi extends BaseApi {
  CustomFormApi({super.dio, super.baseUrl});

  static const String _path = '/api/custom-form/';

  /// Loads the first page of the form list (only `results` are taken).
  Future<List<CustomForm>> fetchForms({required String accessToken}) async {
    try {
      final response = await dio.get<Map<String, dynamic>>(
        url(_path),
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return asMapList(response.data?['results'])
          .map(CustomForm.fromJson)
          .toList();
    } on DioException catch (e) {
      throw apiException(e, what: 'apiError.formsLoadFailed'.tr());
    }
  }

  /// Creates a form (`POST /api/custom-form/`).
  ///
  /// `name` is a `{ "value": ..., "keys": [...] }` object, as in GET;
  /// `custom_form_items` the nested list of field definitions.
  Future<CustomForm> createForm({
    required String accessToken,
    required String value,
    required List<String> keys,
    required List<CustomFormItem> items,
  }) async {
    try {
      final response = await dio.post<Map<String, dynamic>>(
        url(_path),
        data: {
          'name': {'value': value, 'keys': keys},
          'custom_form_items': [for (final item in items) item.toJson()],
        },
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
      final data = response.data;
      if (data == null) {
        throw AuthApiException('apiError.emptyResponse'.tr());
      }
      return CustomForm.fromJson(data);
    } on DioException catch (e) {
      throw apiException(e, what: 'apiError.formsLoadFailed'.tr());
    }
  }

  /// Deletes a form (`DELETE /api/custom-form/{id}/`).
  Future<void> deleteForm({
    required String accessToken,
    required int id,
  }) async {
    try {
      await dio.delete<Map<String, dynamic>>(
        '${url(_path)}$id/',
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
    } on DioException catch (e) {
      throw apiException(e, what: 'apiError.formsLoadFailed'.tr());
    }
  }
}
