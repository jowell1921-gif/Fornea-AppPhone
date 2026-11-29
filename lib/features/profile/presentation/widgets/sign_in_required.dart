import 'package:fornea/core/navigation/app_routes.dart';
import 'package:fornea/core/widgets/empty_state.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Lo que ve quien no ha iniciado sesión en una pantalla que la necesita (Perfil, Pedidos).
class SignInRequired extends StatelessWidget {
  const SignInRequired({required this.icon, required this.message, super.key});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: icon,
      title: 'Inicia sesión',
      message: '$message Usa la misma cuenta que en la web.',
      action: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FilledButton(
            onPressed: () => context.push(AppRoutes.login),
            child: const Text('INICIAR SESIÓN'),
          ),
          TextButton(
            onPressed: () => context.push(AppRoutes.register),
            child: const Text('Crear cuenta'),
          ),
        ],
      ),
    );
  }
}
