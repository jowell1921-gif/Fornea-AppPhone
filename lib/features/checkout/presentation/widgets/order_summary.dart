import 'package:fornea/core/formatting/money.dart';
import 'package:fornea/core/theme/app_colors.dart';
import 'package:fornea/core/theme/app_spacing.dart';
import 'package:fornea/features/cart/domain/cart_line.dart';
import 'package:fornea/features/cart/presentation/widgets/cart_totals.dart';
import 'package:fornea/features/checkout/domain/quote.dart';
import 'package:material_ui/material_ui.dart';

/// «Tu pedido»: líneas, importes del servidor, puntos que se sumarán y qué falta para confirmar.
class OrderSummary extends StatelessWidget {
  const OrderSummary({
    required this.lines,
    required this.quote,
    required this.quoteFailed,
    required this.blockers,
    super.key,
  });

  final List<CartLine> lines;
  final Quote? quote;
  final bool quoteFailed;
  final List<String> blockers;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final quote = this.quote;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Tu pedido', style: theme.textTheme.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            for (final line in lines)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${line.item.quantity} × ${line.name}'),
                          if (line.optionSummary.isNotEmpty)
                            Text(
                              line.optionSummary,
                              style: theme.textTheme.bodySmall,
                            ),
                        ],
                      ),
                    ),
                    if (quote?.lineFor(line.item) case final priced?)
                      Text(formatEuro(priced.lineTotal)),
                  ],
                ),
              ),
            const Divider(height: AppSpacing.lg),
            if (quoteFailed)
              Text(
                'No hemos podido calcular el importe. Algún producto puede haber cambiado: '
                'revisa tu pedido.',
                style: TextStyle(color: theme.colorScheme.error),
              )
            else if (quote == null)
              const Text('Calculando importe…')
            else ...[
              CartTotals(quote: quote),
              if (quote.pointsToEarn > 0) ...[
                const SizedBox(height: AppSpacing.sm),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.creamSoft,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    child: Text(
                      'Con este pedido sumarás unos ${quote.pointsToEarn} puntos de '
                      'FORNEA CLUB cuando se complete.',
                    ),
                  ),
                ),
              ],
            ],
            if (blockers.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Semantics(
                label: 'Qué falta para confirmar',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final blocker in blockers)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('• '),
                            Expanded(child: Text(blocker)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
