import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/navigation/app_routes.dart';
import 'package:fornea/core/theme/app_spacing.dart';
import 'package:fornea/features/auth/presentation/widgets/auth_form_parts.dart';
import 'package:fornea/features/profile/domain/account_deletion.dart';
import 'package:fornea/features/profile/presentation/account_deletion_controller.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// «Eliminar mi cuenta»: explica qué se borra y qué se conserva, y pide escribir ELIMINAR.
/// Lo exigen Google Play y App Store.
class DeleteAccountScreen extends ConsumerStatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  ConsumerState<DeleteAccountScreen> createState() =>
      _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends ConsumerState<DeleteAccountScreen> {
  final _confirmation = TextEditingController();
  bool _pending = false;
  String? _error;

  @override
  void dispose() {
    _confirmation.dispose();
    super.dispose();
  }

  bool get _confirmed => _confirmation.text.trim() == deleteAccountConfirmation;

  Future<void> _delete() async {
    setState(() {
      _pending = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    try {
      await ref.read(accountDeletionProvider).delete();
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _pending = false;
        _error = accountDeletionErrorMessage(error);
      });
      return;
    }
    router.go(AppRoutes.home);
    messenger.showSnackBar(
      const SnackBar(content: Text('Tu cuenta se ha eliminado.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Eliminar mi cuenta')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Text(
            'Esta acción no se puede deshacer. Esto es lo que pasará:',
            style: textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final effect in accountDeletionEffects)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const ExcludeSemantics(child: Text('•  ')),
                  Expanded(child: Text(effect)),
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _confirmation,
            enabled: !_pending,
            autocorrect: false,
            enableSuggestions: false,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(
              labelText: 'Escribe $deleteAccountConfirmation para confirmar',
            ),
            onChanged: (_) => setState(() {}),
          ),
          if (_error case final error?) ...[
            const SizedBox(height: AppSpacing.md),
            FormMessage(error, isError: true),
          ],
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: _confirmed && !_pending ? _delete : null,
            child: Text(_pending ? 'Eliminando…' : 'ELIMINAR MI CUENTA'),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton(
            onPressed: _pending ? null : () => context.pop(),
            child: const Text('Cancelar'),
          ),
        ],
      ),
    );
  }
}
