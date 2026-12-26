import 'dart:math';

import 'package:adhan_dart/src/astronomical.dart';
import 'package:adhan_dart/src/coordinates.dart';
import 'package:adhan_dart/src/solar_coordinates.dart';
import 'package:adhan_dart/src/extensions.dart';

class SolarTime {
  late Coordinates observer;
  late SolarCoordinates solar;
  late SolarCoordinates prevSolar;
  late SolarCoordinates nextSolar;

  double? approxTransit;
  late double transit;
  late double sunrise;
  late double sunset;

  SolarTime(DateTime date, Coordinates coordinates) {
    double julianDay = Astronomical.julianDay(
      date.year,
      date.month,
      date.day,
      0,
    );

    observer = coordinates;
    solar = SolarCoordinates(julianDay);

    prevSolar = SolarCoordinates(julianDay - 1);
    nextSolar = SolarCoordinates(julianDay + 1);

    double m0 = Astronomical.approximateTransit(
      coordinates.longitude,
      solar.apparentSiderealTime,
      solar.rightAscension!,
    );
    const solarAltitude = -50.0 / 60.0;

    approxTransit = m0;

    transit = Astronomical.correctedTransit(
      m0,
      coordinates.longitude,
      solar.apparentSiderealTime,
      solar.rightAscension!,
      prevSolar.rightAscension!,
      nextSolar.rightAscension!,
    );

    sunrise = Astronomical.correctedHourAngle(
      m0,
      solarAltitude,
      coordinates,
      false,
      solar.apparentSiderealTime,
      solar.rightAscension!,
      prevSolar.rightAscension!,
      nextSolar.rightAscension!,
      solar.declination!,
      prevSolar.declination!,
      nextSolar.declination!,
    );

    sunset = Astronomical.correctedHourAngle(
      m0,
      solarAltitude,
      coordinates,
      true,
      solar.apparentSiderealTime,
      solar.rightAscension!,
      prevSolar.rightAscension!,
      nextSolar.rightAscension!,
      solar.declination!,
      prevSolar.declination!,
      nextSolar.declination!,
    );
  }

  /// Noon sun height, in degrees, below which Asr is solved step by step.
  static const double _lowNoonAltitude = 5;

  /// Height of the sun's centre at noon, in degrees. Just below zero the sun is
  /// still seen, because the air bends its light, but it casts no true shadow.
  late final double noonAltitude = _altitudeAt(transit / 24);

  /// Whether the sun barely rises, so Asr can follow noon within minutes.
  bool get isLowSun => noonAltitude < _lowNoonAltitude;

  double afternoon(double shadowLength) {
    if (isLowSun) return _lowSunAfternoon(shadowLength);
    // TODO source shadow angle calculation
    double tangent = (observer.latitude - solar.declination!).abs();
    double inverse = shadowLength + tan(degreesToRadians(tangent));
    double angle = radiansToDegrees(atan(1.0 / inverse));
    return hourAngle(angle, true);
  }

  /// The same shadow rule for a sun that barely rises.
  ///
  /// Its path is almost flat around noon. There the midnight declination and
  /// the single correction of [hourAngle] miss by hours, so this uses the noon
  /// height itself and halves the afternoon until the sun is at the angle.
  double _lowSunAfternoon(double shadowLength) {
    final noon = transit / 24;
    final inverse = shadowLength + 1 / tan(degreesToRadians(noonAltitude));
    final angle = radiansToDegrees(atan(1.0 / inverse));

    var above = noon;
    var below = noon + 0.5;
    if (_altitudeAt(below) > angle) return double.nan;
    // 20 halvings of 12 hours leave less than a tenth of a second.
    for (var i = 0; i < 20; i++) {
      final middle = (above + below) / 2;
      if (_altitudeAt(middle) > angle) {
        above = middle;
      } else {
        below = middle;
      }
    }
    return below * 24;
  }

  /// Sun height in degrees at [day], a fraction of the UTC day.
  double _altitudeAt(double day) {
    final siderealTime = solar.apparentSiderealTime + 360.985647 * day;
    final rightAscension = Astronomical.interpolateAngles(
      solar.rightAscension!,
      prevSolar.rightAscension!,
      nextSolar.rightAscension!,
      day,
    )!;
    final declination = Astronomical.interpolate(
      solar.declination!,
      prevSolar.declination!,
      nextSolar.declination!,
      day,
    )!;
    return Astronomical.altitudeOfCelestialBody(
      observer.latitude,
      declination,
      siderealTime + observer.longitude - rightAscension,
    );
  }

  double hourAngle(double angle, bool afterTransit) {
    return Astronomical.correctedHourAngle(
      approxTransit!,
      angle,
      observer,
      afterTransit,
      solar.apparentSiderealTime,
      solar.rightAscension!,
      prevSolar.rightAscension!,
      nextSolar.rightAscension!,
      solar.declination!,
      prevSolar.declination!,
      nextSolar.declination!,
    );
  }
}
