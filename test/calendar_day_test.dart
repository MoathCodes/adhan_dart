import 'package:adhan_dart/adhan_dart.dart';
import 'package:test/test.dart';

/// These use the computer's own timezone, because that is what a plain
/// `DateTime` does. Run them with `TZ=Europe/Berlin` to cover clock changes.
void main() {
  test('addDays from midnight always reaches the next calendar day', () {
    // The hour can differ where a clock change skips midnight itself.
    (int, int, int) ymd(DateTime date) => (date.year, date.month, date.day);
    for (var day = 0; day < 365; day++) {
      final date = DateTime(2026, 1, 1 + day);
      expect(ymd(date.addDays(1)), ymd(DateTime(2026, 1, 2 + day)));
      expect(ymd(date.addDays(-1)), ymd(DateTime(2026, 1, day)));
    }
    expect(DateTime.utc(2026, 12, 31).addDays(1), DateTime.utc(2027));
  });

  test('the time of day in the date does not change the prayer times', () {
    for (var day = 0; day < 365; day++) {
      PrayerTimes at(int hour) => PrayerTimes(
        date: DateTime(2026, 1, 1 + day, hour),
        coordinates: Coordinates(52.52, 13.405),
        calculationMethod: CalculationMethod.muslimWorldLeague,
      );
      final midnight = at(0);
      final noon = at(12);
      final late = at(23);
      for (final prayer in Prayer.values) {
        expect(midnight.timeForPrayer(prayer), noon.timeForPrayer(prayer));
        expect(late.timeForPrayer(prayer), noon.timeForPrayer(prayer));
      }
    }
  });
}
