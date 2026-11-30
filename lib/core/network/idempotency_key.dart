import 'dart:math';

final Random _secure = Random.secure();

/// Nueva clave para la cabecera `Idempotency-Key`: un UUID v4 aleatorio.
///
/// El backend la exige en las operaciones que no deben repetirse (canjear puntos, crear un
/// pedido). Se genera **una por intención del usuario** y se reutiliza si hay que reintentar por
/// un fallo de red: así el servidor reconoce el reintento y no descuenta ni cobra dos veces.
/// Usa el generador aleatorio criptográfico del sistema (`Random.secure`).
String newIdempotencyKey() {
  final bytes = List<int>.generate(16, (_) => _secure.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40; // versión 4
  bytes[8] = (bytes[8] & 0x3f) | 0x80; // variante RFC 4122
  final hex = [for (final byte in bytes) byte.toRadixString(16).padLeft(2, '0')]
      .join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}
