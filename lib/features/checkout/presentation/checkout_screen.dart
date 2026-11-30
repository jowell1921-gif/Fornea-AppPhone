import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/formatting/money.dart';
import 'package:fornea/core/legal/legal_pages.dart';
import 'package:fornea/core/navigation/app_routes.dart';
import 'package:fornea/core/network/api_exception.dart';
import 'package:fornea/core/network/error_messages.dart';
import 'package:fornea/core/theme/app_spacing.dart';
import 'package:fornea/core/widgets/empty_state.dart';
import 'package:fornea/core/widgets/error_view.dart';
import 'package:fornea/core/widgets/loading_view.dart';
import 'package:fornea/features/addresses/presentation/addresses_controller.dart';
import 'package:fornea/features/auth/data/auth_providers.dart';
import 'package:fornea/features/auth/presentation/widgets/auth_form_parts.dart';
import 'package:fornea/features/cart/domain/cart_line.dart';
import 'package:fornea/features/cart/presentation/cart_controller.dart';
import 'package:fornea/features/checkout/domain/checkout_rules.dart';
import 'package:fornea/features/checkout/domain/order_request.dart';
import 'package:fornea/features/checkout/presentation/checkout_providers.dart';
import 'package:fornea/features/checkout/presentation/widgets/discounts_section.dart';
import 'package:fornea/features/checkout/presentation/widgets/fulfilment_section.dart';
import 'package:fornea/features/checkout/presentation/widgets/order_summary.dart';
import 'package:fornea/features/checkout/presentation/widgets/payment_section.dart';
import 'package:fornea/features/checkout/presentation/widgets/schedule_section.dart';
import 'package:fornea/features/orders/presentation/order_error_message.dart';
import 'package:fornea/features/orders/presentation/order_providers.dart';
import 'package:fornea/features/profile/presentation/account_providers.dart';
import 'package:fornea/features/profile/presentation/me_controller.dart';
import 'package:fornea/features/profile/presentation/widgets/sign_in_required.dart';
import 'package:fornea/features/store/domain/order_options.dart';
import 'package:fornea/features/store/domain/store_settings.dart';
import 'package:fornea/features/store/presentation/store_providers.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// «Finalizar pedido»: modalidad y dirección, hora, descuentos, pago y observaciones, con el
/// importe del servidor. Como la web (`checkout-flow.tsx`), en una sola pantalla.
class CheckoutScreen extends ConsumerWidget {
  const CheckoutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signedIn = ref.watch(currentUserIdProvider) != null;
    final me = ref.watch(meProvider);
    final store = ref.watch(storeSettingsProvider);
    final cart = ref.watch(cartProvider);

    final Widget body = switch ((me, store, cart)) {
      _ when !signedIn => const SignInRequired(
        icon: Icons.shopping_bag_outlined,
        message: 'Inicia sesión para hacer tu pedido y sumar puntos.',
      ),
      (AsyncError(:final error), _, _) ||
      (_, AsyncError(:final error), _) => ErrorView(
        message: loadErrorMessage(error),
        onRetry: () => ref
          ..invalidate(meProvider)
          ..invalidate(storeSettingsProvider),
      ),
      (_, _, AsyncData(value: [])) => EmptyState(
        icon: Icons.shopping_bag_outlined,
        title: 'Tu pedido está vacío',
        action: FilledButton(
          onPressed: () => context.go(AppRoutes.catalog),
          child: const Text('VER LA CARTA'),
        ),
      ),
      (AsyncData(value: final profile?), _, _) when !profile.profileComplete =>
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const FormMessage(
                title: 'Antes de pedir, completa tus datos',
                'Necesitamos tu nombre de usuario y un teléfono para avisarte de tu pedido.',
              ),
              const SizedBox(height: AppSpacing.md),
              FilledButton(
                onPressed: () => context.go(AppRoutes.profile),
                child: const Text('COMPLETAR MIS DATOS'),
              ),
            ],
          ),
        ),
      (
        AsyncData(),
        AsyncData(value: final store),
        AsyncData(value: final lines),
      ) =>
        _CheckoutForm(store: store, lines: lines),
      _ => const LoadingView(),
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Finalizar pedido')),
      body: body,
    );
  }
}

class _CheckoutForm extends ConsumerWidget {
  const _CheckoutForm({required this.store, required this.lines});

