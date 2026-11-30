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

  /// «El local»: horario, reparto y contacto (pantalla completa).
  static const String store = '/store';

  /// Acceso a la cuenta (pantalla completa).
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';

  /// «Editar mis datos» (pantalla completa).
  static const String editProfile = '/account/edit';

  /// «Mis direcciones» y su formulario (pantalla completa).
  static const String addresses = '/account/addresses';
  static const String newAddress = '/account/addresses/new';
  static const String editAddressPattern = '/account/addresses/:id';
  static String editAddress(String id) =>
      '/account/addresses/${Uri.encodeComponent(id)}';

  /// Solo existe en modo debug.
  static const String devComponents = '/dev/components';
}
