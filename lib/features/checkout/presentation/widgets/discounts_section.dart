import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/network/api_exception.dart';
import 'package:fornea/core/theme/app_spacing.dart';
import 'package:fornea/features/checkout/presentation/checkout_providers.dart';
import 'package:fornea/features/checkout/presentation/discount_error_message.dart';
import 'package:fornea/features/checkout/presentation/widgets/checkout_step.dart';
import 'package:fornea/features/loyalty/domain/points_text.dart';
import 'package:fornea/features/profile/presentation/account_providers.dart';
import 'package:material_ui/material_ui.dart';

/// Paso 3: código promocional y recompensa de FORNEA CLUB. Los valida y calcula el servidor.
class DiscountsSection extends ConsumerStatefulWidget {
  const DiscountsSection({
    required this.discountError,
    required this.checking,
    super.key,
  });

  /// Rechazo del servidor al cupón o a la recompensa elegidos.
  final ServerException? discountError;

  /// Se está comprobando el descuento.
  final bool checking;

  @override
  ConsumerState<DiscountsSection> createState() => _DiscountsSectionState();
}

class _DiscountsSectionState extends ConsumerState<DiscountsSection> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _apply() {
    ref.read(checkoutDraftProvider.notifier).applyCoupon(_code.text);
    _code.clear();
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(checkoutDraftProvider);
    final controller = ref.read(checkoutDraftProvider.notifier);
    final redemptions = ref.watch(availableRedemptionsProvider).value ?? [];
    final theme = Theme.of(context);
    final errorStyle = TextStyle(color: theme.colorScheme.error);
    final error = widget.discountError;
    final couponError = error != null && isCouponError(error) ? error : null;
    final rewardError = error != null && !isCouponError(error) ? error : null;
    final coupon = draft.couponCode;

    return CheckoutStep(
      number: 3,
      title: 'Descuentos',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (coupon != null)
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Código $coupon'
                    '${widget.checking
                        ? ' · comprobando…'
                        : couponError == null
                        ? ' aplicado'
                        : ''}',
                  ),
                ),
                OutlinedButton(
                  onPressed: controller.removeCoupon,
                  child: const Text('Quitar código'),
                ),
              ],
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    controller: _code,
                    textCapitalization: TextCapitalization.characters,
                    autocorrect: false,
                    inputFormatters: [LengthLimitingTextInputFormatter(32)],
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _apply(),
                    decoration: const InputDecoration(
                      labelText: '¿Tienes un código promocional?',
                      helperText: 'Por ejemplo, BIENVENIDO10.',
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: ListenableBuilder(
                    listenable: _code,
                    builder: (context, _) => OutlinedButton(
                      onPressed: _code.text.trim().isEmpty ? null : _apply,
                      child: const Text('Aplicar'),
                    ),
                  ),
                ),
              ],
            ),
          if (couponError != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(discountErrorMessage(couponError), style: errorStyle),
          ],
          const SizedBox(height: AppSpacing.lg),
          Text('Recompensas FORNEA CLUB', style: theme.textTheme.titleSmall),
          const SizedBox(height: AppSpacing.sm),
          if (redemptions.isEmpty)
            const Text(
              'No tienes recompensas disponibles. Canjea tus puntos desde tu Perfil.',
            )
          else
            RadioGroup<String>(
              // «No usar ninguna» se representa con la cadena vacía.
              groupValue: draft.redemptionId ?? '',
              onChanged: (id) => controller.selectRedemption(
                id == null || id.isEmpty ? null : id,
              ),
              child: Column(
                children: [
                  CheckoutChoice(
                    value: '',
                    selected: draft.redemptionId == null,
                    title: 'No usar ninguna',
                  ),
                  for (final redemption in redemptions)
                    CheckoutChoice(
                      value: redemption.id,
                      selected: redemption.id == draft.redemptionId,
                      title: redemption.rewardName,
                      subtitle: switch (benefitText(redemption.benefit)) {
                        final text? => Text(text),
                        null => null,
                      },
                    ),
                ],
              ),
            ),
          if (rewardError != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(discountErrorMessage(rewardError), style: errorStyle),
          ],
        ],
      ),
    );
  }
}
