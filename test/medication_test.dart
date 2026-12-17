import 'package:flutter_test/flutter_test.dart';
import 'package:medialert_senior/features/medications/domain/medication.dart';

Medication med({List<String> times = const ['08:00', '20:00'], DateTime? start, DateTime? end, int? stock}) => Medication(
      id: 'm1',
      name: 'Losartán 50 mg',
      dose: '1 tableta',
      times: times,
      startDate: start ?? DateTime(2026, 12, 1),
      endDate: end,
      stock: stock,
    );

void main() {
  final day = DateTime(2026, 12, 16);
  final endOfDay = DateTime(2026, 12, 16, 23, 59);

  test('genera las tomas del día en orden', () {
    final doses = dosesBetween([med(times: ['20:00', '08:00']..sort())], {}, day, endOfDay);
    expect(doses.map((d) => d.at.hour), [8, 20]);
  });

  test('no cuenta tomas antes del registro ni después de suspender', () {
    final registeredAt10 = med(start: DateTime(2026, 12, 16, 10));
    expect(dosesBetween([registeredAt10], {}, day, endOfDay).map((d) => d.at.hour), [20]);
    final suspendedAt12 = med(end: DateTime(2026, 12, 16, 12));
    expect(dosesBetween([suspendedAt12], {}, day, endOfDay).map((d) => d.at.hour), [8]);
  });

  test('pendiente hasta 30 minutos, luego omitida (RF16)', () {
    final d = dosesBetween([med()], {}, day, endOfDay).first; // 8:00
    expect(d.status(DateTime(2026, 12, 16, 8, 29)), DoseStatus.pending);
    expect(d.isDue(DateTime(2026, 12, 16, 8, 1)), isTrue);
    expect(d.isDue(DateTime(2026, 12, 16, 7, 59)), isFalse);
    expect(d.status(DateTime(2026, 12, 16, 8, 31)), DoseStatus.missed);
  });

  test('confirmada queda tomada; aplazada no suena hasta el fin del aplazamiento (RF15)', () {
    final at = DateTime(2026, 12, 16, 8);
    final key = doseKey('m1', at);
    final taken = {key: DoseRecord(key: key, medId: 'm1', scheduledAt: at, takenAt: DateTime(2026, 12, 16, 8, 5))};
    final d = dosesBetween([med()], taken, day, endOfDay).first;
    expect(d.status(DateTime(2026, 12, 16, 9)), DoseStatus.taken);
    expect(d.takenOnTime, isTrue);

    final snoozed = {
      key: DoseRecord(key: key, medId: 'm1', scheduledAt: at, snoozes: 3, snoozeUntil: DateTime(2026, 12, 16, 8, 10)),
    };
    final s = dosesBetween([med()], snoozed, day, endOfDay).first;
    expect(s.isDue(DateTime(2026, 12, 16, 8, 5)), isFalse);
    expect(s.isDue(DateTime(2026, 12, 16, 8, 10)), isTrue);
    expect(s.canSnooze, isFalse);
  });

  test('días restantes según existencias (RF11)', () {
    expect(med(stock: 7).daysLeft(), 3); // 2 tomas al día
    expect(med().daysLeft(), isNull);
  });
}
