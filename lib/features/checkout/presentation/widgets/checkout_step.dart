import 'package:fornea/core/theme/app_colors.dart';
import 'package:fornea/core/theme/app_spacing.dart';
import 'package:material_ui/material_ui.dart';

/// Un paso numerado del pedido, como en la web (círculo carbón con el número y título).
class CheckoutStep extends StatelessWidget {
  const CheckoutStep({
    required this.number,
    required this.title,
    required this.child,
    super.key,
  });

  final int number;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Row(
                children: [
                  ExcludeSemantics(
                    child: CircleAvatar(
                      radius: 16,
                      backgroundColor: AppColors.charcoal,
                      foregroundColor: AppColors.cream,
                      child: Text('$number'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(title, style: theme.textTheme.titleLarge),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            child,
          ],
        ),
      ),
    );
  }
}

/// Opción seleccionable con borde, para los grupos de opciones del pedido. Va dentro de un
/// `RadioGroup<T>`, que decide cuál está marcada.
class CheckoutChoice<T> extends StatelessWidget {
  const CheckoutChoice({
    required this.value,
    required this.selected,
    required this.title,
    this.subtitle,
    this.enabled = true,
    super.key,
  });

  final T value;
  final bool selected;
  final String title;
  final Widget? subtitle;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
    child: RadioListTile<T>(
      value: value,
      enabled: enabled,
      title: Text(title),
      subtitle: subtitle,
      selected: selected,
      tileColor: selected ? AppColors.creamSoft : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(
          color: selected ? AppColors.tomatoStrong : AppColors.border,
        ),
      ),
    ),
  );
}
