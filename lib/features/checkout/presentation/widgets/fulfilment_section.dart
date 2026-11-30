import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/formatting/money.dart';
import 'package:fornea/core/navigation/app_routes.dart';
import 'package:fornea/core/network/error_messages.dart';
import 'package:fornea/core/theme/app_spacing.dart';
import 'package:fornea/features/addresses/domain/address.dart';
import 'package:fornea/features/addresses/presentation/addresses_controller.dart';
import 'package:fornea/features/checkout/domain/checkout_rules.dart';
import 'package:fornea/features/checkout/domain/quote.dart';
import 'package:fornea/features/checkout/presentation/checkout_providers.dart';
import 'package:fornea/features/checkout/presentation/widgets/checkout_step.dart';
import 'package:fornea/features/store/domain/delivery_zone.dart';
import 'package:fornea/features/store/domain/order_options.dart';
import 'package:fornea/features/store/domain/store_settings.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Paso 1: recoger en el local o a domicilio y, a domicilio, la dirección.
class FulfilmentSection extends ConsumerWidget {
  const FulfilmentSection({
    required this.store,
    required this.type,
    required this.address,
    required this.zones,
    required this.quote,
    super.key,
  });

  final StoreSettings store;
  final OrderType type;
  final Address? address;
  final List<DeliveryZone>? zones;
  final Quote? quote;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.read(checkoutDraftProvider.notifier);

    return CheckoutStep(
      number: 1,
      title: '¿Cómo lo quieres?',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RadioGroup<OrderType>(
            groupValue: type,
            onChanged: (value) {
              if (value != null) draft.setType(value);
            },
            child: Column(
              children: [
                for (final option in OrderType.values)
                  CheckoutChoice(
                    value: option,
                    selected: option == type,
                    enabled: store.isEnabled(option),
                    title: option == OrderType.pickup
                        ? 'Recoger en el local'
                        : 'Entrega a domicilio',
                    subtitle: Text(
                      option == OrderType.pickup
                          ? 'Listo en unos ${store.prepTimeMinutes} minutos'
                          : 'Unos ${store.deliveryTimeMinutes} minutos',
                    ),
                  ),
              ],
            ),
          ),
          if (type == OrderType.delivery)
            _AddressPicker(selected: address, zones: zones, quote: quote),
        ],
      ),
    );
  }
}

/// Lo que dice el servidor del reparto a la dirección elegida (textos de la web).
String _deliveryText(QuoteDelivery delivery) {
  if (!delivery.covered) {
    return 'No repartimos en el código postal de esta dirección. Elige otra dirección o '
        'recoge el pedido en el local.';
  }
  final minimum = delivery.minimumOrder;
  if (delivery.belowMinimum) {
    return 'Tu pedido no alcanza el mínimo de ${formatEuro(minimum ?? '0.00')} para esta '
        'zona. Añade más productos.';
  }
  final zone = delivery.zoneName;
  return [
    'Repartimos en tu zona${zone == null ? '' : ' ($zone)'}.',
    if (minimum != null) 'Pedido mínimo: ${formatEuro(minimum)}.',
  ].join(' ');
}

class _AddressPicker extends ConsumerWidget {
  const _AddressPicker({
    required this.selected,
    required this.zones,
    required this.quote,
  });

  final Address? selected;
  final List<DeliveryZone>? zones;
  final Quote? quote;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final addresses = ref.watch(addressesProvider);
    final theme = Theme.of(context);
    final errorStyle = TextStyle(color: theme.colorScheme.error);

    return switch (addresses) {
      AsyncError(:final error) => Text(
        'No hemos podido cargar tus direcciones. ${loadErrorMessage(error)}',
        style: errorStyle,
      ),
      AsyncData(value: final list) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AppSpacing.sm),
          if (list.isEmpty)
            const Text('Añade la dirección donde quieres recibir el pedido.')
          else
            RadioGroup<String>(
              groupValue: selected?.id,
              onChanged: (id) {
                if (id != null) {
                  ref.read(checkoutDraftProvider.notifier).selectAddress(id);
                }
              },
              child: Column(
                children: [
                  for (final address in list)
                    CheckoutChoice(
                      value: address.id,
                      selected: address.id == selected?.id,
                      title: address.title,
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${address.street} · ${address.postalCode} '
                            '${address.city}',
                          ),
                          if (!hasDeliveryTo(address.postalCode, zones))
                            Text('Sin reparto en esta zona', style: errorStyle),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          OutlinedButton.icon(
            onPressed: () async {
              final draft = ref.read(checkoutDraftProvider.notifier);
              // La dirección recién añadida queda elegida para este pedido.
              final id = await context.push<String>(AppRoutes.newAddress);
              if (id != null) draft.selectAddress(id);
            },
            icon: const Icon(Icons.add),
            label: Text(
              list.isEmpty ? 'Añadir dirección' : 'Usar otra dirección',
            ),
          ),
          if (quote?.delivery case final delivery?) ...[
            const SizedBox(height: AppSpacing.sm),
            Semantics(
              liveRegion: true,
              child: Text(
                _deliveryText(delivery),
                style: !delivery.covered || delivery.belowMinimum
                    ? errorStyle
                    : null,
              ),
            ),
          ],
        ],
      ),
      _ => const Padding(
        padding: EdgeInsets.all(AppSpacing.sm),
        child: Text('Cargando tus direcciones…'),
      ),
    };
  }
}
