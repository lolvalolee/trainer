import '../routes_interface.dart';

/// Маршрути модуля ключів шифрування.
class EncryptionKeysRoutesConfig {
  static const String route = '/';
  static const String moduleRoute = '/encryptionKeysModule/';
}

/// Список ключів шифрування. Сюди веде пункт меню на dashboard.
class EncryptionKeysListRoute extends RouteDestination {
  static const String scheme = '${EncryptionKeysRoutesConfig.route}list';

  @override
  String path() => '${EncryptionKeysRoutesConfig.moduleRoute}list';
}

/// Екран створення ключа. Відкривається кнопкою «Додати» зі списку.
class EncryptionKeyFormRoute extends RouteDestination {
  static const String scheme = '${EncryptionKeysRoutesConfig.route}form';

  @override
  String path() => '${EncryptionKeysRoutesConfig.moduleRoute}form';
}
