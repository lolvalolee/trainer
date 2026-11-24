import 'package:flutter/foundation.dart';

/// Prints in a debug build only. A release build cuts the call out entirely.
void printDebugMode(Object? object) {
  if (kDebugMode) print(object);
}
