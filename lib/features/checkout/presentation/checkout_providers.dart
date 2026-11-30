import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/network/api_exception.dart';
import 'package:fornea/features/cart/presentation/cart_controller.dart';
import 'package:fornea/features/checkout/data/checkout_repository.dart';
import 'package:fornea/features/checkout/domain/checkout_draft.dart';
import 'package:fornea/features/checkout/domain/quote.dart';
import 'package:fornea/features/store/domain/order_options.dart';

/// Lo elegido en la pantalla de pedido. Se descarta al salir de ella.
final checkoutDraftProvider =
    NotifierProvider.autoDispose<CheckoutDraftController, CheckoutDraft>(
      CheckoutDraftController.new,
    );

class CheckoutDraftController extends Notifier<CheckoutDraft> {
  @override
  CheckoutDraft build() => const CheckoutDraft();

  /// Al cambiar de modalidad se vuelve a «lo antes posible», como en la web (las horas
  /// dependen de la modalidad).
  void setType(OrderType type) =>
      state = state.copyWith(type: type, schedule: const AsapSchedule());

  void selectAddress(String id) => state = state.copyWith(addressId: () => id);

  void setSchedule(CheckoutSchedule schedule) =>
      state = state.copyWith(schedule: schedule);

  void setPayment(PaymentMethod method) =>
      state = state.copyWith(payment: () => method);

  void applyCoupon(String code) {
    final normalized = code.trim().toUpperCase();
    if (normalized.isEmpty) return;
    state = state.copyWith(couponCode: () => normalized);
  }

  void removeCoupon() => state = state.copyWith(couponCode: () => null);

  void selectRedemption(String? id) =>
      state = state.copyWith(redemptionId: () => id);

  void setNotes(String notes) => state = state.copyWith(notes: notes);
}

/// Qué se presupuesta: modalidad, código postal (a domicilio) y descuentos elegidos.
typedef CheckoutQuoteKey = ({
  OrderType type,
  String? postalCode,
  String? couponCode,
  String? redemptionId,
});

/// Presupuesto del servidor para el carrito con [CheckoutQuoteKey]; `null` con el carrito vacío.
/// Los records de Dart comparan por valor, así que la misma elección reutiliza el resultado.
final checkoutQuoteProvider = FutureProvider.autoDispose
    .family<Quote?, CheckoutQuoteKey>((ref, key) async {
      final lines = await ref.watch(cartProvider.future);
      if (lines.isEmpty) return null;
      return ref
          .watch(checkoutRepositoryProvider)
          .quote(
            [for (final line in lines) line.item],
            type: key.type,
            postalCode: key.postalCode,
            couponCode: key.couponCode,
            redemptionId: key.redemptionId,
          );
    });

/// Importes a mostrar en el pedido, como la web: siempre se piden sin descuentos y, si hay cupón
/// o recompensa, también con ellos. Si el servidor rechaza el descuento, se muestran los importes
/// sin él y se explica el motivo.
typedef CheckoutQuote = ({
  Quote? quote,
  bool loading,
  Object? error,
  ServerException? discountError,
});

final checkoutQuoteViewProvider = Provider.autoDispose
    .family<CheckoutQuote, CheckoutQuoteKey>((ref, key) {
      final base = ref.watch(
        checkoutQuoteProvider((
          type: key.type,
          postalCode: key.postalCode,
          couponCode: null,
          redemptionId: null,
        )),
      );
      final wantsDiscount = key.couponCode != null || key.redemptionId != null;
      final discounted = wantsDiscount
          ? ref.watch(checkoutQuoteProvider(key))
          : null;
      final discountError = switch (discounted?.error) {
        final ServerException error => error,
        _ => null,
      };
      final quote = wantsDiscount && discountError == null
          ? discounted?.value ?? base.value
          : base.value;
      return (
        quote: quote,
        loading: base.isLoading || (discounted?.isLoading ?? false),
        error: base.error,
        discountError: discountError,
      );
    });
