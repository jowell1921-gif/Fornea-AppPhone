import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/features/store/data/store_repository.dart';
import 'package:fornea/features/store/domain/delivery_zone.dart';
import 'package:fornea/features/store/domain/order_options.dart';
import 'package:fornea/features/store/domain/store_settings.dart';
import 'package:fornea/features/store/domain/store_slots.dart';

/// Datos del local. Se descarta al dejar de usarse: así, al volver a abrir una pantalla que lo
/// necesita, se pide de nuevo y refleja una pausa o un cambio de horario recientes.
final storeSettingsProvider = FutureProvider.autoDispose<StoreSettings>(
  (ref) => ref.watch(storeRepositoryProvider).fetchSettings(),
);

final deliveryZonesProvider = FutureProvider.autoDispose<List<DeliveryZone>>(
  (ref) => ref.watch(storeRepositoryProvider).fetchDeliveryZones(),
);

/// Horas para [OrderType] en un día local («YYYY-MM-DD»; `null` = hoy). Dependen del reloj del
/// servidor, por eso se descartan al dejar de usarse.
final storeSlotsProvider = FutureProvider.autoDispose
    .family<StoreSlots, ({OrderType type, String? date})>(
      (ref, key) => ref
          .watch(storeRepositoryProvider)
          .fetchSlots(key.type, date: key.date),
    );

/// ¿Se reparte en este código postal? Lo responde el servidor.
final deliveryCheckProvider = FutureProvider.autoDispose
    .family<DeliveryCheck, String>(
      (ref, postalCode) =>
          ref.watch(storeRepositoryProvider).checkDelivery(postalCode),
    );
