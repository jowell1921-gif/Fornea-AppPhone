import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/motion/scroll_reveal.dart';
import 'package:fornea/core/theme/app_colors.dart';
import 'package:fornea/core/theme/app_spacing.dart';
import 'package:fornea/core/widgets/section_heading.dart';
import 'package:fornea/features/promotions/data/promotions_repository.dart';
import 'package:fornea/features/promotions/domain/promotion.dart';
import 'package:material_ui/material_ui.dart';

/// «Promociones destacadas» de Inicio, como en la web: las vigentes del servidor (hasta 3). Al
/// tocar una se ve el detalle con el código para copiarlo.
class PromotionsSection extends ConsumerWidget {
  const PromotionsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(promotionsProvider)) {
      AsyncData(:final value) when value.isNotEmpty => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeading(
            eyebrow: 'Ofertas',
            title: 'Promociones destacadas',
          ),
          const SizedBox(height: AppSpacing.md),
          for (final promotion in value.take(3))
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: ScrollReveal(child: _PromotionCard(promotion: promotion)),
            ),
        ],
      ),
      // Sin promociones, o si fallan, Inicio sigue igual: no es imprescindible.
      _ => const SizedBox.shrink(),
    };
  }
}

class _PromotionCard extends StatelessWidget {
  const _PromotionCard({required this.promotion});

  final Promotion promotion;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final badge = promotion.badge;
    final code = promotion.code;

    return Card(
      margin: EdgeInsets.zero,
      color: AppColors.cream,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          showDragHandle: true,
          builder: (_) => _PromotionDetail(promotion: promotion),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (badge != null) ...[
                _Badge(label: badge),
                const SizedBox(height: AppSpacing.sm),
              ],
              Text(
                promotion.name,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (promotion.description.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(promotion.description),
              ],
              if (code != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text.rich(
                  TextSpan(
                    children: [
                      const TextSpan(text: 'Código: '),
                      TextSpan(
                        text: code,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  const Icon(Icons.calendar_today_outlined, size: 16),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      promotion.validity,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, this.onDark = false});

  final String label;
  final bool onDark;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: onDark ? AppColors.gold : AppColors.charcoal,
      borderRadius: BorderRadius.circular(AppRadius.pill),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs / 2,
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium
            ?.copyWith(color: onDark ? AppColors.charcoal : AppColors.cream),
      ),
    ),
  );
}

/// Detalle de la promoción: descripción, código para copiar, condiciones y vigencia.
class _PromotionDetail extends StatefulWidget {
  const _PromotionDetail({required this.promotion});

  final Promotion promotion;

  @override
  State<_PromotionDetail> createState() => _PromotionDetailState();
}

class _PromotionDetailState extends State<_PromotionDetail> {
  bool _copied = false;

  Future<void> _copy(String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (mounted) setState(() => _copied = true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final promotion = widget.promotion;
    final badge = promotion.badge;
    final code = promotion.code;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (badge != null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: _Badge(label: badge, onDark: true),
              ),
            const SizedBox(height: AppSpacing.sm),
            Text(promotion.name, style: theme.textTheme.headlineMedium),
            const SizedBox(height: AppSpacing.sm),
            Text(promotion.description, style: theme.textTheme.bodyLarge),
            const SizedBox(height: AppSpacing.md),
            if (code == null)
              const Text('Esta promoción no necesita código.')
            else ...[
              DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.cream,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: AppColors.border, width: 2),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Row(
                    children: [
                      Expanded(
                        child: SelectableText(
                          code,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            letterSpacing: 2,
                          ),
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: () => _copy(code),
                        icon: Icon(_copied ? Icons.check : Icons.copy),
                        label: Text(_copied ? 'Copiado' : 'Copiar código'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Semantics(
                liveRegion: true,
                child: Text(
                  _copied
                      ? 'Código copiado al portapapeles.'
                      : 'Introdúcelo al hacer tu pedido.',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
            if (promotion.conditions.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Text('Condiciones', style: theme.textTheme.titleMedium),
              for (final condition in promotion.conditions)
                Text('• $condition'),
            ],
            const SizedBox(height: AppSpacing.md),
            Text(promotion.validity, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
