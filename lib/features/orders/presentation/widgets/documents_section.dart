import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/formatting/dates.dart';
import 'package:fornea/core/network/api_exception.dart';
import 'package:fornea/core/theme/app_spacing.dart';
import 'package:fornea/features/auth/presentation/widgets/auth_form_parts.dart';
import 'package:fornea/features/orders/data/document_sharing.dart';
import 'package:fornea/features/orders/data/orders_repository.dart';
import 'package:fornea/features/orders/domain/order_documents.dart';
import 'package:fornea/features/orders/presentation/order_error_message.dart';
import 'package:material_ui/material_ui.dart';

/// Documentos de un pedido. Se descartan al cerrar su pantalla.
final orderDocumentsProvider = FutureProvider.autoDispose
    .family<OrderDocuments, String>(
      (ref, id) => ref.watch(ordersRepositoryProvider).fetchDocuments(id),
    );

/// «Ticket y factura» de un pedido cobrado, como en la web: descargar el ticket, descargar la
/// factura o, si aún no existe, pedirla con los datos fiscales.
class DocumentsSection extends ConsumerStatefulWidget {
  const DocumentsSection({required this.orderId, super.key});

  final String orderId;

  @override
  ConsumerState<DocumentsSection> createState() => _DocumentsSectionState();
}

class _DocumentsSectionState extends ConsumerState<DocumentsSection> {
  /// Qué se está haciendo («ticket», «invoice», «request»), para el texto del botón.
  String? _busy;
  String? _error;
  bool _asking = false;

  Future<void> _run(String label, Future<void> Function() action) async {
    setState(() {
      _busy = label;
      _error = null;
    });
    try {
      await action();
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = orderErrorMessage(error));
    } on Exception {
      // Sin espacio o sin app con la que abrir el PDF.
      if (mounted) {
        setState(() => _error = 'No hemos podido abrir el documento.');
      }
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _download(DocumentType type, String fileName) =>
      _run(type.path, () async {
        final bytes = await ref
            .read(ordersRepositoryProvider)
            .downloadDocument(widget.orderId, type);
        await ref
            .read(documentSharingProvider)
            .sharePdf(bytes, fileName: fileName);
      });

  Future<void> _requestInvoice(InvoiceData data) => _run('request', () async {
    await ref
        .read(ordersRepositoryProvider)
        .requestInvoice(widget.orderId, data);
    ref.invalidate(orderDocumentsProvider(widget.orderId));
    if (mounted) setState(() => _asking = false);
  });

  @override
  Widget build(BuildContext context) {
    final documents = ref.watch(orderDocumentsProvider(widget.orderId)).value;
    if (documents == null || !documents.settled) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final invoice = documents.invoice;
    final id = widget.orderId;
    final shortId = id.length > 8 ? id.substring(0, 8) : id;
    final error = _error;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Ticket y factura', style: theme.textTheme.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            if (error != null) ...[
              FormMessage(error, isError: true),
              const SizedBox(height: AppSpacing.sm),
            ],
            OutlinedButton.icon(
              onPressed: _busy == null
                  ? () => _download(DocumentType.ticket, 'ticket-$shortId.pdf')
                  : null,
              icon: const Icon(Icons.receipt_outlined),
              label: Text(
                _busy == 'ticket' ? 'Preparando…' : 'Descargar ticket (PDF)',
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (invoice != null) ...[
              OutlinedButton.icon(
                onPressed: _busy == null
                    ? () => _download(
                        DocumentType.invoice,
                        'factura-$shortId.pdf',
                      )
                    : null,
                icon: const Icon(Icons.description_outlined),
                label: Text(
                  _busy == 'invoice'
                      ? 'Preparando…'
                      : 'Descargar factura ${invoice.number}',
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Factura ${invoice.number} emitida el '
                '${formatShortDate(invoice.issuedAt)}.',
                style: theme.textTheme.bodySmall,
              ),
            ] else if (_asking)
              _InvoiceForm(
                sending: _busy == 'request',
                onSubmit: _requestInvoice,
                onCancel: () => setState(() => _asking = false),
              )
            else
              OutlinedButton(
                onPressed: () => setState(() => _asking = true),
                child: const Text('Solicitar factura'),
              ),
          ],
        ),
      ),
    );
  }
}

class _InvoiceForm extends StatefulWidget {
  const _InvoiceForm({
    required this.sending,
    required this.onSubmit,
    required this.onCancel,
  });

  final bool sending;
  final ValueChanged<InvoiceData> onSubmit;
  final VoidCallback onCancel;

  @override
  State<_InvoiceForm> createState() => _InvoiceFormState();
}

class _InvoiceFormState extends State<_InvoiceForm> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _taxId = TextEditingController();
  final _address = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _taxId.dispose();
    _address.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    widget.onSubmit(
      InvoiceData(name: _name.text, taxId: _taxId.text, address: _address.text),
    );
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _formKey,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'La factura se emite una sola vez y no se puede modificar después: revisa los '
          'datos.',
        ),
        const SizedBox(height: AppSpacing.sm),
        TextFormField(
          controller: _name,
          validator: validateInvoiceName,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(labelText: 'Nombre o razón social'),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextFormField(
          controller: _taxId,
          validator: validateTaxId,
          textCapitalization: TextCapitalization.characters,
          autocorrect: false,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(labelText: 'NIF / CIF'),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextFormField(
          controller: _address,
          validator: validateFiscalAddress,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(labelText: 'Dirección fiscal'),
        ),
        const SizedBox(height: AppSpacing.md),
        FilledButton(
          onPressed: widget.sending ? null : _submit,
          child: Text(widget.sending ? 'EMITIENDO…' : 'EMITIR FACTURA'),
        ),
        TextButton(onPressed: widget.onCancel, child: const Text('Cancelar')),
      ],
    ),
  );
}
