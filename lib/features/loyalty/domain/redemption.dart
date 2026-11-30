import 'package:fornea/core/network/api_exception.dart';
import 'package:fornea/features/loyalty/domain/loyalty_program.dart';

enum RedemptionStatus {
  available('Disponible'),
  used('Usada'),
  cancelled('Cancelada (puntos devueltos)'),
  expired('Caducada'),
  unknown('—');

  const RedemptionStatus(this.label);

  /// Texto para el cliente, el mismo que la web.
  final String label;

  static RedemptionStatus fromJson(String value) => switch (value) {
    'AVAILABLE' => available,
    'USED' => used,
    'CANCELLED' => cancelled,
    'EXPIRED' => expired,
    _ => unknown,
  };
}

/// Una recompensa canjeada por el cliente (`/loyalty/redemptions`): queda en «Mis recompensas»
/// hasta usarla en un pedido.
class Redemption {
  const Redemption({
    required this.id,
    required this.rewardName,
    required this.pointsSpent,
    required this.status,
    required this.benefit,
    required this.expiresAt,
    this.createdAt,
    this.usedAt,
    this.orderNumber,
  });

  factory Redemption.fromJson(Object? json) => switch (json) {
    {
          'id': final String id,
          'rewardName': final String rewardName,
          'pointsSpent': final int pointsSpent,
          'status': final String status,
          'benefit': final Object? benefit,
          'expiresAt': final String? expiresAt,
        } &&
        final Map<String, Object?> body =>
      Redemption(
        id: id,
        rewardName: rewardName,
        pointsSpent: pointsSpent,
        status: RedemptionStatus.fromJson(status),
        benefit: benefit == null ? null : RewardBenefit.fromJson(benefit),
        expiresAt: expiresAt == null ? null : DateTime.parse(expiresAt),
        createdAt: _date(body['createdAt']),
        usedAt: _date(body['usedAt']),
        orderNumber: switch (body['orderNumber']) {
          final int number => number,
          _ => null,
        },
      ),
    _ => throw const UnexpectedResponseException('Canje no válido'),
  };

  final String id;
  final String rewardName;
  final int pointsSpent;
  final RedemptionStatus status;
  final RewardBenefit? benefit;
  final DateTime? expiresAt;

  /// Cuándo se canjeó y, si ya se usó, cuándo y en qué pedido.
  final DateTime? createdAt;
  final DateTime? usedAt;
  final int? orderNumber;

  static DateTime? _date(Object? value) => switch (value) {
    final String text => DateTime.tryParse(text),
    _ => null,
  };
}
