import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/navigation/not_found_screen.dart';
import 'package:fornea/core/theme/app_spacing.dart';
import 'package:fornea/core/widgets/loading_view.dart';
import 'package:fornea/features/addresses/domain/address.dart';
import 'package:fornea/features/addresses/domain/address_validators.dart';
import 'package:fornea/features/addresses/presentation/addresses_controller.dart';
import 'package:fornea/features/auth/presentation/widgets/auth_form_parts.dart';
import 'package:fornea/features/profile/presentation/me_controller.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Añadir ([addressId] nulo) o editar una dirección, con los campos y reglas de la web.
class AddressFormScreen extends ConsumerWidget {
  const AddressFormScreen({this.addressId, super.key});

  final String? addressId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final addresses = ref.watch(addressesProvider);
    final id = addressId;

    return switch (addresses) {
      AsyncData(:final value) => switch (id) {
        null => _AddressForm(address: null, isFirst: value.isEmpty),
        _ => switch (value.where((address) => address.id == id).firstOrNull) {
          final address? => _AddressForm(address: address, isFirst: false),
          // Se borró desde la web o el enlace no es de esta cuenta.
          null => const NotFoundScreen(),
        },
      },
      _ => const Scaffold(body: LoadingView()),
    };
  }
}

class _AddressForm extends ConsumerStatefulWidget {
  const _AddressForm({required this.address, required this.isFirst});

  final Address? address;
  final bool isFirst;

  @override
  ConsumerState<_AddressForm> createState() => _AddressFormState();
}

class _AddressFormState extends ConsumerState<_AddressForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _label;
  late final TextEditingController _recipient;
  late final TextEditingController _line1;
  late final TextEditingController _line2;
  late final TextEditingController _postalCode;
  late final TextEditingController _city;
  late final TextEditingController _phone;
  late final TextEditingController _notes;
  late bool _isDefault;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final address = widget.address;
    // Una dirección nueva empieza con el nombre y el teléfono de la cuenta, como en la web.
    final profile = ref.read(meProvider).value;
    _label = TextEditingController(text: address?.label ?? '');
    _recipient = TextEditingController(
      text: address?.recipientName ?? profile?.fullName ?? '',
    );
    _line1 = TextEditingController(text: address?.line1 ?? '');
    _line2 = TextEditingController(text: address?.line2 ?? '');
    _postalCode = TextEditingController(text: address?.postalCode ?? '');
    _city = TextEditingController(text: address?.city ?? '');
    _phone = TextEditingController(
      text: address?.phone ?? profile?.phone ?? '',
    );
    _notes = TextEditingController(text: address?.notes ?? '');
    _isDefault = address?.isDefault ?? widget.isFirst;
  }

  @override
  void dispose() {
    for (final controller in [
      _label,
      _recipient,
      _line1,
      _line2,
      _postalCode,
      _city,
      _phone,
      _notes,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final input = AddressInput(
      label: _label.text,
      recipientName: _recipient.text,
      phone: _phone.text,
      line1: _line1.text,
      line2: _line2.text,
      postalCode: _postalCode.text,
      city: _city.text,
      notes: _notes.text,
      isDefault: _isDefault,
    );
    try {
      final saved = await ref
          .read(addressesProvider.notifier)
          .save(input, id: widget.address?.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Dirección guardada.')));
      // Quien abrió el formulario (por ejemplo, el pedido) recibe el id para elegirla.
      context.pop(saved.id);
    } on Exception catch (error) {
      if (mounted) setState(() => _error = addressErrorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.address != null;
    final error = _error;

    TextFormField field(
      TextEditingController controller,
      String label, {
      String? Function(String?)? validator,
      String? hint,
      TextInputType? keyboard,
      Iterable<String>? autofill,
      List<TextInputFormatter>? formatters,
      int? maxLines = 1,
    }) => TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboard,
      autofillHints: autofill,
      inputFormatters: formatters,
      maxLines: maxLines,
      textInputAction: maxLines == 1
          ? TextInputAction.next
          : TextInputAction.newline,
      decoration: InputDecoration(labelText: label, helperText: hint),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(editing ? 'Editar dirección' : 'Nueva dirección'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: AutofillGroup(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                field(
                  _label,
                  'Nombre de la dirección (opcional)',
                  hint: 'Por ejemplo: Casa o Trabajo.',
                  validator: maxLength(40),
                ),
                const SizedBox(height: AppSpacing.md),
                field(
                  _recipient,
                  'Nombre de quien recibe',
                  validator: validateRecipientName,
                  autofill: const [AutofillHints.name],
                ),
                const SizedBox(height: AppSpacing.md),
                field(
                  _line1,
                  'Calle y número',
                  validator: validateStreet,
                  autofill: const [AutofillHints.streetAddressLine1],
                ),
                const SizedBox(height: AppSpacing.md),
                field(
                  _line2,
                  'Piso, puerta, escalera… (opcional)',
                  validator: maxLength(160),
                  autofill: const [AutofillHints.streetAddressLine2],
                ),
                const SizedBox(height: AppSpacing.md),
                field(
                  _postalCode,
                  'Código postal',
                  validator: validatePostalCode,
                  keyboard: TextInputType.number,
                  autofill: const [AutofillHints.postalCode],
                  formatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(5),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                field(
                  _city,
                  'Ciudad',
                  validator: validateCity,
                  autofill: const [AutofillHints.addressCity],
                ),
                const SizedBox(height: AppSpacing.md),
                field(
                  _phone,
                  'Teléfono de contacto (opcional)',
                  validator: validateOptionalPhone,
                  keyboard: TextInputType.phone,
                  autofill: const [AutofillHints.telephoneNumber],
                ),
                const SizedBox(height: AppSpacing.md),
                field(
                  _notes,
                  'Indicaciones para el repartidor (opcional)',
                  validator: maxLength(300),
                  maxLines: 3,
                ),
                CheckboxListTile(
                  value: _isDefault,
                  onChanged: (value) =>
                      setState(() => _isDefault = value ?? false),
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Usar como dirección predeterminada'),
                ),
                if (error != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  FormMessage(error, isError: true),
                ],
                const SizedBox(height: AppSpacing.md),
                FilledButton(
                  onPressed: _busy ? null : _submit,
                  child: Text(
                    _busy
                        ? 'GUARDANDO…'
                        : editing
                        ? 'GUARDAR DIRECCIÓN'
                        : 'AÑADIR DIRECCIÓN',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
