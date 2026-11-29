import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/network/api_exception.dart';
import 'package:fornea/core/theme/app_spacing.dart';
import 'package:fornea/features/auth/presentation/widgets/auth_form_parts.dart';
import 'package:fornea/features/profile/domain/profile.dart';
import 'package:fornea/features/profile/domain/profile_validators.dart';
import 'package:fornea/features/profile/presentation/me_controller.dart';
import 'package:material_ui/material_ui.dart';

/// Formulario de datos personales, el mismo de la web: sirve para «Completa tus datos» y para
/// «Editar mis datos».
class ProfileForm extends ConsumerStatefulWidget {
  const ProfileForm({
    required this.profile,
    required this.onSaved,
    this.onCancel,
    super.key,
  });

  final Profile profile;
  final VoidCallback onSaved;

  /// Con valor, se muestra «Cancelar» (al editar; al completar no se puede saltar).
  final VoidCallback? onCancel;

  @override
  ConsumerState<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<ProfileForm> {
  final _formKey = GlobalKey<FormState>();
  late final _fullName = TextEditingController(text: widget.profile.fullName);
  late final _username = TextEditingController(
    text: widget.profile.username ?? '',
  );
  late final _phone = TextEditingController(text: widget.profile.phone ?? '');
  late bool _marketing = widget.profile.marketingConsent;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _fullName.dispose();
    _username.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(meProvider.notifier)
          .save(
            ProfileUpdate(
              fullName: _fullName.text,
              username: _username.text,
              phone: _phone.text,
              marketingConsent: _marketing,
            ),
          );
      if (mounted) widget.onSaved();
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = profileSaveErrorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    final onCancel = widget.onCancel;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _fullName,
            textCapitalization: TextCapitalization.words,
            autofillHints: const [AutofillHints.name],
            textInputAction: TextInputAction.next,
            validator: validateProfileFullName,
            decoration: const InputDecoration(labelText: 'Nombre completo'),
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            controller: _username,
            autocorrect: false,
            maxLength: usernameMaxLength,
            autofillHints: const [AutofillHints.username],
            textInputAction: TextInputAction.next,
            validator: validateUsername,
            decoration: const InputDecoration(
              labelText: 'Nombre de usuario',
              helperText:
                  'De $usernameMinLength a $usernameMaxLength caracteres, sin espacios.',
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextFormField(
            initialValue: widget.profile.email,
            enabled: false,
            decoration: const InputDecoration(
              labelText: 'Correo electrónico',
              helperText: 'El correo es el de tu cuenta de acceso y no se puede cambiar aquí.',
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            autofillHints: const [AutofillHints.telephoneNumber],
            textInputAction: TextInputAction.done,
            validator: validatePhone,
            decoration: const InputDecoration(
              labelText: 'Teléfono',
              helperText: 'Lo usamos para avisarte de tus pedidos.',
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          CheckboxListTile(
            value: _marketing,
            onChanged: (value) => setState(() => _marketing = value ?? false),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Quiero recibir ofertas y novedades de FORNEA por correo (opcional). '
              'Puedes retirar el consentimiento cuando quieras.',
            ),
          ),
          if (error != null) ...[
            const SizedBox(height: AppSpacing.md),
            FormMessage(error, isError: true),
          ],
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            onPressed: _busy ? null : _submit,
            child: Text(_busy ? 'GUARDANDO…' : 'GUARDAR CAMBIOS'),
          ),
          if (onCancel != null)
            TextButton(
              onPressed: _busy ? null : onCancel,
              child: const Text('Cancelar'),
            ),
        ],
      ),
    );
  }
}
