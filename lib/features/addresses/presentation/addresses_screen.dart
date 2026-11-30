import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/navigation/app_routes.dart';
import 'package:fornea/core/network/error_messages.dart';
import 'package:fornea/core/theme/app_spacing.dart';
import 'package:fornea/core/widgets/empty_state.dart';
import 'package:fornea/core/widgets/error_view.dart';
import 'package:fornea/core/widgets/info_tag.dart';
import 'package:fornea/core/widgets/loading_view.dart';
import 'package:fornea/features/addresses/domain/address.dart';
import 'package:fornea/features/addresses/presentation/addresses_controller.dart';
import 'package:fornea/features/store/presentation/store_providers.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// «Mis direcciones»: las direcciones de entrega guardadas en la cuenta (las mismas que en la
/// web), con editar, elegir la predeterminada y eliminar.
class AddressesScreen extends ConsumerWidget {
  const AddressesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final addresses = ref.watch(addressesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Mis direcciones')),
      floatingActionButton: addresses.hasValue
          ? FloatingActionButton.extended(
              onPressed: () => context.push(AppRoutes.newAddress),
              icon: const Icon(Icons.add),
              label: const Text('Añadir'),
            )
          : null,
      body: switch (addresses) {
        AsyncData(value: []) => const EmptyState(
          icon: Icons.location_on_outlined,
          title: 'Sin direcciones',
          message:
              'Aún no has guardado ninguna dirección. Añade una para pedir a domicilio más '
              'rápido.',
        ),
        AsyncData(:final value) => RefreshIndicator(
          onRefresh: () => ref.refresh(addressesProvider.future),
          child: ListView.separated(
            // Espacio al final para que el botón flotante no tape la última dirección.
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.xxl * 2,
            ),
            itemCount: value.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (context, index) =>
                _AddressCard(address: value[index]),
          ),
        ),
        AsyncError(:final error) => ErrorView(
          message: loadErrorMessage(error),
          onRetry: () => ref.invalidate(addressesProvider),
        ),
        _ => const LoadingView(),
      },
    );
  }
}

class _AddressCard extends ConsumerStatefulWidget {
  const _AddressCard({required this.address});

  final Address address;

  @override
  ConsumerState<_AddressCard> createState() => _AddressCardState();
}

class _AddressCardState extends ConsumerState<_AddressCard> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action, String done) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await action();
      messenger.showSnackBar(SnackBar(content: Text(done)));
    } on Exception catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(addressErrorMessage(error))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Eliminar esta dirección?'),
        content: Text(widget.address.street),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('No'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sí, eliminar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _run(
      () => ref.read(addressesProvider.notifier).remove(widget.address.id),
      'Dirección eliminada.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final address = widget.address;
    final theme = Theme.of(context);
    // Solo un aviso: el servidor comprueba el reparto al presupuestar y al pedir.
    final outsideZone = switch (ref.watch(deliveryZonesProvider)) {
      AsyncData(:final value) => !value.any(
        (zone) => zone.covers(address.postalCode),
      ),
      _ => false,
    };

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(address.title, style: theme.textTheme.titleMedium),
                if (address.isDefault)
                  const InfoTag(label: 'Predeterminada', outlined: true),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(address.street),
            Text('${address.postalCode} ${address.city}'),
            if (outsideZone) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Fuera de la zona de reparto',
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                OutlinedButton.icon(
                  onPressed: _busy
                      ? null
                      : () => context.push(AppRoutes.editAddress(address.id)),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Editar'),
                ),
                if (!address.isDefault)
                  OutlinedButton(
                    onPressed: _busy
                        ? null
                        : () => _run(
                            () => ref
                                .read(addressesProvider.notifier)
                                .makeDefault(address.id),
                            'Dirección predeterminada cambiada.',
                          ),
                    child: const Text('Predeterminada'),
                  ),
                OutlinedButton.icon(
                  onPressed: _busy ? null : _confirmDelete,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Eliminar'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
