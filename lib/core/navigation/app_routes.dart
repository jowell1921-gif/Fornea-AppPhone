/// Rutas de la app en un único sitio, para no repetir cadenas por el código.
abstract final class AppRoutes {
  static const String home = '/';
  static const String catalog = '/catalog';
  static const String cart = '/cart';
  static const String orders = '/orders';
  static const String profile = '/profile';

  /// Ficha de un producto. Fuera de las pestañas: se abre a pantalla completa, sin la barra
  /// inferior, y se puede abrir desde cualquier pestaña.
  static const String productPattern = '/product/:id';
  static String product(String id) => '/product/${Uri.encodeComponent(id)}';

  /// FORNEA CLUB (pantalla completa, se abre desde Inicio y Perfil).
  static const String club = '/club';

  /// «Finalizar pedido» (pantalla completa, desde el carrito).
  static const String checkout = '/checkout';

  /// Detalle y seguimiento de un pedido (pantalla completa). Con [pay], recién creado con pago
  /// online: abre el pago al entrar.
  static const String orderPattern = '/order/:id';
  static String order(String id, {bool pay = false}) =>
      '/order/${Uri.encodeComponent(id)}${pay ? '?pay=1' : ''}';

  /// «El local»: horario, reparto y contacto (pantalla completa).
  static const String store = '/store';

  /// Acceso a la cuenta (pantalla completa).
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';

  /// «Editar mis datos» (pantalla completa).
  static const String editProfile = '/account/edit';

  /// «Eliminar mi cuenta» (pantalla completa).
  static const String deleteAccount = '/account/delete';

  /// Historiales completos de FORNEA CLUB (pantalla completa).
  static const String pointsHistory = '/account/points';
  static const String rewardsHistory = '/account/rewards';

  /// «Mis direcciones» y su formulario (pantalla completa).
  static const String addresses = '/account/addresses';
  static const String newAddress = '/account/addresses/new';
  static const String editAddressPattern = '/account/addresses/:id';
  static String editAddress(String id) =>
      '/account/addresses/${Uri.encodeComponent(id)}';

  /// Solo existe en modo debug.
  static const String devComponents = '/dev/components';
}
