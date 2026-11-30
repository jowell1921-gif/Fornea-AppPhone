import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/formatting/dates.dart';
import 'package:fornea/core/formatting/money.dart';
import 'package:fornea/core/navigation/app_routes.dart';
import 'package:fornea/core/network/api_exception.dart';
import 'package:fornea/core/network/error_messages.dart';
import 'package:fornea/core/theme/app_colors.dart';
import 'package:fornea/core/theme/app_spacing.dart';
import 'package:fornea/core/widgets/error_view.dart';
import 'package:fornea/core/widgets/loading_view.dart';
import 'package:fornea/features/auth/presentation/widgets/auth_form_parts.dart';
import 'package:fornea/features/loyalty/presentation/loyalty_history_providers.dart';
import 'package:fornea/features/orders/data/orders_repository.dart';
import 'package:fornea/features/orders/domain/order_detail.dart';
import 'package:fornea/features/orders/domain/order_summary.dart';
import 'package:fornea/features/orders/presentation/order_error_message.dart';
import 'package:fornea/features/orders/presentation/order_providers.dart';
import 'package:fornea/features/orders/presentation/widgets/demo_payment_dialog.dart';
import 'package:fornea/features/orders/presentation/widgets/documents_section.dart';
import 'package:fornea/features/profile/presentation/account_providers.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Detalle y seguimiento de un pedido propio, como la página `/pedido/{id}` de la web.
///
/// Mientras está en curso se vuelve a consultar cada 20 s. El pago online termina en la página de
/// Stripe (y desde allí, en la web: carencia G2), así que al volver a la app se consulta el pedido
/// unos segundos: solo el servidor, avisado por Stripe, puede marcarlo como pagado.
class OrderDetailScreen extends ConsumerStatefulWidget {
  const OrderDetailScreen({
    required this.orderId,
    this.startPayment = false,
    super.key,
  });

  final String orderId;

  /// Recién creado con pago online: se abre directamente el pago.
  final bool startPayment;

