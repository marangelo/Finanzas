import 'package:intl/intl.dart';

/// Frecuencias de los gastos recurrentes.
enum Frequency {
  weekly('weekly', 'Cada semana'),
  biweekly('biweekly', 'Cada quincena (1 y 16)'),
  monthly('monthly', 'Cada mes'),
  bimonthly('bimonthly', 'Cada 2 meses'),
  quarterly('quarterly', 'Cada 3 meses'),
  yearly('yearly', 'Cada año');

  const Frequency(this.code, this.label);

  final String code;
  final String label;

  /// Cuántas veces ocurre en un mes, en promedio (para llevarlo a mensual).
  double get perMonth => switch (this) {
    Frequency.weekly => 52 / 12,
    Frequency.biweekly => 2,
    Frequency.monthly => 1,
    Frequency.bimonthly => 1 / 2,
    Frequency.quarterly => 1 / 3,
    Frequency.yearly => 1 / 12,
  };

  static Frequency fromCode(String code) =>
      Frequency.values.firstWhere((f) => f.code == code, orElse: () => Frequency.monthly);
}

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

int daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

/// Suma meses respetando el día deseado (31 → 28/29/30 si el mes es corto).
DateTime addMonthsClamped(DateTime d, int months, int day) {
  final base = DateTime(d.year, d.month + months, 1);
  final clamped = day.clamp(1, daysInMonth(base.year, base.month));
  return DateTime(base.year, base.month, clamped);
}

/// Primera fecha válida a partir de la fecha de inicio. En quincenal solo
/// valen los días 1 y 16.
DateTime alignStart(Frequency f, DateTime start) {
  final d = dateOnly(start);
  if (f != Frequency.biweekly) return d;
  if (d.day == 1 || d.day == 16) return d;
  if (d.day < 16) return DateTime(d.year, d.month, 16);
  return DateTime(d.year, d.month + 1, 1);
}

/// Siguiente vencimiento después de [current].
DateTime nextDue(Frequency f, DateTime current, int dayOfMonth) {
  final d = dateOnly(current);
  switch (f) {
    case Frequency.weekly:
      return DateTime(d.year, d.month, d.day + 7);
    case Frequency.biweekly:
      return d.day < 16 ? DateTime(d.year, d.month, 16) : DateTime(d.year, d.month + 1, 1);
    case Frequency.monthly:
      return addMonthsClamped(d, 1, dayOfMonth);
    case Frequency.bimonthly:
      return addMonthsClamped(d, 2, dayOfMonth);
    case Frequency.quarterly:
      return addMonthsClamped(d, 3, dayOfMonth);
    case Frequency.yearly:
      return addMonthsClamped(d, 12, dayOfMonth);
  }
}

/// Próxima fecha (hoy incluido) que cae en el día [day] del mes. Se usa para
/// mostrar el próximo corte y la próxima fecha límite de pago de una tarjeta.
DateTime nextDayOfMonth(int day, [DateTime? from]) {
  final today = dateOnly(from ?? DateTime.now());
  final thisMonth = DateTime(today.year, today.month, day.clamp(1, daysInMonth(today.year, today.month)));
  if (!thisMonth.isBefore(today)) return thisMonth;
  return addMonthsClamped(today, 1, day);
}

/// Días entre hoy y [due]. Negativo = vencido.
int daysUntil(DateTime due, [DateTime? now]) {
  final a = dateOnly(now ?? DateTime.now());
  final b = dateOnly(due);
  return DateTime.utc(b.year, b.month, b.day).difference(DateTime.utc(a.year, a.month, a.day)).inDays;
}

enum Light { green, yellow, red }

Light lightFor(int days, int warnDays) {
  if (days < 0) return Light.red;
  if (days <= warnDays) return Light.yellow;
  return Light.green;
}

String daysText(int days) {
  if (days < 0) {
    final n = -days;
    return n == 1 ? 'Vencido hace 1 día' : 'Vencido hace $n días';
  }
  if (days == 0) return 'Vence hoy';
  if (days == 1) return 'Falta 1 día';
  return 'Faltan $days días';
}

final DateFormat fmtDate = DateFormat('dd/MM/yyyy', 'es');
final DateFormat fmtDateShort = DateFormat('dd MMM', 'es');
final DateFormat fmtDateLong = DateFormat("EEEE d 'de' MMMM, yyyy", 'es');
final DateFormat fmtTime = DateFormat('hh:mm a', 'es');
final DateFormat fmtDateTime = DateFormat('dd/MM/yyyy hh:mm a', 'es');

DateTime startOfMonth(DateTime d) => DateTime(d.year, d.month, 1);
DateTime endOfDay(DateTime d) => DateTime(d.year, d.month, d.day, 23, 59, 59, 999);

/// Texto corto del vencimiento: "Hoy", "Mañana", "En 5 días", "Vencido hace 2 días".
String relativeDue(int days) {
  if (days < 0) return days == -1 ? 'Vencido ayer' : 'Vencido hace ${-days} días';
  if (days == 0) return 'Hoy';
  if (days == 1) return 'Mañana';
  return 'En $days días';
}

DateTime endOfMonth(DateTime d) => DateTime(d.year, d.month + 1, 1).subtract(const Duration(milliseconds: 1));

/// Rango actual de un presupuesto: el mes completo, o la quincena
/// (1 al 15 / 16 a fin de mes) que contiene [now].
(DateTime, DateTime) periodRange({required bool biweekly, required DateTime now}) {
  if (!biweekly) return (startOfMonth(now), endOfMonth(now));
  if (now.day <= 15) return (startOfMonth(now), endOfDay(DateTime(now.year, now.month, 15)));
  return (DateTime(now.year, now.month, 16), endOfMonth(now));
}
