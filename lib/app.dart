import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/navigation/app_router.dart';
import 'package:fornea/core/theme/app_theme.dart';
import 'package:fornea/features/cart/presentation/cart_sync.dart';
import 'package:fornea/features/splash/presentation/launch_splash.dart';
import 'package:material_ui/material_ui.dart';

/// Widget raíz de la aplicación: aplica el tema de FORNEA y conecta la navegación.
///
/// `main.dart` solo arranca la app; así la inicialización queda separada de la interfaz.
class ForneaApp extends ConsumerWidget {
  const ForneaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Mantiene el carrito del móvil igual que el de la cuenta mientras la app está abierta.
    ref.watch(cartSyncProvider);

    return MaterialApp.router(
      title: 'FORNEA',
      theme: AppTheme.light(),
      routerConfig: ref.watch(appRouterProvider),
      // La pizza animada al abrir la app, por encima de todas las pantallas.
      builder: (context, child) =>
          LaunchSplash(child: child ?? const SizedBox.shrink()),
    );
  }
}
