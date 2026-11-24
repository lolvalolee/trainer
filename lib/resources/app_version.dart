/// The version of this client.
///
/// The only place where it is written in code. It must match `version:` in
/// `pubspec.yaml` — there is no separate file read at runtime, because
/// `pubspec.yaml` does not exist on a device. A mismatch with the backend is
/// shown to the user as a start-up warning (see `VersionRepository`).
class AppVersion {
  AppVersion._();

  /// The frontend version without the build number (`1.0.0+1` → `1.0.0`).
  static const String current = '0.0.1';
}
