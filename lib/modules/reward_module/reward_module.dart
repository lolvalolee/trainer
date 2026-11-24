import 'package:flutter_modular/flutter_modular.dart';

import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/point_record_repository.dart';
import '../../data/repositories/reward_point_price_repository.dart';
import '../../data/repositories/reward_repository.dart';
import '../../data/services/reward_api.dart';
import '../../data/services/point_record_api.dart';
import '../../data/services/reward_point_price_api.dart';
import '../core_module.dart';
import '../point_type_module/point_type_module.dart';
import 'cubits/reward_cubit.dart';
import 'reward_routes_config.dart';
import 'screens/reward/reward_form_screen.dart';
import 'screens/reward/reward_claim_screen.dart';
import 'screens/reward/reward_price_form_screen.dart';
import 'screens/reward/reward_screen.dart';
import 'screens/reward/reward_view_screen.dart';

/// The rewards feature: its own api, repository, cubit, list, form and details.
///
/// It depends on [AuthRepository] (from [CoreModule]) for the `access` token and
/// on [PointTypeModule] for the point type list in the price form.
class RewardModule extends Module {
  @override
  List<Module> get imports => [CoreModule(), PointTypeModule()];

  @override
  void binds(i) {
    i.addLazySingleton(RewardApi.new);
    i.addLazySingleton(
      () => RewardRepository(
        api: i<RewardApi>(),
        auth: i<AuthRepository>(),
      ),
    );
    i.addLazySingleton(
      () => RewardCubit(repository: i<RewardRepository>()),
    );
    // Reward prices: the repository is shared, while the cubit is created by a
    // screen for a specific reward (it is passed the reward id).
    i.addLazySingleton(RewardPointPriceApi.new);
    i.addLazySingleton(
      () => RewardPointPriceRepository(
        api: i<RewardPointPriceApi>(),
        auth: i<AuthRepository>(),
      ),
    );
    // A points movement is what claiming a reward is
    // (`POST /api/point-record/`).
    i.addLazySingleton(PointRecordApi.new);
    i.addLazySingleton(
      () => PointRecordRepository(
        api: i<PointRecordApi>(),
        auth: i<AuthRepository>(),
      ),
    );
  }

  @override
  void routes(r) {
    r.child(
      RewardListRoute.scheme,
      child: (_) => const RewardScreen(),
    );
    // Creating — no id in the path.
    r.child(
      RewardFormRoute.createScheme,
      child: (_) => const RewardFormScreen(),
    );
    // Editing — the id arrives as a path parameter (a string).
    r.child(
      RewardFormRoute.editScheme,
      child: (_) => RewardFormScreen(
        rewardId: int.parse(Modular.args.params['id'] as String),
      ),
    );
    // Details — the id is in the path too.
    r.child(
      RewardViewRoute.scheme,
      child: (_) => RewardViewScreen(
        rewardId: int.parse(Modular.args.params['id'] as String),
      ),
    );
    // The price form: creating without an id, editing with the id as a path
    // parameter.
    //
    // The source screen passes the price cubit and the price itself through
    // `arguments` (as an event is passed to the regular event form): the cubit
    // lives on the reward screen, and only it knows which reward is meant.
    r.child(
      RewardPriceFormRoute.createScheme,
      child: (_) {
        final arg = Modular.args.data as RewardPriceFormArgs;
        return RewardPriceFormScreen(pricesCubit: arg.pricesCubit);
      },
    );
    // Claiming: a form with a single field — the amount. The arguments are the
    // same as for the price form (cubit + price), because the write-off is made
    // at a specific price.
    r.child(
      RewardClaimRoute.scheme,
      child: (_) {
        final arg = Modular.args.data as RewardPriceFormArgs;
        return RewardClaimScreen(
          pricesCubit: arg.pricesCubit,
          price: arg.price!,
        );
      },
    );
    r.child(
      RewardPriceFormRoute.editScheme,
      child: (_) {
        final arg = Modular.args.data as RewardPriceFormArgs;
        return RewardPriceFormScreen(
          pricesCubit: arg.pricesCubit,
          priceId: int.parse(Modular.args.params['id'] as String),
          price: arg.price,
        );
      },
    );
  }
}
