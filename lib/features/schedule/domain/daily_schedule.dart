import 'package:meta/meta.dart';

import 'calculation_settings.dart';

/// A calendar date in a particular place, independent of any time zone.
@immutable
final class LocalDate implements Comparable<LocalDate> {
  const LocalDate(this.year, this.month, this.day);

  final int year;
  final int month;
  final int day;

  /// Parses the `yyyy-mm-dd` form produced by [toString].
  factory LocalDate.parse(String value) {
    final parts = value.split('-').map(int.parse).toList();
    if (parts.length != 3) throw FormatException('Not a date: $value');
    return LocalDate(parts[0], parts[1], parts[2]);
  }

  /// The date [days] later (or earlier, when negative).
  LocalDate addDays(int days) {
    final d = DateTime.utc(year, month, day + days);
    return LocalDate(d.year, d.month, d.day);
  }

  @override
  int compareTo(LocalDate other) {
    if (year != other.year) return year.compareTo(other.year);
    if (month != other.month) return month.compareTo(other.month);
    return day.compareTo(other.day);
  }

  @override
  bool operator ==(Object other) =>
      other is LocalDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() =>
      '$year-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
}

/// One day's calculated times for a profile, as UTC instants.
@immutable
final class DailySchedule {
  DailySchedule({
    required this.date,
    required this.timeZone,
    required Map<DailyTime, DateTime> times,
  }) : times = Map.unmodifiable(times) {
    for (final time in DailyTime.values) {
      final instant = this.times[time];
      if (instant == null || !instant.isUtc) {
        throw ArgumentError.value(times, 'times', 'needs a UTC time for $time');
      }
    }
  }

  final LocalDate date;
  final String timeZone;
  final Map<DailyTime, DateTime> times;

  DateTime operator [](DailyTime time) => times[time]!;
}
