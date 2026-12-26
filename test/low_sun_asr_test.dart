import 'package:adhan_dart/adhan_dart.dart';
import 'package:test/test.dart';

void main() {
  test('Asr stays between Dhuhr and Maghrib where the sun barely rises', () {
    final wrong = <String>[];
    for (final method in CalculationMethod.values) {
      if (method is OtherCalculationMethod) continue; // It has no angles.
      for (final madhab in Madhab.values) {
        for (final latitude in [-70.0, 62.0, 66.5, 67.0, 69.65, 75.0]) {
          for (final longitude in [-150.0, 18.96, 170.0]) {
            for (var day = 0; day < 365; day++) {
              final date = DateTime.utc(2026, 1, 1 + day);
              final PrayerTimes times;
              try {
                times = PrayerTimes(
                  coordinates: Coordinates(latitude, longitude),
                  date: date,
                  calculationMethod: method.copyWith(madhab: madhab),
                );
              } on UnsupportedError {
                continue; // No sunrise or sunset to calculate with.
              }
              if (times.asr.isBefore(times.dhuhr) ||
                  times.asr.isAfter(times.maghrib)) {
                wrong.add(
                  '$latitude,$longitude ${method.runtimeType} ${madhab.name} '
                  '$date: ${times.dhuhr} ${times.asr} ${times.maghrib}',
                );
              }
            }
          }
        }
      }
    }
    expect(wrong.take(5), isEmpty);
  });

  test('Asr follows the shadow rule on the flattest days', () {
    // Tromso, 19 January 2026. It was printed at 22:31 UTC, after Maghrib.
    PrayerTimes tromso(int day) => PrayerTimes(
      coordinates: Coordinates(69.65, 18.96),
      date: DateTime.utc(2026, 1, day),
      calculationMethod: CalculationMethod.muslimWorldLeague,
    );
    expect(tromso(19).asr, DateTime.utc(2026, 1, 19, 10, 56));
    // The sun's centre stays below the horizon on the 16th: no true shadow.
    expect(tromso(16).estimatedPrayers, contains(Prayer.asr));
    expect(tromso(21).estimatedPrayers, isNot(contains(Prayer.asr)));
  });

  test('days with a higher sun keep the reference calculation', () {
    PrayerTimes oslo(Map<Prayer, int> adjustments) => PrayerTimes(
      coordinates: Coordinates(59.91, 10.75),
      date: DateTime.utc(2026, 12, 21),
      calculationMethod: CalculationMethod.muslimWorldLeague.copyWith(
        adjustments: adjustments,
      ),
    );
    expect(oslo({}).asr, DateTime.utc(2026, 12, 21, 12, 7));
    // A saved adjustment is the user's choice, also when it passes Dhuhr.
    expect(oslo({Prayer.asr: -60}).asr, DateTime.utc(2026, 12, 21, 11, 7));
  });
}
