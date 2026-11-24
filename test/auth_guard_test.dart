import 'package:dio/dio.dart';
import 'package:flutter_starter/data/services/auth_guard.dart';
import 'package:flutter_starter/data/services/base_api.dart';
import 'package:flutter_starter/data/services/version_api.dart';
import 'package:flutter_test/flutter_test.dart';

/// A 401 response must reach [AuthGuard] — the whole switch to the "session
/// expired" screen rests on it.
///
/// The test matters precisely because it pins the **error handler branch**:
/// with the default Dio settings (`validateStatus` passes 2xx only) a 401 turns
/// into `DioException.badResponse`, and a handler in `onResponse` alone never
/// fires. A token rejection used to go unnoticed altogether.
void main() {
  /// The signals of "token rejected"; empty means none arrived.
  late List<String> signals;

  setUp(() => signals = []);
  tearDown(() => signals = []);

  /// `BaseApi` is abstract, so a concrete subclass is needed for the test.
  Dio dioWithStatus(int statusCode) {
    final dio = Dio();
    dio.httpClientAdapter = _FakeAdapter(statusCode);
    final api = _TestApi(dio: dio, baseUrl: 'http://test.local');
    return api.dio;
  }

  test('a 401 response is a signal of lost access', () async {
    final sub = AuthGuard.expiredChanges.listen(signals.add);
    addTearDown(sub.cancel);

    await expectLater(
      dioWithStatus(401).get<void>('/api/anything/'),
      throwsA(isA<DioException>()),
    );
    // The interceptor emits synchronously, but the subscription is async.
    await Future<void>.delayed(Duration.zero);

    expect(
      signals,
      isNotEmpty,
      reason: 'a 401 must raise the AuthGuard signal',
    );
  });

  test('a 403 is not lost access (only 401 is, for now)', () async {
    final sub = AuthGuard.expiredChanges.listen(signals.add);
    addTearDown(sub.cancel);

    await expectLater(
      dioWithStatus(403).get<void>('/api/anything/'),
      throwsA(isA<DioException>()),
    );
    await Future<void>.delayed(Duration.zero);

    expect(signals, isEmpty, reason: '403 is not in expiredCodes yet');
  });

  test('a 500 is not lost access', () async {
    final sub = AuthGuard.expiredChanges.listen(signals.add);
    addTearDown(sub.cancel);

    await expectLater(
      dioWithStatus(500).get<void>('/api/anything/'),
      throwsA(isA<DioException>()),
    );
    await Future<void>.delayed(Duration.zero);

    expect(signals, isEmpty);
  });

  test('a successful response raises no signal', () async {
    final sub = AuthGuard.expiredChanges.listen(signals.add);
    addTearDown(sub.cancel);

    await dioWithStatus(200).get<void>('/api/anything/');
    await Future<void>.delayed(Duration.zero);

    expect(signals, isEmpty);
  });

  test('a 401 from /api/version/ does not touch the session', () async {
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
      reason: 'the version needs no authorisation — its 401 is no signal',
    );
  });
}

/// A concrete [BaseApi] subclass — the base itself is abstract.
class _TestApi extends BaseApi {
  _TestApi({required super.dio, required super.baseUrl});
}

/// An adapter that returns a given status code without the network.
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
