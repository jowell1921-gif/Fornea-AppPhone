import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/legal/legal_pages.dart';
import 'package:fornea/core/navigation/app_routes.dart';
import 'package:fornea/core/theme/app_spacing.dart';
import 'package:fornea/features/auth/data/auth_repository.dart';
import 'package:fornea/features/auth/domain/auth_validators.dart';
import 'package:fornea/features/auth/presentation/auth_error_message.dart';
import 'package:fornea/features/auth/presentation/widgets/auth_form_parts.dart';
import 'package:fornea/features/auth/presentation/widgets/google_sign_in_button.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// «Crear cuenta» con Google o con correo, con los mismos campos y reglas que la web.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _acceptPrivacy = false;
  bool _privacyError = false;
  bool _busy = false;
  String? _error;

  /// Correo al que se envió la confirmación; con valor, se muestra «Revisa tu correo».
  String? _pendingConfirmation;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final repository = ref.read(authRepositoryProvider);
    final valid = _formKey.currentState!.validate();
    setState(() => _privacyError = !_acceptPrivacy);
    if (!valid || !_acceptPrivacy) return;
    if (repository == null) {
      setState(() => _error = authNotConfiguredError);
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final signedIn = await repository.signUp(
        fullName: _name.text,
        email: _email.text,
        password: _password.text,
      );
      // Con sesión ya iniciada, `AuthScaffold` cierra la pantalla. Con la confirmación de correo
      // activada (lo normal) no hay sesión hasta pulsar el enlace.
      if (!signedIn && mounted) {
        setState(() => _pendingConfirmation = _email.text.trim());
      }
    } on AuthException catch (error) {
      if (mounted) setState(() => _error = authErrorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pending = _pendingConfirmation;
    if (pending != null) {
      return AuthScaffold(
        title: 'Crear cuenta',
        description: 'Necesitas una cuenta para hacer pedidos y sumar puntos.',
        children: [
          FormMessage(
            title: 'Revisa tu correo',
            'Hemos enviado un enlace de confirmación a $pending. Púlsalo para activar tu '
            'cuenta (se abrirá la web de FORNEA) y después vuelve aquí para iniciar sesión. '
            'Si no lo ves, mira en la carpeta de spam.',
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            onPressed: () => context.pushReplacement(AppRoutes.login),
            child: const Text('IR A INICIAR SESIÓN'),
          ),
        ],
      );
    }

    final error = _error;
    final theme = Theme.of(context);

    return AuthScaffold(
      title: 'Crear cuenta',
      description: 'Necesitas una cuenta para hacer pedidos y sumar puntos.',
      children: [
        const GoogleSignInButton(),
        const OrWithEmailDivider(),
        Form(
          key: _formKey,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  autofillHints: const [AutofillHints.name],
                  textInputAction: TextInputAction.next,
                  validator: validateFullName,
                  decoration: const InputDecoration(
                    labelText: 'Nombre completo',
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  autofillHints: const [AutofillHints.email],
                  textInputAction: TextInputAction.next,
                  validator: validateEmail,
                  decoration: const InputDecoration(
                    labelText: 'Correo electrónico',
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                PasswordField(
                  controller: _password,
                  label: 'Contraseña',
                  hint: 'Mínimo 8 caracteres, con letras y números.',
                  isNew: true,
                  validator: validateNewPassword,
                ),
                const SizedBox(height: AppSpacing.md),
                PasswordField(
                  controller: _confirm,
                  label: 'Repite la contraseña',
                  isNew: true,
                  textInputAction: TextInputAction.done,
                  validator: (value) =>
                      validatePasswordConfirmation(value, _password.text),
                ),
                const SizedBox(height: AppSpacing.sm),
                CheckboxListTile(
                  value: _acceptPrivacy,
                  onChanged: (value) => setState(() {
                    _acceptPrivacy = value ?? false;
                    if (_acceptPrivacy) _privacyError = false;
                  }),
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                  // El enlace abre la política en la web; el resto de la fila marca la casilla.
                  title: const Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text('He leído y acepto la '),
                      LegalLink(
                        page: LegalPage.privacy,
                        label: 'política de privacidad',
                      ),
                      Text('.'),
                    ],
                  ),
                  subtitle: _privacyError
                      ? Text(
                          'Debes aceptar la política de privacidad para crear la cuenta',
                          style: TextStyle(color: theme.colorScheme.error),
                        )
                      : null,
                ),
                if (error != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  FormMessage(error, isError: true),
                ],
                const SizedBox(height: AppSpacing.lg),
                FilledButton(
                  onPressed: _busy ? null : _submit,
                  child: Text(_busy ? 'CREANDO CUENTA…' : 'CREAR CUENTA'),
                ),
              ],
            ),
          ),
        ),
        const Divider(height: AppSpacing.xl),
        // Wrap: con letra grande o pantalla estrecha, el enlace pasa a la línea siguiente.
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text('¿Ya tienes cuenta?'),
            TextButton(
              onPressed: () => context.pushReplacement(AppRoutes.login),
              child: const Text('Iniciar sesión'),
            ),
          ],
        ),
      ],
    );
  }
}
