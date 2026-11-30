import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/navigation/app_routes.dart';
import 'package:fornea/core/theme/app_colors.dart';
import 'package:fornea/core/theme/app_spacing.dart';
import 'package:fornea/features/profile/presentation/account_providers.dart';
import 'package:fornea/features/store/presentation/store_providers.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Si el cliente tiene un pedido sin terminar, su estado y acceso a seguirlo. Usa los últimos
/// pedidos que ya se cargan para el Perfil; sin sesión o sin pedidos en curso no se muestra.
class ActiveOrderCard extends ConsumerWidget {
  const ActiveOrderCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(myOrdersProvider).value?.orders ?? const [];
    final active = orders
        .where((order) => !order.status.isFinished)
        .firstOrNull;
    if (active == null) return const SizedBox.shrink();
    final theme = Theme.of(context);

    return Card(
      margin: EdgeInsets.zero,
      color: AppColors.gold,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(AppRoutes.order(active.id)),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              const Icon(Icons.local_pizza_outlined, color: AppColors.charcoal),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tu pedido nº ${active.orderNumber}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: AppColors.charcoal,
                      ),
                    ),
                    Text(
                      '${active.status.label} · Toca para ver el seguimiento',
                      style: const TextStyle(color: AppColors.charcoal),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.charcoal),
            ],
          ),
        ),
      ),
    );
  }
}

/// Si el local está abierto, cerrado o en pausa, y acceso a «El local» (horario y reparto).
class StoreStatusCard extends ConsumerWidget {
  const StoreStatusCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(storeSettingsProvider).value;
    // Mientras carga o si falla, no se muestra (Inicio no depende de ello).
    if (store == null) return const SizedBox.shrink();
    final open = store.open && !store.ordersPaused;
    final status = store.ordersPaused
        ? (store.pausedMessage ?? 'Ahora mismo no estamos aceptando pedidos.')
        : open
        ? 'Abierto ahora · Recogida en unos ${store.prepTimeMinutes} min'
        : 'Cerrado ahora · Puedes programar tu pedido';

    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        leading: Icon(
          Icons.circle,
          size: 14,
          color: open ? AppColors.success : AppColors.gold,
        ),
        title: Text(store.name),
        subtitle: Text(status),
        trailing: const Text('Horario'),
        onTap: () => context.push(AppRoutes.store),
      ),
    );
  }
}
