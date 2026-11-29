import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/features/auth/data/auth_providers.dart';
import 'package:fornea/features/loyalty/data/loyalty_repository.dart';
import 'package:fornea/features/loyalty/domain/loyalty_account.dart';
import 'package:fornea/features/orders/data/orders_repository.dart';
import 'package:fornea/features/orders/domain/order_summary.dart';

/// ¿Hay sesión iniciada? Sin ella, Perfil y Pedidos invitan a iniciarla.
final hasAccountProvider = Provider<bool>(
  (ref) => ref.watch(currentUserIdProvider) != null,
);

/// Datos reales del cliente con sesión. Sin sesión no se pide nada (valen `null`). Se recargan
/// al cambiar de usuario y con «deslizar para recargar».

final loyaltyAccountProvider = FutureProvider<LoyaltyAccount?>((ref) async {
  if (ref.watch(currentUserIdProvider) == null) return null;
  return ref.watch(loyaltyRepositoryProvider).fetchAccount();
});

final recentTransactionsProvider = FutureProvider<List<LoyaltyTransaction>>((
  ref,
) async {
  if (ref.watch(currentUserIdProvider) == null) return const [];
  return ref.watch(loyaltyRepositoryProvider).fetchRecentTransactions();
});

final myOrdersProvider =
    FutureProvider<({List<OrderSummary> orders, int total})?>((ref) async {
      if (ref.watch(currentUserIdProvider) == null) return null;
      return ref.watch(ordersRepositoryProvider).fetchMyOrders();
    });
