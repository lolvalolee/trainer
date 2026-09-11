import 'package:flutter/foundation.dart';

/// Друкує лише у debug-збірці. Release вирізає виклик повністю.
void printDebugMode(Object? object) {
  if (kDebugMode) print(object);
}
