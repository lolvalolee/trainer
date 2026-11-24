import '../../domain/models/reward_point_price.dart';
import '../routes_interface.dart';

/// The routes of the reward module.
class RewardRoutesConfig {
  static const String route = '/';
  static const String moduleRoute = '/rewardModule/';
}

/// The reward list. The "rewards → list" menu item leads here.
class RewardListRoute extends RouteDestination {
  static const String scheme = '${RewardRoutesConfig.route}list';

  @override
  String path() => '${RewardRoutesConfig.moduleRoute}list';
}

/// The reward form screen — shared by creating and editing.
///
/// Without [rewardId] it creates; with it it edits (the screen finds the reward
/// in the cubit state by id). As for exercises, the id travels as a **path
/// parameter**.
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

/// The reward details screen. Opened by a tap on the name in the list.
///
/// For now it shows the name and the price tab; everything else is added as it
/// appears.
class RewardViewRoute extends RouteDestination {
  RewardViewRoute({required this.rewardId});

  final int rewardId;

  static const String scheme = '${RewardRoutesConfig.route}view/:id';

  @override
  String path() => '${RewardRoutesConfig.moduleRoute}view/$rewardId';
}

/// The reward price form — shared by creating and editing.
///
/// It lives inside a reward, because a price does not exist on its own. The
/// price id travels as a **path parameter**, while the price itself goes through
/// `arguments`. The `pricesCubit` is supplied by the reward details screen.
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

/// Claiming a reward at a specific price (`POST /api/point-record/`).
///
/// It lives inside a reward: the write-off is made at [price] (point type plus
/// amount), and the price cubit comes through `arguments`, so the very same list
/// refreshes after the claim.
class RewardClaimRoute extends RouteDestination {
  RewardClaimRoute({required this.rewardId, required this.price});

  final int rewardId;
  final RewardPointPrice price;

  static const String scheme = '${RewardRoutesConfig.route}claim/:id';

  @override
  String path() =>
      '${RewardRoutesConfig.moduleRoute}claim/${price.id}';
}
