import 'package:dio/dio.dart';

import '../../domain/models/localized_value.dart';
import '../../domain/models/sub_task.dart';
import '../../utils/json.dart';
import 'api_error.dart';
import 'auth_api.dart';
import 'base_api.dart';

/// Обгортка над подзадачами: `/api/subtask/` і вкладений шлях регулярної події.
///
/// Подзадача — самостійна сущность, а приналежність до події — **звʼязок**
/// m2m, тож шляхи розділені:
/// - **створити й привʼязати** — `POST /api/regular-event/<pk>/sub-task/`
///   (власник у шляху, а не в тілі: його не можна розсогласувати з правами);
/// - **читати** — `GET /api/subtask/?regular_event=<id>`;
/// - **змінити** — `PUT /api/subtask/<pk>/`;
/// - **видалити** — `DELETE /api/subtask/<pk>/`.
///
/// Особливості ендпоінтів, перевірені на живому сервері:
/// - `POST` у вкладений шлях відповідає **200** і повертає створений обʼєкт;
/// - **`PATCH` не підтримується** (404) — редагування йде через `PUT`,
///   повною заміною полів;
/// - `title` обовʼязковий, `description` необовʼязковий; обидва —
///   шифровані (`{value, keys}`);
/// - `status` — одне з `new`, `planned`, `in_progress`, `done`, `complete`.
class SubTaskApi extends BaseApi {
  SubTaskApi({super.dio, super.baseUrl});

  /// Колекція подзадач — `GET` / `PUT` / `DELETE` за `id`.
  static const String _path = '/api/subtask/';

  /// Вкладений шлях регулярної події — створення з привʼязкою.
  static String _byRegularEventPath(int regularEventId) =>
      '/api/regular-event/$regularEventId/sub-task/';

  /// Завантажує подзадачи регулярної події [regularEventId].
  Future<List<SubTask>> fetchByRegularEvent({
    required String accessToken,
    required int regularEventId,
  }) async {
    try {
      final response = await dio.get<Map<String, dynamic>>(
        url(_path),
        queryParameters: {'regular_event': regularEventId},
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return asMapList(response.data?['results'])
          .map(SubTask.fromJson)
          .toList();
    } on DioException catch (e) {
      throw apiException(e, what: 'Не вдалося завантажити подзадачи');
    }
  }

  /// Створює подзадачу й привʼязує її до регулярної події [regularEventId].
  ///
  /// Власник іде **у шлях** (`POST /api/regular-event/<pk>/sub-task/`), а не
  /// полем тіла — так його не можна розсогласувати з правами.
  ///
  /// [title] і [description] — готові `{value, keys}` (зашифровані, якщо
  /// вибрані ключі); [description] `null` — поле не надсилаємо.
  Future<SubTask> create({
    required String accessToken,
    required int regularEventId,
    required LocalizedValue title,
    LocalizedValue? description,
    required String status,
  }) async {
    try {
      final response = await dio.post<Map<String, dynamic>>(
        url(_byRegularEventPath(regularEventId)),
        data: {
          'title': title.toJson(),
          if (description != null) 'description': description.toJson(),
          'status': status,
        },
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      final data = response.data;
      if (data == null) {
        throw const AuthApiException('Сервер не повернув подзадачу');
      }
      return SubTask.fromJson(data);
    } on DioException catch (e) {
      throw apiException(e, what: 'Не вдалося створити подзадачу');
    }
  }

  /// Оновлює подзадачу повністю (`PUT /api/subtask/<pk>/`).
  ///
  /// `PATCH` сервер не приймає, тож надсилаємо всі поля, як і при створенні.
  Future<SubTask> update({
    required String accessToken,
    required int pk,
    required LocalizedValue title,
    LocalizedValue? description,
    required String status,
  }) async {
    try {
      final response = await dio.put<Map<String, dynamic>>(
        '${url(_path)}$pk/',
        data: {
          'title': title.toJson(),
          'description': description?.toJson(),
          'status': status,
        },
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      final data = response.data;
      if (data == null) {
        throw const AuthApiException('Сервер не повернув подзадачу');
      }
      return SubTask.fromJson(data);
    } on DioException catch (e) {
      throw apiException(e, what: 'Не вдалося оновити подзадачу');
    }
  }

  /// Видаляє подзадачу (`DELETE /api/subtask/<pk>/`).
  Future<void> delete({
    required String accessToken,
    required int pk,
  }) async {
    try {
      await dio.delete<void>(
        '${url(_path)}$pk/',
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
    } on DioException catch (e) {
      throw apiException(e, what: 'Не вдалося видалити подзадачу');
    }
  }
}
