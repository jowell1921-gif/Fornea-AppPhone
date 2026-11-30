import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/network/paged_list.dart';
import 'package:fornea/features/loyalty/data/loyalty_repository.dart';
import 'package:fornea/features/loyalty/domain/loyalty_account.dart';
import 'package:fornea/features/loyalty/domain/redemption.dart';

/// Todos los movimientos de puntos, página a página.
final pointsHistoryProvider =
    AsyncNotifierProvider<PointsHistory, PagedList<LoyaltyTransaction>>(
      PointsHistory.new,
    );

class PointsHistory extends PagedListController<LoyaltyTransaction> {
  @override
  Future<({List<LoyaltyTransaction> items, int total})> fetchPage(int page) =>
      ref
          .read(loyaltyRepositoryProvider)
          .fetchTransactionsPage(page, pageSize: PagedListController.pageSize);
}

/// Todas las recompensas canjeadas, también las usadas y caducadas.
final redemptionsHistoryProvider =
    AsyncNotifierProvider<RedemptionsHistory, PagedList<Redemption>>(
      RedemptionsHistory.new,
    );

class RedemptionsHistory extends PagedListController<Redemption> {
  @override
  Future<({List<Redemption> items, int total})> fetchPage(int page) => ref
      .read(loyaltyRepositoryProvider)
      .fetchRedemptionsPage(page, pageSize: PagedListController.pageSize);
}
