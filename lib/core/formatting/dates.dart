const List<String> _shortMonths = [
  'ene',
  'feb',
  'mar',
  'abr',
  'may',
  'jun',
  'jul',
  'ago',
  'sept',
  'oct',
  'nov',
  'dic',
];

const List<String> _months = [
  'enero',
  'febrero',
  'marzo',
  'abril',
  'mayo',
  'junio',
  'julio',
  'agosto',
  'septiembre',
  'octubre',
  'noviembre',
  'diciembre',
];

/// Días de la semana en el orden ISO de la API (1 = lunes … 7 = domingo).
const List<String> _weekdays = [
  'lunes',
  'martes',
  'miércoles',
  'jueves',
  'viernes',
  'sábado',
  'domingo',
];

/// Fecha corta en español, como la web: `28 nov 2026`.
///
/// La API envía las fechas en UTC (`2026-11-28T18:30:00.000Z`); se muestran en la hora local
/// del móvil. Es solo presentación; la app es solo en español, así que no hace falta el paquete
/// `intl` para esto.
String formatShortDate(DateTime date) {
  final local = date.toLocal();
  return '${local.day} ${_shortMonths[local.month - 1]} ${local.year}';
}

/// Mes y año: `noviembre de 2026` («Cliente desde…»).
String formatMonthYear(DateTime date) {
  final local = date.toLocal();
  return '${_months[local.month - 1]} de ${local.year}';
}

/// Fecha larga en español, como la web: `1 de diciembre de 2026`.
String formatLongDate(DateTime date) {
  final local = date.toLocal();
  return '${local.day} de ${_months[local.month - 1]} de ${local.year}';
}

/// Nombre del día ISO de la API: `1` → `lunes`.
String weekdayName(int isoDay) => _weekdays[(isoDay - 1) % 7];

/// Hora de un instante de la API en la hora del móvil: `20:15`.
String formatTime(DateTime instant) {
  final local = instant.toLocal();
  return '${local.hour.toString().padLeft(2, '0')}:'
      '${local.minute.toString().padLeft(2, '0')}';
}

/// Suma días a una fecha de calendario («2026-11-30» + 1 → «2026-12-01»).
String addCalendarDays(String date, int days) =>
    DateTime.parse('${date}T00:00:00Z')
        .add(Duration(days: days))
        .toIso8601String()
        .substring(0, 10);

/// Fecha de calendario de la API («2026-12-25») en largo: `jueves 25 de diciembre`.
///
/// Es una fecha sin hora (la del local), así que se interpreta tal cual, sin zona horaria.
String formatCalendarDay(String date) {
  final day = DateTime.parse(date);
  return '${weekdayName(day.weekday)} ${day.day} de ${_months[day.month - 1]}';
}