  @override
  ConsumerState<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends ConsumerState<OrderDetailScreen> {
  /// Como la web: cada 3 s, hasta 20 veces, tras volver de la página de pago.
  static const Duration _paymentPoll = Duration(seconds: 3);
  static const int _paymentPollMax = 20;
  static const Duration _refreshEvery = Duration(seconds: 20);

  late final AppLifecycleListener _lifecycle;
  Timer? _refreshTimer;
  Timer? _paymentTimer;
  int _paymentPolls = 0;

  /// Se abrió la página de pago y aún no se ha vuelto a comprobar.
  bool _wentToPayment = false;
  bool _paying = false;
  bool _cancelling = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _onResume);
    _refreshTimer = Timer.periodic(_refreshEvery, (_) => _reloadIfActive());
    if (widget.startPayment) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _pay());
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _refreshTimer?.cancel();
    _paymentTimer?.cancel();
    super.dispose();
  }

  OrderDetail? get _order =>
      ref.read(orderDetailProvider(widget.orderId)).value;

  void _reload() {
    ref.invalidate(orderDetailProvider(widget.orderId));
    ref
      ..invalidate(myOrdersProvider)
      ..invalidate(ordersHistoryProvider);
  }

  void _reloadIfActive() {
    if (!(_order?.status.isFinished ?? false)) _reload();
  }

  /// Al volver del navegador tras pagar, se consulta el pedido durante un minuto.
  void _onResume() {
    _reload();
    if (!_wentToPayment) return;
    _wentToPayment = false;
    _paymentTimer?.cancel();
    setState(() => _paymentPolls = 0);
    _paymentTimer = Timer.periodic(_paymentPoll, (timer) {
      final stillPending = _order?.awaitingOnlinePayment ?? true;
      if (!stillPending || _paymentPolls >= _paymentPollMax) {
        timer.cancel();
        setState(() => _paymentPolls = _paymentPollMax);
        return;
      }
      setState(() => _paymentPolls++);
      _reload();
    });
  }

  bool get _confirmingPayment => _paymentTimer?.isActive ?? false;

  Future<void> _pay() async {
    setState(() {
      _paying = true;
      _error = null;
    });
    try {
      final url = await ref
          .read(ordersRepositoryProvider)
          .startPayment(widget.orderId);
      if (!mounted) return;
      if (!await confirmDemoPayment(context)) return;
      final opened = await launchUrl(url, mode: LaunchMode.externalApplication);
      if (!opened) {
        setState(
          () => _error =
              'No se pudo abrir el navegador para pagar. Inténtalo de nuevo.',
        );
        return;
      }
      _wentToPayment = true;
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = orderErrorMessage(error));
      _reload();
    } finally {
      if (mounted) setState(() => _paying = false);
    }
  }

  Future<void> _cancel() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Seguro que quieres cancelar el pedido?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('No'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sí, cancelar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _cancelling = true;
      _error = null;
    });
    try {
      await ref.read(ordersRepositoryProvider).cancel(widget.orderId);
      // Se devuelven los puntos de la recompensa usada.
      ref
        ..invalidate(availableRedemptionsProvider)
        ..invalidate(redemptionsHistoryProvider)
        ..invalidate(loyaltyAccountProvider);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = orderErrorMessage(error));
    } finally {
      _reload();
      if (mounted) setState(() => _cancelling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = ref.watch(orderDetailProvider(widget.orderId));

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.charcoal,
        foregroundColor: AppColors.cream,
      ),
      body: switch (order) {
        AsyncData(:final value) => RefreshIndicator(
          onRefresh: () =>
              ref.refresh(orderDetailProvider(widget.orderId).future),
          child: ListView(
            children: [
              _Header(order: value),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.md,
                  children: [
                    if (_error case final error?)
                      FormMessage(error, isError: true),
                    if (value.awaitingOnlinePayment)
                      _PendingPayment(
                        confirming: _confirmingPayment,
                        checkedAfterReturn: _paymentPolls > 0,
                        paying: _paying,
                        onPay: _pay,
                      ),
                    _Items(order: value),
                    _Details(order: value),
                    if (value.isSettled)
                      DocumentsSection(orderId: widget.orderId),
                    if (value.canCancel)
                      _CancelCard(cancelling: _cancelling, onCancel: _cancel),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        OutlinedButton(
                          onPressed: () => context.go(AppRoutes.orders),
                          child: const Text('Mis pedidos'),
                        ),
                        FilledButton(
                          onPressed: () => context.go(AppRoutes.catalog),
                          child: const Text('HACER OTRO PEDIDO'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        AsyncError(:final error) => ErrorView(
          message: switch (error) {
            ServerException(statusCode: 404) => 'No encontramos este pedido.',
            _ => loadErrorMessage(error),
          },
          onRetry: _reload,
        ),
        _ => const LoadingView(),
      },
    );
  }
}

/// «2 dic 2026, 20:15».
String _dateTime(DateTime instant) =>
    '${formatShortDate(instant)}, ${formatTime(instant)}';

class _Header extends StatelessWidget {
  const _Header({required this.order});

  final OrderDetail order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheduled = order.scheduledFor;
    final estimated = order.estimatedReadyAt;
    final when = scheduled != null
        ? ' · para el ${_dateTime(scheduled)}'
        : estimated != null
        ? ' · estimado: ${_dateTime(estimated)}'
        : '';

    return ColoredBox(
      color: AppColors.charcoal,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'PEDIDO Nº ${order.orderNumber}',
              style: theme.textTheme.headlineMedium?.copyWith(
                color: AppColors.cream,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.gold,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs / 2,
                    ),
                    child: Text(
                      order.status.label,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: AppColors.charcoal,
                      ),
                    ),
                  ),
                ),
                Text(
                  '${order.type.label}$when',
                  style: const TextStyle(color: AppColors.cream),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PendingPayment extends StatelessWidget {
  const _PendingPayment({
    required this.confirming,
    required this.checkedAfterReturn,
    required this.paying,
    required this.onPay,
  });

  final bool confirming;
  final bool checkedAfterReturn;
  final bool paying;
  final VoidCallback onPay;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.tomatoStrong, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Pago pendiente', style: theme.textTheme.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            if (confirming)
              const Row(
                children: [
                  SizedBox.square(
                    dimension: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Estamos confirmando tu pago con el banco. No cierres esta pantalla…',
                    ),
                  ),
                ],
              )
            else ...[
              Text(
                '${checkedAfterReturn ? 'Todavía no hemos recibido la confirmación del pago. Si ya '
                          'has pagado, aparecerá en unos minutos; si no, puedes intentarlo de '
                          'nuevo.' : 'Tu pedido se confirmará cuando el pago se complete.'} '
                'El pedido se cancela solo si no se paga en media hora.',
              ),
              const SizedBox(height: AppSpacing.md),
              FilledButton(
                onPressed: paying ? null : onPay,
                child: Text(paying ? 'UN MOMENTO…' : 'PAGAR AHORA CON TARJETA'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Items extends StatelessWidget {
  const _Items({required this.order});

  final OrderDetail order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final totals = order.totals;

    Widget row(String label, String value, {bool strong = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs / 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: strong ? theme.textTheme.titleMedium : null,
            ),
          ),
          Text(value, style: strong ? theme.textTheme.titleMedium : null),
        ],
      ),
    );

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Productos', style: theme.textTheme.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            for (final item in order.items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${item.quantity} × ${item.productName}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          if (item.options.isNotEmpty)
                            Text(
                              item.options.join(', '),
                              style: theme.textTheme.bodySmall,
                            ),
                        ],
                      ),
                    ),
                    Text(formatEuro(item.lineTotal)),
                  ],
                ),
              ),
            const Divider(height: AppSpacing.lg),
            row('Subtotal', formatEuro(totals.subtotal)),
            for (final discount in order.discounts)
              row(discount.description, '-${formatEuro(discount.amount)}'),
            if (order.type == OrderType.delivery)
              row('Gastos de envío', formatEuro(totals.deliveryFee)),
            row('Total', formatEuro(totals.total), strong: true),
            Text(
              'IVA incluido (${formatEuro(totals.tax)}).',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.order});

  final OrderDetail order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final payment = order.payment;
    final delivery = order.delivery;
    final notes = order.notes;

    Widget item(String label, Widget value) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.titleSmall),
          const SizedBox(height: AppSpacing.xs / 2),
          value,
        ],
      ),
    );

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Detalles', style: theme.textTheme.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            if (payment != null)
              item(
                'Pago',
                Text(
                  '${payment.method?.label ?? 'Pago'} · ${payment.statusLabel}',
                ),
              ),
            if (delivery != null)
              item(
                'Dirección de entrega',
                Text(
                  '${delivery.street}\n${delivery.postalCode} ${delivery.city}',
                ),
              ),
            if (notes != null && notes.isNotEmpty)
              item('Observaciones', Text(notes)),
            item(
              'Seguimiento',
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final entry in order.history)
                    Text('${entry.status.label} · ${_dateTime(entry.at)}'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CancelCard extends StatelessWidget {
  const _CancelCard({required this.cancelling, required this.onCancel});

  final bool cancelling;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Puedes cancelar el pedido mientras el local no lo haya aceptado. Se anula el '
            'pago pendiente, se libera el código y se te devuelven los puntos de la '
            'recompensa que hayas usado.',
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton(
            onPressed: cancelling ? null : onCancel,
            child: Text(cancelling ? 'Cancelando…' : 'Cancelar pedido'),
          ),
        ],
      ),
    ),
  );
}
