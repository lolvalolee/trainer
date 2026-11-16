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

/// Фіча «нагороди»: свій api, репозиторій, кубіт, список, форма й перегляд.
///
/// Залежить від [AuthRepository] (з [CoreModule]) — щоб брати `access`-токен,
/// і від [PointTypeModule] — заради списку типів нагороди у формі ціни.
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
    // Ціни нагород: репозиторій спільний, кубіт створює екран під конкретну
    // нагороду (їй передається `rewardId`).
    i.addLazySingleton(RewardPointPriceApi.new);
    i.addLazySingleton(
      () => RewardPointPriceRepository(
        api: i<RewardPointPriceApi>(),
        auth: i<AuthRepository>(),
      ),
    );
    // Рухи балів — це погашення нагороди (`POST /api/point-record/`).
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
    // Створення — без id у шляху.
    r.child(
      RewardFormRoute.createScheme,
      child: (_) => const RewardFormScreen(),
    );
    // Редагування — id приходить параметром шляху (рядком).
    r.child(
      RewardFormRoute.editScheme,
      child: (_) => RewardFormScreen(
        rewardId: int.parse(Modular.args.params['id'] as String),
      ),
    );
    // Перегляд — теж id у шляху.
    r.child(
      RewardViewRoute.scheme,
      child: (_) => RewardViewScreen(
        rewardId: int.parse(Modular.args.params['id'] as String),
      ),
    );
    // Форма ціни: створення без id, редагування — id параметром шляху.
    //
    // Кубіт цін і саму ціну екран-джерело передає `arguments` (як подія в
    // форму регулярної події): кубіт живе на екрані нагороди, і тільки він
    // знає, про яку нагороду йдеться.
    r.child(
      RewardPriceFormRoute.createScheme,
      child: (_) {
        final arg = Modular.args.data as RewardPriceFormArgs;
        return RewardPriceFormScreen(pricesCubit: arg.pricesCubit);
      },
    );
    // Погашення: форма з одним полем — сумою. Аргументи ті самі, що й у
    // форми ціни (кубіт + ціна), бо списуємо за конкретною ціною.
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
