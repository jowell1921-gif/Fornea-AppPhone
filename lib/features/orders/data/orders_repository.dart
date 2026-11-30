import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/network/api_client.dart';
import 'package:fornea/core/network/api_exception.dart';
import 'package:fornea/core/network/json_parsing.dart';
import 'package:fornea/features/checkout/domain/order_request.dart';
import 'package:fornea/features/orders/domain/order_detail.dart';
import 'package:fornea/features/orders/domain/order_documents.dart';
import 'package:fornea/features/orders/domain/order_summary.dart';

final ordersRepositoryProvider = Provider<OrdersRepository>(
  (ref) => OrdersRepository(ref.watch(apiClientProvider)),
);

/// Pedidos del cliente con sesión.
class OrdersRepository {
  const OrdersRepository(this._api);

  /// El máximo que admite la API por página.
  static const int maxPageSize = 50;

  final ApiClient _api;

  /// Los pedidos más recientes (`GET /orders/me`) y cuántos tiene en total.
  Future<({List<OrderSummary> orders, int total})> fetchMyOrders({
    int limit = maxPageSize,
  }) async {
    final page = await _api.getPage('/orders/me', page: 1, pageSize: limit);
    return (
      orders: parseList(page.data, OrderSummary.fromJson),
      total: page.total,
    );
  }

  /// Una página del historial de pedidos, del más reciente al más antiguo.
  Future<({List<OrderSummary> items, int total})> fetchOrdersPage(
    int page, {
    required int pageSize,
  }) async {
    final result = await _api.getPage(
      '/orders/me',
      page: page,
      pageSize: pageSize,
    );
    return (
      items: parseList(result.data, OrderSummary.fromJson),
      total: result.total,
    );
  }

  /// Crea el pedido. [idempotencyKey] identifica este intento: si se repite con la misma clave y
  /// el mismo contenido (doble toque, reintento sin red), el servidor devuelve el pedido ya creado
  /// en vez de crear otro.
  Future<OrderDetail> create(
    OrderRequest request, {
    required String idempotencyKey,
  }) async => OrderDetail.fromJson(
    await _api.post(
      '/orders',
      body: request.toJson(),
      headers: {'Idempotency-Key': idempotencyKey},
    ),
  );

  Future<OrderDetail> fetch(String id) async =>
      OrderDetail.fromJson(await _api.get(_path(id)));

  /// Solo mientras el local no lo haya aceptado; si no, `409 CANNOT_CANCEL`.
  Future<OrderDetail> cancel(String id) async =>
      OrderDetail.fromJson(await _api.post('${_path(id)}/cancel'));

  /// Abre (o reutiliza) la sesión de pago de Stripe del pedido y devuelve su página segura.
  /// Pagar allí no marca nada en la app: el servidor confirma el pago por el webhook de Stripe.
  Future<Uri> startPayment(String id) async {
    final data = await _api.post('${_path(id)}/payment-session');
    return switch (data) {
      // Solo se abre una página segura (https).
      {'url': final String url} when Uri.tryParse(url)?.scheme == 'https' =>
        Uri.parse(url),
      _ => throw const UnexpectedResponseException('Pago no válido'),
    };
  }

  Future<OrderDocuments> fetchDocuments(String id) async =>
      OrderDocuments.fromJson(await _api.get('${_path(id)}/documents'));

  /// El PDF del ticket o de la factura. Solo del propio pedido y si ya está cobrado; si no,
  /// `409 DOCUMENT_NOT_AVAILABLE`.
  Future<Uint8List> downloadDocument(String id, DocumentType type) =>
      _api.getBytes('${_path(id)}/documents/${type.path}');

  /// Emite la factura con los datos fiscales del cliente.
  Future<void> requestInvoice(String id, InvoiceData data) =>
      _api.post('${_path(id)}/invoice', body: data.toJson());

  static String _path(String id) => '/orders/${Uri.encodeComponent(id)}';
}
