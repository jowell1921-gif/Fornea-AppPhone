import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/navigation/app_routes.dart';
import 'package:fornea/core/navigation/main_shell.dart';
import 'package:fornea/core/navigation/not_found_screen.dart';
import 'package:fornea/dev/components_preview_screen.dart';
import 'package:fornea/features/addresses/presentation/address_form_screen.dart';
import 'package:fornea/features/addresses/presentation/addresses_screen.dart';
import 'package:fornea/features/auth/presentation/forgot_password_screen.dart';
import 'package:fornea/features/auth/presentation/login_screen.dart';
import 'package:fornea/features/auth/presentation/register_screen.dart';
import 'package:fornea/features/cart/presentation/cart_screen.dart';
import 'package:fornea/features/catalog/presentation/catalog_screen.dart';
import 'package:fornea/features/catalog/presentation/product_detail/product_detail_screen.dart';
import 'package:fornea/features/checkout/presentation/checkout_screen.dart';
import 'package:fornea/features/home/presentation/home_screen.dart';
import 'package:fornea/features/loyalty/presentation/club_screen.dart';
import 'package:fornea/features/loyalty/presentation/loyalty_history_screens.dart';
import 'package:fornea/features/orders/presentation/order_detail_screen.dart';
import 'package:fornea/features/orders/presentation/orders_screen.dart';
import 'package:fornea/features/profile/presentation/delete_account_screen.dart';
import 'package:fornea/features/profile/presentation/edit_profile_screen.dart';
import 'package:fornea/features/profile/presentation/profile_screen.dart';
import 'package:fornea/features/store/presentation/store_screen.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Rutas de la app. Las pestañas van en un `StatefulShellRoute` (cada una conserva su estado);
/// el resto son pantallas completas. Las que exigen sesión no redirigen: muestran «Inicia
/// sesión» en su sitio, como la web. Es un provider para poder sustituirlo en las pruebas.
final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: AppRoutes.home,
    errorBuilder: (context, state) => const NotFoundScreen(),
    routes: [
      // Cada rama es una pestaña con su propia pila de navegación. `indexedStack` mantiene vivas
      // las pestañas, así que al volver a una conserva su scroll y sus pantallas abiertas.
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            MainShell(navigationShell: navigationShell),
        branches: [
          _tab(AppRoutes.home, const HomeScreen()),
          _tab(AppRoutes.catalog, const CatalogScreen()),
          _tab(AppRoutes.cart, const CartScreen()),
          _tab(AppRoutes.orders, const OrdersScreen()),
          _tab(AppRoutes.profile, const ProfileScreen()),
        ],
      ),
      GoRoute(
        path: AppRoutes.editProfile,
        builder: (context, state) => const EditProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.deleteAccount,
        builder: (context, state) => const DeleteAccountScreen(),
      ),
      GoRoute(
        path: AppRoutes.pointsHistory,
        builder: (context, state) => const PointsHistoryScreen(),
      ),
      GoRoute(
        path: AppRoutes.rewardsHistory,
        builder: (context, state) => const RewardsHistoryScreen(),
      ),
      GoRoute(
        path: AppRoutes.addresses,
        builder: (context, state) => const AddressesScreen(),
      ),
      // «new» antes que «:id»: GoRouter usa la primera ruta que encaja.
      GoRoute(
        path: AppRoutes.newAddress,
        builder: (context, state) => const AddressFormScreen(),
      ),
      GoRoute(
        path: AppRoutes.editAddressPattern,
        builder: (context, state) =>
            AddressFormScreen(addressId: state.pathParameters['id']),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.club,
        builder: (context, state) => const ClubScreen(),
      ),
      GoRoute(
        path: AppRoutes.checkout,
        builder: (context, state) => const CheckoutScreen(),
      ),
      GoRoute(
        path: AppRoutes.orderPattern,
        builder: (context, state) => OrderDetailScreen(
          orderId: state.pathParameters['id']!,
          startPayment: state.uri.queryParameters['pay'] == '1',
        ),
      ),
      GoRoute(
        path: AppRoutes.store,
        builder: (context, state) => const StoreScreen(),
      ),
      GoRoute(
        path: AppRoutes.productPattern,
        builder: (context, state) =>
            ProductDetailScreen(productId: state.pathParameters['id']!),
      ),
      // `kDebugMode` es una constante: en la compilación de publicación esta ruta y su pantalla
      // se eliminan del binario.
      if (kDebugMode)
        GoRoute(
          path: AppRoutes.devComponents,
          builder: (context, state) => const ComponentsPreviewScreen(),
        ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

StatefulShellBranch _tab(String path, Widget screen) => StatefulShellBranch(
  routes: [GoRoute(path: path, builder: (context, state) => screen)],
);
