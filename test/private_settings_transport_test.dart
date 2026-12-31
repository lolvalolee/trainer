// The JSON literals in the test are deliberately not const: they imitate the
// objects `json.decode` returns, and it cannot produce const ones.
// ignore_for_file: prefer_const_literals_to_create_immutables
import 'package:flutter_starter/domain/models/private_settings.dart';
import 'package:flutter_starter/utils/json.dart';
import 'package:flutter_test/flutter_test.dart';

/// Checks that `notification_transport` reaches the model.
///
/// The server may send the chosen transports as a list of ids or as a list of
/// `{id, name}` objects; before this was read, both were silently dropped and
/// the multi-select opened empty.
void main() {
  test('notification_transport as a list of ids', () {
    final settings = PrivateSettings.fromJson({
      'handler_repo': 'octocat/Hello-World',
      'notification_transport': [1, 3],
    });

    expect(settings.notificationTransport, [1, 3]);
    expect(settings.handlerRepo, 'octocat/Hello-World');
  });

  test('notification_transport as a list of objects', () {
    final settings = PrivateSettings.fromJson({
      'handler_repo': '',
      'notification_transport': [
        {'id': 1, 'name': 'desktop'},
        {'id': 2, 'name': 'email'},
      ],
    });

    expect(settings.notificationTransport, [1, 2]);
  });

  test('missing notification_transport is an empty list', () {
    final settings = PrivateSettings.fromJson({'handler_repo': ''});

    expect(settings.notificationTransport, isEmpty);
  });

  test('a map from json.decode (web ImmutableMap) is read through asMap', () {
    // On web the nested maps arrive as ImmutableMap and `is Map<String, dynamic>`
    // used to return false — the ids disappeared.
    final settings = PrivateSettings.fromJson(
      asMap({
        'handler_repo': 'x/y',
        'notification_transport': asMapList([
          asMap({'id': 3, 'name': 'telegram'}),
        ]),
      })!,
    );

    expect(settings.notificationTransport, [3]);
  });
}
