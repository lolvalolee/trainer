import '../routes_interface.dart';

/// The routes of the encryption keys module.
class EncryptionKeysRoutesConfig {
  static const String route = '/';
  static const String moduleRoute = '/encryptionKeysModule/';
}

/// The encryption key list. A menu item on the dashboard leads here.
class EncryptionKeysListRoute extends RouteDestination {
  static const String scheme = '${EncryptionKeysRoutesConfig.route}list';

  @override
  String path() => '${EncryptionKeysRoutesConfig.moduleRoute}list';
}

/// The key creation screen. Opened by the "Add" button from the list.
class EncryptionKeyFormRoute extends RouteDestination {
  static const String scheme = '${EncryptionKeysRoutesConfig.route}form';

  @override
  String path() => '${EncryptionKeysRoutesConfig.moduleRoute}form';
}
