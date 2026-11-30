import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/formatting/dates.dart';
import 'package:fornea/core/network/api_exception.dart';
import 'package:fornea/core/theme/app_colors.dart';
import 'package:fornea/core/theme/app_spacing.dart';
import 'package:fornea/features/loyalty/domain/loyalty_program.dart';
import 'package:fornea/features/loyalty/domain/points_text.dart';
import 'package:fornea/features/loyalty/domain/redemption.dart';
import 'package:fornea/features/loyalty/presentation/loyalty_providers.dart';
import 'package:fornea/features/loyalty/presentation/redeem_controller.dart';
import 'package:fornea/features/profile/presentation/account_providers.dart';
import 'package:material_ui/material_ui.dart';

/// «Canjear puntos»: las recompensas del club con su botón. El servidor decide si se puede
/// (saldo, existencias); aquí solo se desactiva el botón cuando claramente no llega.
class RedeemRewardsCard extends ConsumerWidget {
  const RedeemRewardsCard({required this.balance, super.key});

  final int balance;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final rewards =
        ref.watch(loyaltyProgramProvider).value?.rewards ?? const [];
    final redeeming = ref.watch(redeemControllerProvider);
    if (rewards.isEmpty) return const SizedBox.shrink();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Canjear puntos', style: theme.textTheme.titleLarge),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Lo que canjees queda en «Mis recompensas» para usarlo al finalizar tu pedido.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            for (final reward in rewards) ...[
              const Divider(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(reward.name, style: theme.textTheme.titleMedium),
                        Text(
                          [
                            pointsText(reward.pointsCost),
                            if (!reward.inStock) 'Agotada de momento',
                          ].join(' · '),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.tomatoDeep,
                          ),
                        ),
                      ],
                    ),
                  ),
                  FilledButton.tonal(
                    onPressed:
                        redeeming != null ||
                            !reward.inStock ||
                            balance < reward.pointsCost
                        ? null
                        : () => _confirmAndRedeem(context, ref, reward),
                    child: Text(
                      redeeming == reward.id ? 'Canjeando…' : 'Canjear',
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _confirmAndRedeem(
    BuildContext context,
    WidgetRef ref,
    Reward reward,
  ) async {
    // Gastar puntos no se puede deshacer desde la app: se pide confirmación antes.
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('¿Canjear «${reward.name}»?'),
        content: Text(
          'Se descontarán ${pointsText(reward.pointsCost)} de tu saldo.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Canjear'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(redeemControllerProvider.notifier).redeem(reward);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Has canjeado «${reward.name}». La encontrarás en «Mis recompensas».',
          ),
        ),
      );
    } on ApiException catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(redeemErrorMessage(error))),
      );
    }
  }
}

/// «Mis recompensas»: las canjeadas que aún se pueden usar.
class MyRewardsCard extends ConsumerWidget {
  const MyRewardsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final redemptions = ref.watch(availableRedemptionsProvider);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Mis recompensas', style: theme.textTheme.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            switch (redemptions) {
              AsyncData(value: []) => const Text(
                'Aún no tienes recompensas canjeadas.',
              ),
              AsyncData(value: final list) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final redemption in list)
                    _RedemptionRow(redemption: redemption, muted: muted),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Podrás aplicarlas al finalizar tu pedido.',
                    style: muted,
                  ),
                ],
              ),
              AsyncError() => const Text(
                'No hemos podido cargar tus recompensas.',
              ),
              _ => const LinearProgressIndicator(),
            },
          ],
        ),
      ),
    );
  }
}

class _RedemptionRow extends StatelessWidget {
  const _RedemptionRow({required this.redemption, required this.muted});

  final Redemption redemption;
  final TextStyle? muted;

  @override
  Widget build(BuildContext context) {
    final expires = redemption.expiresAt;
    final detail = [
      ?benefitText(redemption.benefit),
      if (expires != null) 'Caduca el ${formatShortDate(expires)}',
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          const Icon(Icons.card_giftcard, color: AppColors.tomatoStrong),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(redemption.rewardName),
                if (detail.isNotEmpty) Text(detail.join(' · '), style: muted),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
