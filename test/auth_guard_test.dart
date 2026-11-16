import 'package:dio/dio.dart';
import 'package:flutter_starter/data/services/auth_guard.dart';
import 'package:flutter_starter/data/services/base_api.dart';
import 'package:flutter_starter/data/services/version_api.dart';
import 'package:flutter_test/flutter_test.dart';

/// Ответ 401 обязан доходить до [AuthGuard] — на нём держится весь переход
/// на экран «сессия истекла».
///
/// Тест важен именно тем, что ловит **ветку обработчика**: Dio по умолчанию
/// (`validateStatus` пропускает только 2xx) превращает 401 в
/// `DioException.badResponse`, и перехват только в `onResponse` не срабатывает.
/// Такой отказ по токену раньше не ловился вообще.
void main() {
  /// Код последнего сигнала «токен не принят», `null` — сигнала не было.
  late List<String> signals;

  setUp(() => signals = []);
  tearDown(() => signals = []);

  /// `BaseApi` — абстрактный, для теста нужен конкретный наследник.
  Dio dioWithStatus(int statusCode) {
    final dio = Dio();
    dio.httpClientAdapter = _FakeAdapter(statusCode);
    final api = _TestApi(dio: dio, baseUrl: 'http://test.local');
    return api.dio;
  }

  test('401 в ответе — сигнал о потери доступа', () async {
    final sub = AuthGuard.expiredChanges.listen(signals.add);
    addTearDown(sub.cancel);

    await expectLater(
      dioWithStatus(401).get<void>('/api/anything/'),
      throwsA(isA<DioException>()),
    );
    // Сигнал приходит синхронно в перехватчике, но подписка асинхронна.
    await Future<void>.delayed(Duration.zero);

    expect(
      signals,
      isNotEmpty,
      reason: '401 должен поднимать сигнал AuthGuard',
    );
  });

  test('403 не считается потерей доступа (сейчас только 401)', () async {
    final sub = AuthGuard.expiredChanges.listen(signals.add);
    addTearDown(sub.cancel);

    await expectLater(
      dioWithStatus(403).get<void>('/api/anything/'),
      throwsA(isA<DioException>()),
    );
    await Future<void>.delayed(Duration.zero);

    expect(signals, isEmpty, reason: '403 в expiredCodes пока не входит');
  });

  test('500 не считается потерей доступа', () async {
    final sub = AuthGuard.expiredChanges.listen(signals.add);
    addTearDown(sub.cancel);

    await expectLater(
      dioWithStatus(500).get<void>('/api/anything/'),
      throwsA(isA<DioException>()),
    );
    await Future<void>.delayed(Duration.zero);

    expect(signals, isEmpty);
  });

  test('успешный ответ сигнала не даёт', () async {
    final sub = AuthGuard.expiredChanges.listen(signals.add);
    addTearDown(sub.cancel);

    await dioWithStatus(200).get<void>('/api/anything/');
    await Future<void>.delayed(Duration.zero);

    expect(signals, isEmpty);
  });

  test('401 от /api/version/ не трогает сессию', () async {
    final sub = AuthGuard.expiredChanges.listen(signals.add);
    addTearDown(sub.cancel);

    final dio = Dio()..httpClientAdapter = _FakeAdapter(401);
    final api = VersionApi(dio: dio, baseUrl: 'http://test.local');

    await expectLater(
      api.fetchVersion(),
      throwsA(isA<VersionApiException>()),
    );
    await Future<void>.delayed(Duration.zero);

    expect(
      signals,
      isEmpty,
      reason: 'версия не требует авторизации — 401 от неё не сигнал',
    );
  });
}

/// Конкретный наследник [BaseApi] — сам по себе он абстрактный.
class _TestApi extends BaseApi {
  _TestApi({required super.dio, required super.baseUrl});
}

/// Адаптер, отдающий заданный код без сети.
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.statusCode);

  final int statusCode;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async =>
      ResponseBody.fromString(
        '{}',
        statusCode,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );

  @override
  void close({bool force = false}) {}
}
