import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/theme/app_colors.dart';
import 'package:fornea/core/theme/app_spacing.dart';
import 'package:fornea/core/widgets/section_heading.dart';
import 'package:fornea/features/auth/data/auth_providers.dart';
import 'package:fornea/features/auth/data/auth_repository.dart';
import 'package:fornea/features/auth/presentation/auth_error_message.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Estructura común de las pantallas de acceso: título y texto de la web, aviso si el acceso
/// no está configurado y el formulario.
class AuthScaffold extends ConsumerWidget {
  const AuthScaffold({
    required this.title,
    required this.description,
    required this.children,
    super.key,
  });

  final String title;
  final String description;
  final List<Widget> children;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final configured = ref.watch(authRepositoryProvider) != null;

    // Al entrar (con correo, o al volver de Google con la app ya en otra pantalla del sistema)
    // se cierra la pantalla de acceso y se vuelve a donde se estaba.
    ref.listen(currentUserIdProvider, (previous, next) {
      if (previous != null || next == null) return;
      if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Has iniciado sesión.')));
      context.pop();
    });

    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          children: [
            SectionHeading(title: title, description: description),
            const SizedBox(height: AppSpacing.lg),
            if (!configured) ...[
              const FormMessage(authNotConfiguredError, isError: true),
              const SizedBox(height: AppSpacing.md),
            ],
            ...children,
          ],
        ),
      ),
    );
  }
}

/// Separa el botón de Google del formulario, como en la web.
class OrWithEmailDivider extends StatelessWidget {
  const OrWithEmailDivider({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
    child: Row(
      children: [
        const Expanded(child: Divider()),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Text(
            'o con tu correo',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        const Expanded(child: Divider()),
      ],
    ),
  );
}

/// Campo de contraseña con el botón de mostrar u ocultar.
class PasswordField extends StatefulWidget {
  const PasswordField({
    required this.controller,
    required this.label,
    required this.validator,
    this.hint,
    this.isNew = false,
    this.textInputAction = TextInputAction.next,
    this.onSubmitted,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final FormFieldValidator<String> validator;

  /// Contraseña nueva (registro): el gestor de contraseñas del sistema puede proponer una.
  final bool isNew;
  final TextInputAction textInputAction;
  final VoidCallback? onSubmitted;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      obscureText: _hidden,
      autocorrect: false,
      enableSuggestions: false,
      autofillHints: [
        if (widget.isNew) AutofillHints.newPassword else AutofillHints.password,
      ],
      textInputAction: widget.textInputAction,
      onFieldSubmitted: (_) => widget.onSubmitted?.call(),
      validator: widget.validator,
      decoration: InputDecoration(
        labelText: widget.label,
        helperText: widget.hint,
        suffixIcon: IconButton(
          onPressed: () => setState(() => _hidden = !_hidden),
          icon: Icon(_hidden ? Icons.visibility : Icons.visibility_off),
          tooltip: _hidden ? 'Mostrar contraseña' : 'Ocultar contraseña',
        ),
      ),
    );
  }
}

/// Mensaje dentro de un formulario: error del servidor o confirmación.
class FormMessage extends StatelessWidget {
  const FormMessage(
    this.message, {
    this.isError = false,
    this.title,
    super.key,
  });

  final String message;
  final String? title;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = isError ? theme.colorScheme.error : AppColors.charcoal;
    final title = this.title;

    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: isError
              ? theme.colorScheme.error.withValues(alpha: 0.08)
              : AppColors.creamSoft,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: isError ? theme.colorScheme.error : AppColors.border,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (title != null)
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(color: color),
                ),
              Text(message, style: TextStyle(color: color)),
            ],
          ),
        ),
      ),
    );
  }
}
