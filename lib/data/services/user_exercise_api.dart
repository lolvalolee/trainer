import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';

import '../../domain/models/user_exercise.dart';
import '../../utils/json.dart';
import 'api_error.dart';
import 'auth_api.dart';
import 'base_api.dart';

/// Обгортка над `GET /api/user-exercise/`.
///
/// Ендпоінт захищений — потрібен `access`-токен у заголовку `Authorization`.
/// Токен приходить готовим аргументом: api-шар не знає, звідки він береться,
/// і не лізе у сховище. Це дозволяє тестувати його з будь-яким токеном.
class UserExerciseApi extends BaseApi {
  UserExerciseApi({super.dio, super.baseUrl});

  static const String _path = '/api/user-exercise/';

  /// Завантажує першу сторінку списку вправ.
  ///
  /// Пагінацію поки не проходимо: беремо лише `results` першої сторінки.
  /// Кидає [AuthApiException] при будь-якій невдачі, щоб кубіт мав один тип
  /// помилки для показу.
  Future<List<UserExercise>> fetchExercises({
    required String accessToken,
  }) async {
    try {
      final response = await dio.get<Map<String, dynamic>>(
        url(_path),
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return asMapList(response.data?['results'])
          .map(UserExercise.fromJson)
          .toList();
    } on DioException catch (e) {
      throw apiException(e, what: 'apiError.exercisesLoadFailed'.tr());
    }
  }

  /// Створює вправу (`POST /api/user-exercise/`).
  ///
  /// `name` — обʼєкт `{ "value": ..., "keys": [...] }`, як і віддає в GET:
  /// `value` — текст назви (за потреби вже зашифрований), `keys` — назви
  /// ключів шифрування. `extra_data` — довільний словник `{ name: value }`.
  Future<UserExercise> createExercise({
    required String accessToken,
    required String value,
    required List<String> keys,
    required Map<String, dynamic> extraData,
  }) async {
    try {
      final response = await dio.post<Map<String, dynamic>>(
        url(_path),
        data: {
          'name': {'value': value, 'keys': keys},
          'extra_data': extraData,
        },
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
      final data = response.data;
      if (data == null) {
        throw AuthApiException('apiError.emptyResponse'.tr());
      }
      return UserExercise.fromJson(data);
    } on DioException catch (e) {
      throw apiException(e, what: 'apiError.exercisesLoadFailed'.tr());
    }
  }

  /// Оновлює вправу (`PUT /api/user-exercise/{id}/`).
  ///
  /// Той самий формат `name`, що й при створенні. `extra_data` шлемо порожнім.
  /// `PUT` — полная замена, поэтому `name` уходит всегда:
  /// - [clearName] — `"name": null`;
  /// - [value] задано — новый `{value, keys}`;
  /// - ни то, ни другое — текущее имя **без изменений** (передаёт [keepName]).
  ///
  /// Отправлять «не трогали» как «не слать поле» здесь нельзя: `PUT` без
  /// `name` обнулит его. `keepName` — `{value, keys}` как есть с сервера,
  /// собрать его заново на клиенте невозможно (шифрование потеряет ключи).
  Future<void> updateExercise({
    required String accessToken,
    required int id,
    String? value,
    List<String>? keys,
    bool clearName = false,
    Map<String, dynamic>? keepName,
    required Map<String, dynamic> extraData,
  }) async {
    try {
      await dio.put<Map<String, dynamic>>(
        '${url(_path)}$id/',
        data: {
          if (clearName)
            'name': null
          else if (value != null)
            'name': {'value': value, 'keys': keys ?? const <String>[]}
          else
            'name': keepName,
          'extra_data': extraData,
        },
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
    } on DioException catch (e) {
      throw apiException(e, what: 'apiError.exercisesLoadFailed'.tr());
    }
  }

  /// Видаляє вправу (`DELETE /api/user-exercise/{id}/`).
  Future<void> deleteExercise({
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
      throw apiException(e, what: 'apiError.exercisesLoadFailed'.tr());
    }
  }

}
