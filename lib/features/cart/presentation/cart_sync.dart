import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/network/api_exception.dart';
import 'package:fornea/features/auth/data/auth_providers.dart';
import 'package:fornea/features/cart/data/cart_repository.dart';
import 'package:fornea/features/cart/domain/cart_line.dart';
import 'package:fornea/features/cart/presentation/cart_controller.dart';
import 'package:fornea/features/catalog/domain/product.dart';
import 'package:fornea/features/catalog/presentation/catalog_providers.dart';
import 'package:fornea/features/checkout/domain/quote.dart';

/// Mantiene el carrito del móvil y el de la cuenta iguales, con la misma política que la web
/// (`frontend/src/features/cart/cart-provider.tsx`):
///
/// - Al iniciar sesión: si el móvil tiene carrito, se sube al servidor; si está vacío, se
///   recupera el del servidor.
/// - Después, cada cambio se guarda en el servidor con un pequeño retraso.
/// - Al cerrar sesión se vacía el carrito del móvil, para no mezclarlo con el de otra persona.
///
/// `ForneaApp` lo mantiene activo mientras la app está abierta.
final cartSyncProvider = Provider<CartSync>((ref) {
  final sync = CartSync(ref);
  ref
    ..listen<String?>(
      currentUserIdProvider,
      sync._onUserChanged,
      fireImmediately: true,
    )
    ..listen(cartProvider, (_, next) => sync._onCartChanged(next))
    ..onDispose(sync._dispose);
  return sync;
});

class CartSync {
  CartSync(this._ref);

  /// Como la web: agrupa los cambios seguidos (por ejemplo, pulsar «+» varias veces).
  static const Duration saveDelay = Duration(milliseconds: 800);

  final Ref _ref;

  /// Ya se hizo la primera sincronización de la sesión: a partir de aquí se guardan los cambios.
  bool _synced = false;

  /// Se está aplicando el carrito del servidor: ese cambio no hay que volver a subirlo.
  bool _applyingServerCart = false;
  Timer? _saveTimer;

  void _onUserChanged(String? previous, String? next) {
    _saveTimer?.cancel();
    _synced = false;
    if (next == null) {
      if (previous != null) {
        unawaited(_ref.read(cartProvider.notifier).clear());
      }
      return;
    }
    unawaited(_firstSync(next));
  }

  Future<void> _firstSync(String userId) async {
    final repository = _ref.read(cartRepositoryProvider);
    try {
      final local = await _ref.read(cartProvider.future);
      if (local.isNotEmpty) {
        await repository.replace([for (final line in local) line.item]);
      } else {
        final server = await repository.fetch();
        if (server.isNotEmpty) {
          final products = await _ref.read(productsProvider.future);
          // Si mientras tanto se cerró la sesión o entró otra cuenta, no se aplica.
          if (_ref.read(currentUserIdProvider) != userId) return;
          _applyingServerCart = true;
          try {
            await _ref
                .read(cartProvider.notifier)
                .restore(linesFromServer(server, products));
          } finally {
            _applyingServerCart = false;
          }
        }
      }
      _synced = _ref.read(currentUserIdProvider) == userId;
    } on ApiException {
      // Sin conexión o fallo del servidor: el carrito del móvil sigue funcionando y se vuelve a
      // intentar en la próxima sesión, como en la web.
      _synced = false;
    }
  }

  void _onCartChanged(AsyncValue<List<CartLine>> cart) {
    final lines = cart.value;
    if (!_synced || _applyingServerCart || lines == null) return;
    _saveTimer?.cancel();
    _saveTimer = Timer(saveDelay, () => unawaited(_save(lines)));
  }

  Future<void> _save(List<CartLine> lines) async {
    try {
      await _ref.read(cartRepositoryProvider).replace([
        for (final line in lines) line.item,
      ]);
    } on ApiException {
      // Si no se pudo guardar, el siguiente cambio vuelve a subir el carrito completo.
    }
  }

  void _dispose() => _saveTimer?.cancel();
}

/// Reconstruye las líneas para mostrar a partir de lo que guarda el servidor y la carta. Los
/// productos que ya no estén en la carta se descartan.
List<CartLine> linesFromServer(List<QuoteItem> items, List<Product> products) {
  final byId = {for (final product in products) product.id: product};
  return [
    for (final item in items)
      if (byId[item.productId] case final product?)
        CartLine.forProduct(product, item),
  ];
}
