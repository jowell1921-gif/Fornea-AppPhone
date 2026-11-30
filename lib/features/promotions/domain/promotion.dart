import 'package:fornea/core/formatting/dates.dart';
import 'package:fornea/core/network/api_exception.dart';
import 'package:fornea/core/network/json_parsing.dart';

/// Promoción vigente del local (`GET /promotions`, público). Solo se muestra: el descuento lo
/// aplica el servidor al presupuestar y al pedir (con su código, si lo tiene).
class Promotion {
  const Promotion({
    required this.id,
    required this.name,
    required this.description,
    required this.badge,
    required this.code,
    required this.conditions,
    required this.startsAt,
    required this.endsAt,
  });

  factory Promotion.fromJson(Object? json) => switch (json) {
    {
      'id': final String id,
      'name': final String name,
      'description': final String? description,
      'badge': final String? badge,
      'code': final String? code,
      'conditions': final Object? conditions,
      'startsAt': final String? startsAt,
      'endsAt': final String? endsAt,
    } =>
      Promotion(
        id: id,
        name: name,
        description: description ?? '',
        badge: badge,
        code: code,
        conditions: parseStringList(conditions),
        startsAt: startsAt == null ? null : DateTime.parse(startsAt),
        endsAt: endsAt == null ? null : DateTime.parse(endsAt),
      ),
    _ => throw const UnexpectedResponseException('Promoción no válida'),
  };

  final String id;
  final String name;
  final String description;

  /// Etiqueta corta («Bienvenida», «Combo»).
  final String? badge;

  /// Código que hay que escribir al pedir; `null` si se aplica sola.
  final String? code;
  final List<String> conditions;
  final DateTime? startsAt;
  final DateTime? endsAt;

  /// Vigencia con los textos de la web (`validityText`).
  String get validity {
    final starts = startsAt;
    final ends = endsAt;
    if (starts != null && ends != null) {
      return 'Del ${formatLongDate(starts)} al ${formatLongDate(ends)}';
    }
    if (ends != null) return 'Hasta el ${formatLongDate(ends)}';
    if (starts != null) return 'Desde el ${formatLongDate(starts)}';
    return 'Sin fecha de caducidad';
  }
}
