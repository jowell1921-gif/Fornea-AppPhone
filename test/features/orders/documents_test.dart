import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fornea/core/network/api_client.dart';
import 'package:fornea/core/network/api_exception.dart';
import 'package:fornea/features/orders/data/document_sharing.dart';
import 'package:fornea/features/orders/domain/order_documents.dart';
import 'package:fornea/features/orders/presentation/widgets/documents_section.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_api.dart';
import '../../helpers/fake_auth.dart';

/// Guarda lo que se iba a compartir en vez de abrir la hoja del sistema.
class _FakeSharing implements DocumentSharing {
  final List<String> shared = [];

  @override
  Future<void> sharePdf(Uint8List bytes, {required String fileName}) async =>
      shared.add(fileName);
}

const String _orderId = '0c5a2b9e-1111-2222-3333-444455556666';
const String _base = '/orders/$_orderId';

Map<String, Object?> _documents({bool withInvoice = false}) => {
  'data': {
    'settled': true,
    'documents': [
      {
        'type': 'RECEIPT',
        'number': 'T-2026-0001',
        'issuedAt': '2026-12-01T19:30:00.000Z',
        'total': '19.00',
      },
      if (withInvoice)
        {
          'type': 'INVOICE',
          'number': 'F-2026-0001',
          'issuedAt': '2026-12-01T19:40:00.000Z',
          'total': '19.00',
        },
    ],
  },
};

void main() {
  test('documentos y datos fiscales con las reglas del servidor', () {
    final documents = OrderDocuments.fromJson(
      _documents(withInvoice: true)['data'],
    );
    expect(documents.settled, isTrue);
    expect(documents.invoice?.number, 'F-2026-0001');

    expect(validateTaxId('12345678z'), isNull);
    expect(validateTaxId('12 3'), isNotNull);
    expect(validateInvoiceName('A'), isNotNull);
    expect(validateFiscalAddress('C/ 1'), isNotNull);
    expect(
      const InvoiceData(
        name: ' Ana ',
        taxId: 'b1234567',
        address: 'Calle Mayor 1',
      ).toJson(),
      {'name': 'Ana', 'taxId': 'B1234567', 'address': 'Calle Mayor 1'},
    );
  });

  test(
    'una descarga fallida traduce el error JSON que llega en bytes',
    () async {
      final adapter = FakeHttpAdapter({
        '$_base/documents/ticket': (
          status: 409,
          body: {
            'error': {'code': 'DOCUMENT_NOT_AVAILABLE', 'message': 'x'},
          },
        ),
      });
      await expectLater(
        ApiClient(fakeDio(adapter)).getBytes('$_base/documents/ticket'),
        throwsA(
          isA<ServerException>().having(
            (error) => error.code,
            'code',
            'DOCUMENT_NOT_AVAILABLE',
          ),
        ),
      );
    },
  );

  Future<(FakeHttpAdapter, _FakeSharing)> pump(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(1080, 2400)
      ..devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    final adapter = FakeHttpAdapter({
      'GET $_base/documents': (status: 200, body: _documents()),
      '$_base/documents/ticket': (status: 200, body: 'PDF'),
      'POST $_base/invoice': (
        status: 201,
        body: {
          'data': {
            'type': 'INVOICE',
            'number': 'F-2026-0001',
            'issuedAt': '2026-12-01T19:40:00.000Z',
            'total': '19.00',
          },
        },
      ),
    });
    final sharing = _FakeSharing();
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          sessionOverride(fakeSession()),
          dioProvider.overrideWithValue(fakeDio(adapter)),
          documentSharingProvider.overrideWithValue(sharing),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: DocumentsSection(orderId: _orderId),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (adapter, sharing);
  }

  testWidgets('descarga el ticket y lo entrega para compartir', (tester) async {
    final (_, sharing) = await pump(tester);

    await tester.tap(find.text('Descargar ticket (PDF)'));
    await tester.pumpAndSettle();

    expect(sharing.shared, ['ticket-0c5a2b9e.pdf']);
  });

  testWidgets('pide la factura con los datos fiscales validados', (
    tester,
  ) async {
    final (adapter, _) = await pump(tester);

    await tester.tap(find.text('Solicitar factura'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('EMITIR FACTURA'));
    await tester.pumpAndSettle();
    expect(find.text('Indica el nombre o la razón social'), findsOneWidget);

    Finder field(String label) => find.widgetWithText(TextFormField, label);
    await tester.enterText(field('Nombre o razón social'), 'Ana Pérez');
    await tester.enterText(field('NIF / CIF'), '12345678z');
    await tester.enterText(field('Dirección fiscal'), 'Calle Mayor 1, Madrid');
    adapter.routes['GET $_base/documents'] = (
      status: 200,
      body: _documents(withInvoice: true),
    );
    await tester.tap(find.text('EMITIR FACTURA'));
    await tester.pumpAndSettle();

    final request = adapter.calls.singleWhere(
      (call) => call.path == '$_base/invoice',
    );
    expect(request.body, containsPair('taxId', '12345678Z'));
    expect(find.text('Descargar factura F-2026-0001'), findsOneWidget);
  });
}
