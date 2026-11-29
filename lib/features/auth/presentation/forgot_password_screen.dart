import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/navigation/app_routes.dart';
import 'package:fornea/core/theme/app_spacing.dart';
import 'package:fornea/features/auth/data/auth_repository.dart';
import 'package:fornea/features/auth/domain/auth_validators.dart';
import 'package:fornea/features/auth/presentation/auth_error_message.dart';
import 'package:fornea/features/auth/presentation/widgets/auth_form_parts.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// «Recuperar contraseña»: envía el correo; la contraseña nueva se crea en la web (el enlace de
/// las plantillas de Supabase lleva siempre a la web).
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _busy = false;
  String? _error;
  String? _sentTo;

  @override
  void dispose() {
    _email.dispose();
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
    final email = _email.text.trim();
    try {
      await repository.requestPasswordReset(email);
      if (mounted) setState(() => _sentTo = email);
    } on AuthException catch (error) {
      if (!mounted) return;
      // Como la web: la misma respuesta exista o no la cuenta, salvo fallos que no revelan nada.
      setState(() {
        if (isRevealingSafeResetError(error)) {
          _error = authErrorMessage(error);
        } else {
          _sentTo = email;
        }
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sentTo = _sentTo;
    final error = _error;

    return AuthScaffold(
      title: 'Recuperar contraseña',
      description: 'Te enviaremos un enlace para crear una contraseña nueva.',
      children: [
        if (sentTo != null)
          FormMessage(
            title: 'Revisa tu correo',
            'Si $sentTo tiene una cuenta en FORNEA, recibirás en unos minutos un enlace '
            'para crear una nueva contraseña. Se abrirá la web de FORNEA; después vuelve '
            'aquí e inicia sesión con la contraseña nueva.',
          )
        else
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  autofillHints: const [AutofillHints.email],
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  validator: validateEmail,
                  decoration: const InputDecoration(
                    labelText: 'Correo electrónico',
                  ),
                ),
                if (error != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  FormMessage(error, isError: true),
                ],
                const SizedBox(height: AppSpacing.lg),
                FilledButton(
                  onPressed: _busy ? null : _submit,
                  child: Text(_busy ? 'ENVIANDO…' : 'ENVIAR ENLACE'),
                ),
              ],
            ),
          ),
        const Divider(height: AppSpacing.xl),
        Center(
          child: TextButton(
            onPressed: () => context.pushReplacement(AppRoutes.login),
            child: const Text('Volver a iniciar sesión'),
          ),
        ),
      ],
    );
  }
}
