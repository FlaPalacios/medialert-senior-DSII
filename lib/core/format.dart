import 'package:intl/intl.dart';

/// Hora en formato peruano de 12 horas: "8:00 p. m."
String fmtTime(DateTime d) => DateFormat('h:mm a', 'es').format(d);

/// "martes 16 de diciembre"
String fmtDayLong(DateTime d) => DateFormat("EEEE d 'de' MMMM", 'es').format(d);

/// "mar. 16 dic."
String fmtDayShort(DateTime d) => DateFormat('EEE d MMM', 'es').format(d);

/// "Martes 16 de diciembre, 9:00 a. m."
String fmtDateTime(DateTime d) => '${capitalize(fmtDayLong(d))}, ${fmtTime(d)}';

String capitalize(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

bool sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

/// "Hoy", "Mañana" o la fecha corta.
String relativeDay(DateTime d, DateTime now) {
  final diff = dateOnly(d).difference(dateOnly(now)).inDays;
  if (diff == 0) return 'Hoy';
  if (diff == 1) return 'Mañana';
  if (diff == -1) return 'Ayer';
  return capitalize(fmtDayShort(d));
}

/// "08:30" <-> (8, 30)
String hhmm(int h, int m) => '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';

(int, int) parseHhmm(String s) {
  final p = s.split(':');
  return (int.parse(p[0]), int.parse(p[1]));
}

String fmtHhmm(String s) {
  final (h, m) = parseHhmm(s);
  return fmtTime(DateTime(2000, 1, 1, h, m));
}
