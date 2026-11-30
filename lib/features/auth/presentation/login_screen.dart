import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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

/// «Acceder» con Google o con correo y contraseña: la misma cuenta que en la web.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final repository = ref.read(authRepositoryProvider);
    if (!_formKey.currentState!.validate()) return;
    if (repository == null) {
      setState(() => _error = authNotConfiguredError);
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await repository.signIn(email: _email.text, password: _password.text);
      // Para que el gestor de contraseñas del sistema ofrezca guardarla. La pantalla la cierra
      // `AuthScaffold` al detectar la sesión.
      TextInput.finishAutofillContext();
    } on AuthException catch (error) {
      if (mounted) setState(() => _error = authErrorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;

    return AuthScaffold(
      title: 'Acceder',
      description: 'Entra para hacer pedidos, ver tu historial y sumar puntos.',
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
                  validator: validateCurrentPassword,
                  textInputAction: TextInputAction.done,
                  onSubmitted: _submit,
                ),
                if (error != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  FormMessage(error, isError: true),
                ],
                const SizedBox(height: AppSpacing.lg),
                FilledButton(
                  onPressed: _busy ? null : _submit,
                  child: Text(_busy ? 'ENTRANDO…' : 'INICIAR SESIÓN'),
                ),
                TextButton(
                  onPressed: () =>
                      context.pushReplacement(AppRoutes.forgotPassword),
                  child: const Text('¿Has olvidado tu contraseña?'),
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
            const Text('¿Aún no tienes cuenta?'),
            TextButton(
              onPressed: () => context.pushReplacement(AppRoutes.register),
              child: const Text('Crear cuenta'),
            ),
          ],
        ),
      ],
    );
  }
}
