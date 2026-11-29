import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/features/auth/data/auth_providers.dart';
import 'package:fornea/features/loyalty/domain/loyalty_account.dart';
import 'package:fornea/features/orders/domain/order_summary.dart';
import 'package:fornea/features/profile/data/account_source.dart';
import 'package:fornea/features/profile/domain/profile.dart';

/// ¿Hay sesión iniciada? Sin ella, Perfil y Pedidos invitan a iniciarla.
final hasAccountProvider = Provider<bool>(
  (ref) => ref.watch(authSessionProvider).value != null,
);

/// Datos básicos del cliente tomados de la sesión de Supabase (nombre del registro, correo y
/// fecha de alta). Son reales; en la tarea 5.3 se completan con el perfil del backend (`/me`).
final sessionProfileProvider = Provider<Profile?>((ref) {
  final user = ref.watch(authSessionProvider).value?.user;
  if (user == null) return null;

  final email = user.email ?? '';
  final fullName = switch (user.userMetadata?['full_name']) {
    final String name when name.trim().isNotEmpty => name.trim(),
    _ => email,
  };
  return Profile(
    email: email,
    fullName: fullName,
    username: null,
    createdAt: DateTime.tryParse(user.createdAt) ?? DateTime.now(),
  );
});

/// Los puntos y pedidos son de ejemplo: se muestra el aviso «DATOS DE EJEMPLO».
final isSampleAccountProvider = Provider<bool>(
  (ref) => ref.watch(accountSourceProvider)?.isSample ?? false,
);

final profileProvider = FutureProvider<Profile?>((ref) async {
  final source = ref.watch(accountSourceProvider);
  return source?.fetchProfile();
});

final loyaltyAccountProvider = FutureProvider<LoyaltyAccount?>((ref) async {
  final source = ref.watch(accountSourceProvider);
  return source?.fetchLoyaltyAccount();
});

final recentTransactionsProvider = FutureProvider<List<LoyaltyTransaction>>((
  ref,
) async {
  final source = ref.watch(accountSourceProvider);
  return source == null ? const [] : source.fetchRecentTransactions();
});

final myOrdersProvider = FutureProvider<List<OrderSummary>>((ref) async {
  final source = ref.watch(accountSourceProvider);
  return source == null ? const [] : source.fetchOrders();
});