  final StoreSettings store;
  final List<CartLine> lines;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(checkoutDraftProvider);
    final type = effectiveType(draft, store);
    final zones = ref.watch(deliveryZonesProvider).value;
    final address = type == OrderType.delivery
        ? effectiveAddress(
            draft,
            ref.watch(addressesProvider).value ?? [],
            zones,
          )
        : null;
    final view = ref.watch(
      checkoutQuoteViewProvider((
        type: type,
        postalCode: address?.postalCode,
        couponCode: draft.couponCode,
        redemptionId: draft.redemptionId,
      )),
    );
    final asap = ref
        .watch(storeSlotsProvider((type: type, date: null)))
        .value
        ?.asapAvailable;
    final options = paymentOptions(store, type);
    final payment = effectivePayment(draft, store, type);
    final quote = view.quote;
    final blockers = checkoutBlockers(
      store: store,
      type: type,
      address: address,
      quote: quote,
      quoteFailed: view.error != null,
      hasDiscountError: view.discountError != null,
      scheduleReady: isScheduleReady(draft, asapAvailable: asap),
      payment: payment,
    );
    final canConfirm = blockers.isEmpty && quote != null && view.error == null;

    Future<void> refresh() async {
      ref
        ..invalidate(storeSettingsProvider)
        ..invalidate(storeSlotsProvider)
        ..invalidate(deliveryZonesProvider)
        ..invalidate(addressesProvider)
        ..invalidate(availableRedemptionsProvider)
        ..invalidate(checkoutQuoteProvider);
      await ref.read(storeSettingsProvider.future);
    }

    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: refresh,
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                if (store.ordersPaused) ...[
                  FormMessage(
                    store.pausedMessage ??
                        'Ahora mismo no estamos aceptando pedidos.',
                    isError: true,
                  ),
                  checkoutGap,
                ],
                FulfilmentSection(
                  store: store,
                  type: type,
                  address: address,
                  zones: zones,
                  quote: quote,
                ),
                checkoutGap,
                ScheduleSection(store: store, type: type),
                checkoutGap,
                DiscountsSection(
                  discountError: view.discountError,
                  checking: view.loading,
                ),
                checkoutGap,
                PaymentSection(options: options, selected: payment),
                checkoutGap,
                const NotesSection(),
                checkoutGap,
                OrderSummary(
                  lines: lines,
                  quote: quote,
                  quoteFailed: view.error != null,
                  blockers: blockers,
                ),
              ],
            ),
          ),
        ),
        _ConfirmBar(
          total: quote?.totals.total,
          online: payment == PaymentMethod.online,
          request: canConfirm && payment != null
              ? OrderRequest(
                  items: [for (final line in lines) line.item],
                  type: type,
                  paymentMethod: payment,
                  addressId: address?.id,
                  scheduledFor: chosenSlot(draft, asapAvailable: asap),
                  notes: draft.notes,
                  couponCode: draft.couponCode,
                  redemptionId: draft.redemptionId,
                )
              : null,
        ),
      ],
    );
  }
}

/// Barra fija con el total y «Confirmar». Crea el pedido; con pago online, abre después el pago
/// desde la pantalla del pedido (allí sigue disponible si se sale sin pagar).
class _ConfirmBar extends ConsumerStatefulWidget {
  const _ConfirmBar({
    required this.total,
    required this.online,
    required this.request,
  });

  final String? total;
  final bool online;

  /// `null` mientras falte algo por elegir.
  final OrderRequest? request;

  @override
  ConsumerState<_ConfirmBar> createState() => _ConfirmBarState();
}

class _ConfirmBarState extends ConsumerState<_ConfirmBar> {
  bool _sending = false;
  String? _error;

  Future<void> _confirm(OrderRequest request) async {
    setState(() {
      _sending = true;
      _error = null;
    });
    final router = GoRouter.of(context);
    try {
      final order = await ref.read(placeOrderProvider).call(request);
      unawaited(
        router.pushReplacement(
          AppRoutes.order(
            order.id,
            pay: request.paymentMethod == PaymentMethod.online,
          ),
        ),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = orderErrorMessage(error);
      });
      // Algo cambió en el servidor (pausa, horario, precios…): se vuelve a consultar para que la
      // pantalla muestre la situación real.
      ref
        ..invalidate(storeSettingsProvider)
        ..invalidate(storeSlotsProvider)
        ..invalidate(checkoutQuoteProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.total;
    final request = widget.request;
    final error = _error;
    final label = widget.online ? 'PAGAR Y CONFIRMAR' : 'CONFIRMAR PEDIDO';

    return Material(
      elevation: 8,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (error != null) ...[
                FormMessage(error, isError: true),
                const SizedBox(height: AppSpacing.sm),
              ],
              FilledButton(
                onPressed: request == null || _sending
                    ? null
                    : () => _confirm(request),
                child: Text(
                  _sending
                      ? 'ENVIANDO PEDIDO…'
                      : total == null
                      ? label
                      : '$label · ${formatEuro(total)}',
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              DefaultTextStyle.merge(
                style: Theme.of(context).textTheme.bodySmall,
                child: const Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('Al confirmar aceptas las '),
                    LegalLink(
                      page: LegalPage.purchaseTerms,
                      label: 'condiciones de compra',
                    ),
                    Text('.'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
