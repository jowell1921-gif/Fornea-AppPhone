import 'package:fornea/core/formatting/dates.dart';
import 'package:fornea/features/store/domain/store_settings.dart';

/// Minutos desde las 00:00 en formato `13:00`. El cierre a medianoche (1440) se muestra como
/// `00:00`.
String minuteText(int minute) {
  final value = minute % (24 * 60);
  final hours = (value ~/ 60).toString().padLeft(2, '0');
  final minutes = (value % 60).toString().padLeft(2, '0');
  return '$hours:$minutes';
}

String _rangeText(int open, int close) =>
    '${minuteText(open)}–${minuteText(close)}';

/// Horario semanal de lunes a domingo para mostrar: `('martes', '13:00–16:00 y 20:00–23:00')`.
/// Los días sin tramos salen como «Cerrado».
List<({String day, String hours})> weeklySchedule(
  List<OpeningPeriod> periods,
) => [
  for (var day = 1; day <= 7; day++)
    (
      day: weekdayName(day),
      hours: switch ([
        for (final period in periods)
          if (period.dayOfWeek == day)
            _rangeText(period.openMinute, period.closeMinute),
      ]) {
        [] => 'Cerrado',
        final ranges => ranges.join(' y '),
      },
    ),
];

/// Un día especial para mostrar: `('jueves 25 de diciembre', 'Cerrado · Navidad')`.
({String day, String hours}) specialDayText(SpecialDay special) {
  final open = special.openMinute;
  final close = special.closeMinute;
  final hours = special.closed || open == null || close == null
      ? 'Cerrado'
      : _rangeText(open, close);
  final note = special.note;
  return (
    day: formatCalendarDay(special.date),
    hours: note == null || note.isEmpty ? hours : '$hours · $note',
  );
}
