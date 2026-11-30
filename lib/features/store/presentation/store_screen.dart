import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/formatting/money.dart';
import 'package:fornea/core/network/error_messages.dart';
import 'package:fornea/core/theme/app_colors.dart';
import 'package:fornea/core/theme/app_spacing.dart';
import 'package:fornea/core/widgets/error_view.dart';
import 'package:fornea/core/widgets/info_tag.dart';
import 'package:fornea/core/widgets/loading_view.dart';
import 'package:fornea/core/widgets/section_heading.dart';
import 'package:fornea/features/store/domain/delivery_zone.dart';
import 'package:fornea/features/store/domain/opening_hours_text.dart';
import 'package:fornea/features/store/domain/order_options.dart';
import 'package:fornea/features/store/domain/store_settings.dart';
import 'package:fornea/features/store/presentation/store_providers.dart';
import 'package:material_ui/material_ui.dart';

/// «El local»: si está abierto, cómo se puede pedir, horario, zonas de reparto y contacto. Todo
/// sale de la API (la web aún muestra aquí datos de demostración fijos).
class StoreScreen extends ConsumerWidget {
  const StoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(storeSettingsProvider);

    Future<void> refresh() async {
      ref
        ..invalidate(storeSettingsProvider)
        ..invalidate(deliveryZonesProvider);
      await ref.read(storeSettingsProvider.future);
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.charcoal,
        foregroundColor: AppColors.cream,
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ),
      body: switch (settings) {
        AsyncData(:final value) => RefreshIndicator(
          onRefresh: refresh,
          child: ListView(
            children: [
              _Header(store: value),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.xl,
                  children: [
                    _HowToOrder(store: value),
                    _Schedule(store: value),
                    const _Delivery(),
                    _Contact(store: value),
                  ],
                ),
              ),
            ],
          ),
        ),
        AsyncError(:final error) => ErrorView(
          message: loadErrorMessage(error),
          onRetry: () => ref.invalidate(storeSettingsProvider),
        ),
        _ => const LoadingView(),
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.store});

  final StoreSettings store;

  @override
  Widget build(BuildContext context) {
    final address = store.address;
    final paused = store.ordersPaused;

    return ColoredBox(
      color: AppColors.charcoal,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.xl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeading(
              eyebrow: 'El local',
              title: store.name,
              description:
                  '${address.line}, ${address.postalCode} ${address.city}',
              onDark: true,
            ),
            const SizedBox(height: AppSpacing.md),
            _StatusBadge(open: store.open && !paused),
            if (paused) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                store.pausedMessage ??
                    'Ahora mismo no estamos aceptando pedidos.',
                style: const TextStyle(color: AppColors.cream),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.open});

  final bool open;

  @override
  Widget build(BuildContext context) {
    final color = open ? AppColors.success : AppColors.gold;
    return Semantics(
      label: open ? 'Abierto ahora' : 'Cerrado ahora',
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.circle, size: 10, color: color),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: Text(
                open ? 'Abierto ahora' : 'Cerrado ahora',
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(color: AppColors.cream),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HowToOrder extends StatelessWidget {
  const _HowToOrder({required this.store});

  final StoreSettings store;

  @override
  Widget build(BuildContext context) {
    final methods = store.paymentMethods;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeading(title: 'Cómo pedir'),
        const SizedBox(height: AppSpacing.sm),
        for (final type in OrderType.values)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              type == OrderType.pickup
                  ? Icons.storefront_outlined
                  : Icons.delivery_dining_outlined,
            ),
            title: Text(
              type == OrderType.pickup
                  ? 'Recoger en el local'
                  : 'Entrega a domicilio',
            ),
            subtitle: Text(
              !store.isEnabled(type)
                  ? 'No disponible ahora mismo'
                  : type == OrderType.pickup
                  ? 'Listo en unos ${store.prepTimeMinutes} minutos'
                  : 'Unos ${store.deliveryTimeMinutes} minutos',
            ),
            enabled: store.isEnabled(type),
          ),
        const SizedBox(height: AppSpacing.sm),
        if (methods.isEmpty)
          const Text('No hay ningún método de pago disponible ahora mismo.')
        else
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final method in methods)
                InfoTag(
                  label: method.label,
                  icon: method == PaymentMethod.online
                      ? Icons.credit_card
                      : Icons.payments_outlined,
                  outlined: true,
                ),
            ],
          ),
      ],
    );
  }
}

class _Schedule extends StatelessWidget {
  const _Schedule({required this.store});

