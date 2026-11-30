import 'package:fornea/core/formatting/dates.dart';
import 'package:fornea/core/theme/app_colors.dart';
import 'package:fornea/core/theme/app_spacing.dart';
import 'package:fornea/core/widgets/info_tag.dart';
import 'package:fornea/features/loyalty/domain/loyalty_account.dart';
import 'package:fornea/features/loyalty/domain/points_text.dart';
import 'package:fornea/features/loyalty/domain/redemption.dart';
import 'package:material_ui/material_ui.dart';

/// Un movimiento de puntos: tipo, fecha, pedido y puntos (+ ganados, − gastados).
class PointsMovementTile extends StatelessWidget {
  const PointsMovementTile({required this.movement, super.key});

  final LoyaltyTransaction movement;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final order = movement.orderNumber;
    final points = movement.points;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(movement.type.label),
                Text(
                  [
                    formatShortDate(movement.createdAt),
                    if (order != null) 'Pedido nº $order',
                  ].join(' · '),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Text(
            points > 0 ? '+$points' : '$points',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: points > 0 ? AppColors.tomatoDeep : null,
            ),
          ),
        ],
      ),
    );
  }
}

/// Una recompensa canjeada: nombre, beneficio y fechas. Con [showStatus], también su estado
/// (en el historial, donde aparecen las usadas y caducadas).
class RedemptionTile extends StatelessWidget {
  const RedemptionTile({
    required this.redemption,
    this.showStatus = false,
    super.key,
  });

  final Redemption redemption;
  final bool showStatus;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final created = redemption.createdAt;
    final used = redemption.usedAt;
    final expires = redemption.expiresAt;
    final order = redemption.orderNumber;
    final available = redemption.status == RedemptionStatus.available;
    final detail = [
      ?benefitText(redemption.benefit),
      if (showStatus && created != null)
        'Canjeada el ${formatShortDate(created)}',
      if (used != null)
        'Usada el ${formatShortDate(used)}${order == null ? '' : ' (pedido nº $order)'}',
      if (available && expires != null) 'Caduca el ${formatShortDate(expires)}',
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.card_giftcard,
            color: available ? AppColors.tomatoStrong : theme.disabledColor,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(redemption.rewardName),
                if (detail.isNotEmpty) Text(detail.join(' · '), style: muted),
                if (showStatus) ...[
                  const SizedBox(height: AppSpacing.xs),
                  InfoTag(label: redemption.status.label, outlined: !available),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
