import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/repositories/point_record_repository.dart';
import '../../../data/repositories/reward_point_price_repository.dart';
import '../../../data/services/auth_api.dart';
import '../../../domain/models/reward_point_price.dart';

part 'reward_point_price_state.dart';

/// Ціни **однієї** нагороди (`GET /api/reward-point-price/?reward=<id>`).
///
/// Кубіт привʼязаний до конкретної нагороди: список вантажимо фільтром, а не
/// тягнемо всі ціни застосунку. Живе разом з екраном перегляду нагороди.
class RewardPointPriceCubit extends Cubit<RewardPointPriceState> {
  RewardPointPriceCubit({
    required RewardPointPriceRepository repository,
    required PointRecordRepository records,
    required this.rewardId,
  })  : _repository = repository,
        _records = records,
        super(const RewardPointPriceLoading());

  final RewardPointPriceRepository _repository;
  final PointRecordRepository _records;

  /// Нагорода, ціни якої показуємо.
  final int rewardId;

  Future<void> load() async {
    if (state is! RewardPointPriceReady) emit(const RewardPointPriceLoading());
    await _reload();
  }

  /// Текст останньої невдалої дії. Екран забирає його **один раз**.
  String? takeError() {
    final current = state;
    if (current is! RewardPointPriceReady || current.error == null) return null;
    final error = current.error;
    emit(current.withError(null));
    return error;
  }

  void _rememberError(String message) {
    if (isClosed) return;
    final current = state;
    if (current is RewardPointPriceReady) emit(current.withError(message));
  }

  RewardPointPrice? findById(int id) {
    final current = state;
    if (current is! RewardPointPriceReady) return null;
    for (final item in current.prices) {
      if (item.id == id) return item;
    }
    return null;
  }

  /// Створює ([pk] == `null`) або оновлює ціну. `false`, якщо сервер відмовив.
  Future<bool> save({
    int? pk,
    required int pointTypeId,
    required double price,
    Map<String, dynamic> extraData = const {},
  }) async {
    try {
      if (pk == null) {
        await _repository.create(
          rewardId: rewardId,
          pointTypeId: pointTypeId,
          price: price,
          extraData: extraData,
        );
      } else {
        await _repository.update(
          pk,
          rewardId: rewardId,
          pointTypeId: pointTypeId,
          price: price,
          extraData: extraData,
        );
      }
    } on AuthApiException catch (e) {
      _rememberError(e.message);
      return false;
    } on StateError catch (e) {
      _rememberError(e.message);
      return false;
    }
    if (isClosed) return true;
    await _reload();
    return true;
  }

  /// Списує [record] балів типу [pointTypeId] (`POST /api/point-record/`).
  ///
  /// Це й є погашення награди: окремого ендпоінту немає, рух балів — і є
  /// покупка. `false`, якщо сервер відмовив.
  Future<bool> claim({
    required int pointTypeId,
    required double record,
  }) async {
    try {
      await _records.create(pointTypeId: pointTypeId, record: record);
    } on AuthApiException catch (e) {
      _rememberError(e.message);
      return false;
    } on StateError catch (e) {
      _rememberError(e.message);
      return false;
    }
    return true;
  }

  /// Видаляє ціну [id]. `false`, якщо сервер відмовив.
  Future<bool> delete(int id) async {
    try {
      await _repository.delete(id);
    } on AuthApiException catch (e) {
      _rememberError(e.message);
      return false;
    } on StateError catch (e) {
      _rememberError(e.message);
      return false;
    }
    if (isClosed) return true;
    final current = state;
    if (current is RewardPointPriceReady) {
      emit(
        RewardPointPriceReady([
          for (final item in current.prices)
            if (item.id != id) item,
        ]),
      );
    }
    return true;
  }

  Future<void> _reload() async {
    try {
      final prices = await _repository.fetchForReward(rewardId);
      if (!isClosed) emit(RewardPointPriceReady(prices));
    } on AuthApiException catch (e) {
      if (!isClosed) {
        emit(RewardPointPriceFailed(e.message, isAuthProblem: e.isAuthProblem));
      }
    } on StateError catch (e) {
      // `tokenOrThrow` кидає `StateError`, коли токена немає — теж про доступ.
      if (!isClosed) {
        emit(RewardPointPriceFailed(e.message, isAuthProblem: true));
      }
    }
  }
}