  final StoreSettings store;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    Widget row(({String day, String hours}) item) => Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              _capitalize(item.day),
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(flex: 3, child: Text(item.hours)),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeading(title: 'Horario'),
        const SizedBox(height: AppSpacing.sm),
        for (final item in weeklySchedule(store.openingHours)) row(item),
        if (store.specialDays.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          Text('Días especiales', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          for (final special in store.specialDays) row(specialDayText(special)),
        ],
      ],
    );
  }
}

class _Delivery extends ConsumerWidget {
  const _Delivery();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final zones = ref.watch(deliveryZonesProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeading(
          title: 'Reparto a domicilio',
          description:
              'El envío y el pedido mínimo dependen de la zona. Se confirman al hacer el '
              'pedido.',
        ),
        const SizedBox(height: AppSpacing.md),
        switch (zones) {
          AsyncData(value: []) => const Text(
            'Ahora mismo no hay zonas de reparto.',
          ),
          AsyncData(:final value) => Column(
            spacing: AppSpacing.sm,
            children: [for (final zone in value) _ZoneCard(zone: zone)],
          ),
          AsyncError(:final error) => ErrorView(
            message: loadErrorMessage(error),
            onRetry: () => ref.invalidate(deliveryZonesProvider),
          ),
          _ => const LoadingView(),
        },
        const SizedBox(height: AppSpacing.lg),
        const _PostalCodeCheck(),
      ],
    );
  }
}

class _ZoneCard extends StatelessWidget {
  const _ZoneCard({required this.zone});

  final DeliveryZone zone;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(zone.name, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          Text(_zoneConditions(zone)),
        ],
      ),
    ),
  );
}

String _zoneConditions(DeliveryZone zone) =>
    'Envío ${formatEuro(zone.deliveryFee)} · Pedido mínimo '
    '${formatEuro(zone.minimumOrder)} · Unos ${zone.estimatedMinutes} minutos';

/// Comprueba en el servidor si se reparte en un código postal.
class _PostalCodeCheck extends ConsumerStatefulWidget {
  const _PostalCodeCheck();

  @override
  ConsumerState<_PostalCodeCheck> createState() => _PostalCodeCheckState();
}

class _PostalCodeCheckState extends ConsumerState<_PostalCodeCheck> {
  final _controller = TextEditingController();
  String? _postalCode;
  String? _inputError;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _check() {
    final value = _controller.text.trim();
    if (!postalCodePattern.hasMatch(value)) {
      setState(() => _inputError = 'Escribe un código postal de 5 cifras');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _inputError = null;
      _postalCode = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    final postalCode = _postalCode;
    final result = postalCode == null
        ? null
        : ref.watch(deliveryCheckProvider(postalCode));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '¿Llegamos a tu casa?',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(5),
                ],
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _check(),
                decoration: InputDecoration(
                  labelText: 'Código postal',
                  errorText: _inputError,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: FilledButton(
                onPressed: _check,
                child: const Text('COMPROBAR'),
              ),
            ),
          ],
        ),
        if (result != null) ...[
          const SizedBox(height: AppSpacing.md),
          Semantics(
            liveRegion: true,
            child: switch (result) {
              AsyncData(value: DeliveryCheck(:final zone?)) => Text(
                'Sí, repartimos en $postalCode (${zone.name}). '
                '${_zoneConditions(zone)}.',
              ),
              AsyncData() => Text(
                'Todavía no repartimos en $postalCode. Puedes recoger tu pedido en el '
                'local.',
              ),
              AsyncError(:final error) => Text(
                loadErrorMessage(error),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              _ => const LinearProgressIndicator(),
            },
          ),
        ],
      ],
    );
  }
}

class _Contact extends StatelessWidget {
  const _Contact({required this.store});

  final StoreSettings store;

  @override
  Widget build(BuildContext context) {
    final phone = store.phone;
    final email = store.email;
    final address = store.address;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeading(title: 'Contacto'),
        const SizedBox(height: AppSpacing.sm),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.place_outlined),
          title: SelectableText(
            '${address.line}, ${address.postalCode} ${address.city}',
          ),
        ),
        if (phone != null)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.call_outlined),
            title: SelectableText(phone),
          ),
        if (email != null)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.mail_outline),
            title: SelectableText(email),
          ),
      ],
    );
  }
}

String _capitalize(String text) =>
    text.isEmpty ? text : '${text[0].toUpperCase()}${text.substring(1)}';
