import 'package:adhan_dart/adhan_dart.dart';
import 'package:test/test.dart';

void main() {
  const places = {
    'Makkah': (21.4225, 39.8262),
    'London': (51.5074, -0.1278),
    'Oslo': (59.9139, 10.7522),
  };

  test('a fixed isha interval holds under every high-latitude rule', () {
    for (final MapEntry(key: name, value: (lat, lng)) in places.entries) {
      for (final method in [CalculationMethod.ummAlQura, CalculationMethod.qatar]) {
        for (final rule in HighLatitudeRule.values) {
          for (var day = 0; day < 365; day += 5) {
            final times = PrayerTimes(
              coordinates: Coordinates(lat, lng),
              date: DateTime.utc(2026, 1, 1 + day),
              calculationMethod: method.copyWith(highLatitudeRule: rule),
              roundToMinutes: false,
            );
            final reason = '$name ${method.runtimeType} $rule day $day';
            expect(
              times.isha.difference(times.sunset).inMinutes,
              method.ishaInterval,
              reason: reason,
            );
            expect(times.estimatedPrayers, isNot(contains(Prayer.isha)));
          }
        }
      }
    }
  });

  test('angle-based isha still uses the high-latitude rule', () {
    final times = PrayerTimes(
      coordinates: Coordinates(51.5074, -0.1278),
      date: DateTime.utc(2026, 6, 21),
      calculationMethod: CalculationMethod.muslimWorldLeague,
    );
    expect(times.estimatedPrayers, contains(Prayer.isha));
  });

  test('validate accepts every preset except the empty one', () {
    for (final method in CalculationMethod.values) {
      if (method == CalculationMethod.other) {
        expect(method.validate, throwsArgumentError);
      } else {
        method.validate();
      }
    }
    expect(
      CalculationMethod.egyptian.copyWith(fajrAngle: 45).validate,
      throwsArgumentError,
    );
    expect(
      CalculationMethod.egyptian.copyWith(fajrAngle: double.nan).validate,
      throwsArgumentError,
    );
  });

  test('dayOfYear counts calendar days', () {
    // Run with TZ=Europe/London as well: local midnights shift in summer.
    for (var i = 0; i < 365; i++) {
      expect(DateTime(2026, 1, 1 + i).dayOfYear, i + 1);
      expect(DateTime(2026, 1, 1 + i, 23, 59).dayOfYear, i + 1);
    }
  });
}
