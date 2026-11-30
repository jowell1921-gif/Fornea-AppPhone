import 'package:fornea/core/network/api_exception.dart';
import 'package:fornea/core/network/json_parsing.dart';

/// Ticket o factura de un pedido. En las rutas de descarga se llaman `ticket` e `invoice`.
enum DocumentType {
  ticket('RECEIPT', 'ticket'),
  invoice('INVOICE', 'invoice');

  const DocumentType(this.apiValue, this.path);

  final String apiValue;

  /// Segmento de la ruta de descarga (`/documents/ticket`).
  final String path;

  static DocumentType? fromJson(String value) => switch (value) {
    'RECEIPT' => ticket,
    'INVOICE' => invoice,
    _ => null,
  };
}

/// Documentos de un pedido (`GET /orders/{id}/documents`). Solo hay documentos cuando el pedido
/// está cobrado (`settled`); el ticket se emite al pedirlo y la factura hay que solicitarla.
class OrderDocuments {
  const OrderDocuments({required this.settled, required this.issued});

  factory OrderDocuments.fromJson(Object? json) => switch (json) {
    {'settled': final bool settled, 'documents': final Object? documents} =>
      OrderDocuments(
        settled: settled,
        issued: [
          for (final document in parseList(documents, IssuedDocument.fromJson))
            ?document,
        ],
      ),
    _ => throw const UnexpectedResponseException('Documentos no válidos'),
  };

  final bool settled;
  final List<IssuedDocument> issued;

  IssuedDocument? get invoice => issued
      .where((document) => document.type == DocumentType.invoice)
      .firstOrNull;
}

class IssuedDocument {
  const IssuedDocument({
    required this.type,
    required this.number,
    required this.issuedAt,
  });

  /// `null` para un tipo que esta versión de la app no conoce (se ignora).
  static IssuedDocument? fromJson(Object? json) => switch (json) {
    {
      'type': final String type,
      'number': final String number,
      'issuedAt': final String issuedAt,
    } =>
      switch (DocumentType.fromJson(type)) {
        final type? => IssuedDocument(
          type: type,
          number: number,
          issuedAt: DateTime.parse(issuedAt),
        ),
        null => null,
      },
    _ => throw const UnexpectedResponseException('Documento no válido'),
  };

  final DocumentType type;
  final String number;
  final DateTime issuedAt;
}

/// Datos fiscales para pedir una factura (se emite una sola vez y no se puede modificar).
class InvoiceData {
  const InvoiceData({
    required this.name,
    required this.taxId,
    required this.address,
  });

  final String name;
  final String taxId;
  final String address;

  Map<String, Object?> toJson() => {
    'name': name.trim(),
    'taxId': taxId.trim().toUpperCase(),
    'address': address.trim(),
  };
}

/// Reglas del servidor para los datos fiscales (`invoiceRequestSchema`).
String? validateInvoiceName(String? value) {
  final name = value?.trim() ?? '';
  if (name.length < 2) return 'Indica el nombre o la razón social';
  if (name.length > 120) return 'Máximo 120 caracteres';
  return null;
}

final RegExp _taxIdPattern = RegExp(r'^[A-Z0-9-]{5,20}$');

String? validateTaxId(String? value) =>
    _taxIdPattern.hasMatch(value?.trim().toUpperCase() ?? '')
    ? null
    : 'Introduce un NIF/CIF válido (letras, números y guiones)';

String? validateFiscalAddress(String? value) {
  final address = value?.trim() ?? '';
  if (address.length < 5) return 'Indica la dirección fiscal';
  if (address.length > 200) return 'Máximo 200 caracteres';
  return null;
}
