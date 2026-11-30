import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/network/api_client.dart';
import 'package:fornea/core/network/api_exception.dart';
import 'package:fornea/core/network/json_parsing.dart';
import 'package:fornea/features/checkout/domain/quote.dart';

final cartRepositoryProvider = Provider<CartRepository>(
  (ref) => CartRepository(ref.watch(apiClientProvider)),
);

/// El carrito guardado en la cuenta (`/cart`, exige sesión): el mismo en la web y en la app.
///
/// Solo viaja qué se quiere (producto, opciones, cantidad y nota), nunca precios. El servidor
/// descarta los productos u opciones que ya no existan.
class CartRepository {
  const CartRepository(this._api);

  final ApiClient _api;

  Future<List<QuoteItem>> fetch() async => _items(await _api.get('/cart'));

  /// Sustituye el carrito del servidor por [items].
  Future<void> replace(List<QuoteItem> items) => _api.put(
    '/cart',
    body: {
      'items': [for (final item in items) item.toJson()],
    },
  );

  static List<QuoteItem> _items(Object? json) => switch (json) {
    {'items': final Object? items} => parseList(
      items,
      (item) => switch (item) {
        {
          'productId': final String productId,
          'quantity': final int quantity,
          'optionIds': final Object? optionIds,
          'notes': final String? notes,
        } =>
          QuoteItem(
            productId: productId,
            optionIds: parseStringList(optionIds),
            quantity: quantity,
            notes: notes,
          ),
        _ => throw const UnexpectedResponseException(
          'Línea del carrito no válida',
        ),
      },
    ),
    _ => throw const UnexpectedResponseException('Carrito no válido'),
  };
}
