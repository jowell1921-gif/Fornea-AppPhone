import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/formatting/dates.dart';
import 'package:fornea/core/theme/app_spacing.dart';
import 'package:fornea/features/checkout/domain/checkout_draft.dart';
import 'package:fornea/features/checkout/domain/checkout_rules.dart';
import 'package:fornea/features/checkout/presentation/checkout_providers.dart';
import 'package:fornea/features/checkout/presentation/widgets/checkout_step.dart';
import 'package:fornea/features/store/domain/order_options.dart';
import 'package:fornea/features/store/domain/store_settings.dart';
import 'package:fornea/features/store/presentation/store_providers.dart';
import 'package:material_ui/material_ui.dart';

/// Paso 2: «lo antes posible» (si el local está abierto) o una hora de las que ofrece el
/// servidor, hasta `maxAdvanceDays` días por delante. Como la web.
class ScheduleSection extends ConsumerWidget {
  const ScheduleSection({required this.store, required this.type, super.key});

  final StoreSettings store;
  final OrderType type;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(checkoutDraftProvider);
    final controller = ref.read(checkoutDraftProvider.notifier);
    final today = ref.watch(storeSlotsProvider((type: type, date: null)));

    return CheckoutStep(
      number: 2,
      title: type == OrderType.pickup
          ? '¿Cuándo lo recoges?'
          : '¿Cuándo lo recibes?',
      child: switch (today) {
        AsyncError() => Text(
          'No hemos podido cargar los horarios. Desliza hacia abajo para reintentar.',
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
        AsyncData(value: final first) => Builder(
          builder: (context) {
            final asap = first.asapAvailable;
            final slotMode = isSlotMode(draft, asapAvailable: asap);
            final schedule = switch (draft.schedule) {
              final SlotSchedule slot => slot,
              AsapSchedule() => const SlotSchedule(),
            };

            return RadioGroup<bool>(
              groupValue: slotMode,
              onChanged: (wantsSlot) => controller.setSchedule(
                wantsSlot ?? false
                    ? SlotSchedule(date: first.date)
                    : const AsapSchedule(),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CheckoutChoice(
                    value: false,
                    selected: !slotMode,
                    enabled: asap,
                    title: 'Lo antes posible',
                    subtitle: Text(
                      asap
                          ? 'Unos ${store.leadMinutes(type)} minutos'
                          : 'El local está cerrado ahora: elige una hora.',
                    ),
                  ),
                  CheckoutChoice(
                    value: true,
                    selected: slotMode,
                    title: 'Elegir una hora',
                  ),
                  if (slotMode)
                    _SlotPicker(
                      type: type,
                      today: first.date,
                      maxAdvanceDays: store.maxAdvanceDays,
                      schedule: schedule,
                      onChanged: controller.setSchedule,
                    ),
                ],
              ),
            );
          },
        ),
        _ => const Text('Cargando horarios…'),
      },
    );
  }
}

class _SlotPicker extends ConsumerWidget {
  const _SlotPicker({
    required this.type,
    required this.today,
    required this.maxAdvanceDays,
    required this.schedule,
    required this.onChanged,
  });

  final OrderType type;
  final String today;
  final int maxAdvanceDays;
  final SlotSchedule schedule;
  final ValueChanged<CheckoutSchedule> onChanged;

  String _dayLabel(String day) {
    if (day == today) return 'Hoy';
    if (day == addCalendarDays(today, 1)) return 'Mañana';
    final label = formatCalendarDay(day);
    return '${label[0].toUpperCase()}${label.substring(1)}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final date = schedule.date ?? today;
    final slots = ref.watch(
      storeSlotsProvider((type: type, date: date == today ? null : date)),
    );
    final days = [
      for (var offset = 0; offset <= maxAdvanceDays; offset++)
        addCalendarDays(today, offset),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final day in days)
              ChoiceChip(
                label: Text(_dayLabel(day)),
                selected: day == date,
                onSelected: (_) => onChanged(SlotSchedule(date: day)),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        switch (slots) {
          AsyncData(value: final value) when value.slots.isEmpty => const Text(
            'No hay horas disponibles este día.',
          ),
          AsyncData(:final value) => Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final slot in value.slots)
                ChoiceChip(
                  label: Text(formatTime(slot)),
                  selected: slot == schedule.slot,
                  onSelected: (_) =>
                      onChanged(SlotSchedule(date: date, slot: slot)),
                ),
            ],
          ),
          AsyncError() => Text(
            'No hemos podido cargar las horas de este día.',
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
          _ => const Text('Cargando horas…'),
        },
      ],
    );
  }
}
