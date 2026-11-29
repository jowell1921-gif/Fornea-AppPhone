import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/theme/app_spacing.dart';
import 'package:fornea/core/widgets/empty_state.dart';
import 'package:fornea/features/profile/presentation/me_controller.dart';
import 'package:fornea/features/profile/presentation/widgets/profile_form.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// «Editar mis datos», a pantalla completa (más cómodo con el teclado que dentro de Perfil).
class EditProfileScreen extends ConsumerWidget {
  const EditProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(meProvider).value;

    return Scaffold(
      appBar: AppBar(title: const Text('Editar mis datos')),
      body: profile == null
          // Se ha cerrado la sesión mientras tanto (o caducó).
          ? const EmptyState(
              icon: Icons.person_off_outlined,
              title: 'No hay ninguna sesión iniciada',
            )
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                ProfileForm(
                  profile: profile,
                  onCancel: () => context.pop(),
                  onSaved: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Cambios guardados.')),
                    );
                    context.pop();
                  },
                ),
              ],
            ),
    );
  }
}
