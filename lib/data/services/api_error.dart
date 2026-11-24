import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';

import 'auth_api.dart';

/// The one place where a `DioException` turns into text for the user.
///
/// Every `*_api.dart` used to carry its own copy of `_messageFor` — 18 of
/// them, with the same logic and only a different "tail". Now each api passes
/// just the phrase for the case when the server did not explain anything:
///
/// ```dart
/// } on DioException catch (e) {
///   throw apiException(e, what: 'apiError.loadFailed');
/// }
/// ```
///
/// Priority:
/// 1. the server's `detail` — its own wording is shown;
/// 2. a timeout / no connection — generic phrases (the same app-wide);
/// 3. [what] — "what failed", localised by the cubit before it is shown.
///
/// [what] is a translation **key** (`apiError.loadFailed`): this layer has no
/// `BuildContext` and cannot translate. What reaches the user goes through
/// `tr()` in the cubit before the message is stored — `translateWhat`.
String apiErrorMessage(DioException e, {required String what}) {
  final data = e.response?.data;
  if (data is Map && data['detail'] is String) {
    return data['detail'] as String;
  }

  // The server returned an error but without `detail` (a 400 with form fields,
  // for example) — that is not our phrase, and it must not be faked.
  if (e.response != null) {
    return 'apiError.serverError'.tr(
      args: ['${e.response?.statusCode ?? '?'}'],
    );
  }

  switch (e.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.sendTimeout:
      return 'apiError.serverUnavailable'.tr();
    case DioExceptionType.connectionError:
      return 'apiError.connectionFailed'.tr();
    default:
      return what;
  }
}

/// Builds an `AuthApiException` from a `DioException`: the text is
/// [apiErrorMessage], plus the **HTTP status**.
///
/// The status is needed to tell "the token has expired" (401/403 — signing in
/// helps) from other errors (400/500 — signing in will not). That is why the
/// api's `catch` writes one line rather than two.
///
/// ```dart
/// } on DioException catch (e) {
///   throw apiException(e, what: 'apiError.loadFailed');
/// }
/// ```
AuthApiException apiException(DioException e, {required String what}) =>
    AuthApiException(
      apiErrorMessage(e, what: what),
      statusCode: e.response?.statusCode,
    );

/// Turns the [what] keys of this layer into text.
///
/// [what] arrives as a key (`apiError.loadFailed`) because this layer cannot
/// translate. The same key is translated once, here, and from then on the
/// message is a plain string that the cubits keep and the screens show — like
/// the server's own `detail`, which comes back as it is.
String translateWhat(String what) => what.tr();
