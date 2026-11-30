import 'package:fornea/core/network/api_exception.dart';
import 'package:fornea/features/checkout/presentation/discount_error_message.dart';

/// Mensaje para un fallo al crear, pagar o cancelar un pedido, con los textos de la web
/// (`order.ts`). Nunca se muestra el texto técnico del servidor.
String orderErrorMessage(Object error) => switch (error) {
  NetworkException() => 'No se pudo conectar con el servidor. Comprueba tu conexión e inténtalo de nuevo.',
  ServerException(:final code) => switch (code) {
    'PROFILE_INCOMPLETE' => 'Completa tu nombre de usuario y tu teléfono en tu Perfil antes de pedir.',
    'ORDERS_PAUSED' => 'Ahora mismo no estamos aceptando pedidos.',
    'STORE_CLOSED' =>
      'El local está cerrado ahora. Elige una hora para tu pedido.',
    'ORDER_TYPE_UNAVAILABLE' =>
      'Esta modalidad de pedido no está disponible ahora mismo.',
    'PAYMENT_METHOD_UNAVAILABLE' || 'PAYMENT_METHOD_MISMATCH' =>
      'Este método de pago no está disponible. Elige otro.',
    'OUTSIDE_DELIVERY_ZONE' =>
      'No repartimos en el código postal de esta dirección.',
    'BELOW_MINIMUM_ORDER' =>
      'Tu pedido no alcanza el importe mínimo para tu zona de reparto.',
    'INVALID_SCHEDULE' => 'La hora elegida ya no está disponible. Elige otra.',
    'ADDRESS_NOT_FOUND' => 'La dirección elegida ya no existe. Elige otra.',
    'PRODUCT_NOT_FOUND' ||
    'PRODUCT_UNAVAILABLE' ||
    'OPTION_UNAVAILABLE' ||
    'INVALID_OPTIONS' => 'Algún producto de tu pedido ya no está disponible o ha cambiado. Revisa tu pedido.',
    'REQUEST_IN_PROGRESS' =>
      'Tu pedido se está procesando. Espera un momento y revisa «Pedidos».',
    'ORDER_NOT_PAYABLE' => 'Este pedido ya no está pendiente de pago.',
    'PAYMENT_IN_PROGRESS' => 'Estamos confirmando tu pago. Espera un momento.',
    'PAYMENTS_NOT_CONFIGURED' =>
      'El pago online no está disponible ahora mismo.',
    'PAYMENT_PROVIDER_ERROR' =>
      'No hemos podido conectar con la pasarela de pago. Inténtalo de nuevo en unos '
          'minutos.',
    'DOCUMENT_NOT_AVAILABLE' => 'Todavía no puedes descargar este documento: el pedido aún no está cobrado.',
    'CUSTOMER_DATA_REQUIRED' =>
      'Faltan tus datos fiscales para emitir la factura.',
    'CANNOT_CANCEL' =>
      'El local ya ha empezado a preparar tu pedido: llámanos para cancelarlo.',
    'RATE_LIMITED' =>
      'Demasiados intentos. Espera un minuto e inténtalo de nuevo.',
    _ when RegExp('^(COUPON_|REDEMPTION_|REWARD_)').hasMatch(code) =>
      discountErrorMessage(error),
    _ => 'No hemos podido enviar tu pedido. Inténtalo de nuevo.',
  },
  _ => 'No hemos podido enviar tu pedido. Inténtalo de nuevo.',
};
