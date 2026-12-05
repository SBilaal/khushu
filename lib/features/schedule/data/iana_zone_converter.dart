import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../domain/daily_schedule.dart';
import '../domain/ports.dart';

/// Uses the IANA database bundled with the `timezone` package, so local
/// dates and times work without a network connection.
final class IanaZoneConverter implements ZoneConverter {
  IanaZoneConverter() {
    if (!_initialized) {
      tzdata.initializeTimeZones();
      _initialized = true;
    }
  }

  static var _initialized = false;

  @override
  LocalDate localDate(String timeZone, DateTime instant) {
    final local = _inZone(timeZone, instant);
    return LocalDate(local.year, local.month, local.day);
  }

  @override
  DateTime wallClock(String timeZone, DateTime instant) =>
      _inZone(timeZone, instant);

  @override
  DateTime instantAt(String timeZone, LocalDate date, int hour, int minute) =>
      DateTime.fromMicrosecondsSinceEpoch(
        tz.TZDateTime(
          tz.getLocation(timeZone),
          date.year,
          date.month,
          date.day,
          hour,
          minute,
        ).microsecondsSinceEpoch,
        isUtc: true,
      );

  tz.TZDateTime _inZone(String timeZone, DateTime instant) =>
      tz.TZDateTime.from(instant, tz.getLocation(timeZone));
}
