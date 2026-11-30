import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fornea/core/network/api_client.dart';
import 'package:fornea/features/auth/data/auth_providers.dart';
import 'package:fornea/features/cart/data/cart_storage.dart';
import 'package:fornea/features/cart/presentation/cart_controller.dart';
import 'package:fornea/features/cart/presentation/cart_sync.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../helpers/fake_api.dart';
import '../../helpers/fake_auth.dart';
import '../../helpers/memory_cart_storage.dart';

/// App de prueba con una sesión que se puede abrir y cerrar.
class _Harness {
  _Harness({List<Map<String, Object?>> serverCart = const []}) {
    adapter = FakeHttpAdapter({
      'GET /cart': (status: 200, body: _cart(serverCart)),
      'PUT /cart': (status: 200, body: _cart(const [])),
      '/products': (
        status: 200,
        body: {
          'data': [
            productJson(
              id: 'p1',
              categoryId: 'c1',
              overrides: {
                'optionGroups': [
                  optionGroupJson(
                    id: 'size',
                    name: 'Tamaño',
                    options: [optionJson(id: 'f', name: 'Familiar')],
                  ),
                ],
              },
            ),
          ],
        },
      ),
    });
    container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        authSessionProvider.overrideWith((ref) => sessions.stream),
        dioProvider.overrideWithValue(fakeDio(adapter)),
        cartStorageProvider.overrideWithValue(storage),
      ],
    );
    container.listen(cartSyncProvider, (_, _) {});
  }

  final StreamController<Session?> sessions = StreamController<Session?>();
  final MemoryCartStorage storage = MemoryCartStorage();
  late final FakeHttpAdapter adapter;
  late final ProviderContainer container;

  static Map<String, Object?> _cart(List<Map<String, Object?>> items) => {
    'data': {'items': items},
  };

  Future<void> signIn() async {
    sessions.add(fakeSession());
    await _settle();
  }

  Future<void> signOut() async {
    sessions.add(null);
    await _settle();
  }

  /// Deja terminar las peticiones simuladas y el guardado con retraso.
  Future<void> _settle() => Future<void>.delayed(
    CartSync.saveDelay + const Duration(milliseconds: 200),
  );

  List<Object?> puts() => [
    for (final call in adapter.calls)
      if (call.method == 'PUT') call.body,
  ];

  Future<void> dispose() async {
    container.dispose();
    await sessions.close();
  }
}

void main() {
  test('al entrar con carrito en el móvil, se sube al servidor', () async {
    final app = _Harness();
    addTearDown(app.dispose);
    await app.container
        .read(cartProvider.notifier)
        .add(cartLine('p1', options: ['f'], quantity: 2));

    await app.signIn();

    expect(app.puts(), [
      {
        'items': [
          {
            'productId': 'p1',
            'quantity': 2,
            'optionIds': ['f'],
          },
        ],
      },
    ]);
  });

  test(
    'al entrar con el móvil vacío, se recupera el carrito de la cuenta',
    () async {
      final app = _Harness(
        serverCart: [
          {
            'productId': 'p1',
            'quantity': 3,
            'optionIds': ['f'],
            'notes': 'sin albahaca',
          },
          // Un producto que ya no está en la carta se descarta.
          {
            'productId': 'borrado',
            'quantity': 1,
            'optionIds': <String>[],
            'notes': null,
          },
        ],
      );
      addTearDown(app.dispose);

      await app.signIn();

      final lines = await app.container.read(cartProvider.future);
      expect(lines, hasLength(1));
      expect(lines.single.name, 'Margherita');
      expect(lines.single.optionSummary, 'Familiar');
      expect(lines.single.item.quantity, 3);
      expect(lines.single.item.notes, 'sin albahaca');
      // Lo recuperado no se vuelve a subir.
      expect(app.puts(), isEmpty);
    },
  );

  test(
    'con sesión, cada cambio se guarda; al salir se vacía el móvil',
    () async {
      final app = _Harness();
      addTearDown(app.dispose);
      await app.signIn();

      await app.container.read(cartProvider.notifier).add(cartLine('p1'));
      await app._settle();
      expect(app.puts(), hasLength(1));

      await app.signOut();
      expect(await app.container.read(cartProvider.future), isEmpty);
      // Vaciar al salir no se sube a la cuenta (allí se conserva para la próxima vez).
      expect(app.puts(), hasLength(1));
    },
  );
}
