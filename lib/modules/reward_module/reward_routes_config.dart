import '../../domain/models/reward_point_price.dart';
import '../routes_interface.dart';

/// Маршрути модуля нагород.
class RewardRoutesConfig {
  static const String route = '/';
  static const String moduleRoute = '/rewardModule/';
}

/// Список нагород. Сюди веде пункт «Награды → Список».
class RewardListRoute extends RouteDestination {
  static const String scheme = '${RewardRoutesConfig.route}list';

  @override
  String path() => '${RewardRoutesConfig.moduleRoute}list';
}

/// Екран форми нагороди — спільний для створення й редагування.
///
/// Без [rewardId] — створення; з ним — редагування (екран дістає нагороду зі
/// стану кубіта за id). Як і у вправах, id їде **параметром шляху**.
class RewardFormRoute extends RouteDestination {
  RewardFormRoute({this.rewardId});

  final int? rewardId;

  static const String createScheme = '${RewardRoutesConfig.route}form';
  static const String editScheme = '${RewardRoutesConfig.route}form/:id';

  @override
  String path() => rewardId == null
      ? '${RewardRoutesConfig.moduleRoute}form'
      : '${RewardRoutesConfig.moduleRoute}form/$rewardId';
}

/// Екран перегляду нагороди. Відкривається кліком по назві у списку.
///
/// Поки показує лише назву — усе інше додаватиметься, коли зʼявиться.
class RewardViewRoute extends RouteDestination {
  RewardViewRoute({required this.rewardId});

  final int rewardId;

  static const String scheme = '${RewardRoutesConfig.route}view/:id';

  @override
  String path() => '${RewardRoutesConfig.moduleRoute}view/$rewardId';
}

/// Форма ціни нагороди — спільна для створення й редагування.
///
/// Живе в межах нагороди, бо ціна не існує сама по собі. [priceId] їде
/// **параметром шляху**, а сама ціна — `arguments` (так само, як подія
/// їде в [RegularEventFormScreen]). `pricesCubit` передає екран перегляду
/// нагороди.
class RewardPriceFormRoute extends RouteDestination {
  RewardPriceFormRoute({required this.rewardId, this.price});

  final int rewardId;
  final RewardPointPrice? price;

  static const String createScheme = '${RewardRoutesConfig.route}price/form';
  static const String editScheme =
      '${RewardRoutesConfig.route}price/form/:id';

  @override
  String path() => price == null
      ? '${RewardRoutesConfig.moduleRoute}price/form'
      : '${RewardRoutesConfig.moduleRoute}price/form/${price!.id}';
}

/// Погашення награди за конкретною ціною (`POST /api/point-record/`).
///
/// Живе в межах нагороди: списуємо за [price] (тип нагороди + сума), а кубіт
/// цін приходить через `arguments` — щоб після погашення оновився той самий
/// список.
class RewardClaimRoute extends RouteDestination {
  RewardClaimRoute({required this.rewardId, required this.price});

  final int rewardId;
  final RewardPointPrice price;

  static const String scheme = '${RewardRoutesConfig.route}claim/:id';

  @override
  String path() =>
      '${RewardRoutesConfig.moduleRoute}claim/${price.id}';
}
