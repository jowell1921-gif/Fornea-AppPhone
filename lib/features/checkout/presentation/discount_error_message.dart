import 'package:fornea/core/network/api_exception.dart';

/// Mensaje para un cupón o una recompensa que el servidor no deja aplicar, con los textos de la
/// web (`discount-errors.ts`).
String discountErrorMessage(ServerException error) => switch (error.code) {
  'COUPON_NOT_FOUND' => 'Este código no existe. Revísalo e inténtalo de nuevo.',
  'COUPON_INACTIVE' => 'Este código ya no está activo.',
  'COUPON_EXPIRED' => 'Este código ha caducado.',
  'COUPON_NOT_STARTED' => 'Este código todavía no es válido.',
  'COUPON_USED_UP' => 'Este código ya no tiene usos disponibles.',
  'COUPON_ALREADY_USED' => 'Ya has usado este código.',
  'COUPON_NOT_FIRST_ORDER' => 'Este código solo vale para tu primer pedido.',
  'COUPON_NOT_APPLICABLE' =>
    'Este código no se puede aplicar a los productos de tu pedido.',
  // La web muestra además el mínimo, que llega en `details`; la app aún no lee ese campo.
  'COUPON_MIN_SUBTOTAL' =>
    'Tu pedido no alcanza el importe mínimo de este código.',
  'REDEMPTION_NOT_AVAILABLE' => 'Esta recompensa ya no está disponible.',
  'REWARD_NOT_APPLICABLE' =>
    'Esta recompensa no se puede aplicar a tu pedido. Si es un producto gratis, añádelo '
        'a tu pedido para poder usarla.',
  'UNAUTHENTICATED' => 'Inicia sesión para usar cupones y recompensas.',
  _ => 'No hemos podido aplicar el descuento.',
};

/// ¿El error es del cupón (y no de la recompensa)?
bool isCouponError(ServerException error) => error.code.startsWith('COUPON_');
