import 'package:khushu/features/schedule/domain/city_record.dart';
import 'package:khushu/features/schedule/domain/daily_schedule.dart';
import 'package:khushu/features/schedule/domain/ports.dart';
import 'package:khushu/features/schedule/domain/prayer_times_profile.dart';

final class InMemoryProfileRepository implements PrayerTimesProfileRepository {
  InMemoryProfileRepository([this.saved]);

  PrayerTimesProfile? saved;

  @override
  Future<PrayerTimesProfile?> load() async => saved;

  @override
  Future<void> save(PrayerTimesProfile profile) async => saved = profile;
}

/// Time zones with a constant offset, enough for application tests.
final class FixedOffsetZones implements ZoneConverter {
  const FixedOffsetZones(this.offsets);

  final Map<String, Duration> offsets;

  @override
  DateTime wallClock(String timeZone, DateTime instant) =>
      instant.toUtc().add(offsets[timeZone]!);

  @override
  LocalDate localDate(String timeZone, DateTime instant) {
    final wall = wallClock(timeZone, instant);
    return LocalDate(wall.year, wall.month, wall.day);
  }

  @override
  DateTime instantAt(String timeZone, LocalDate date, int hour, int minute) =>
      DateTime.utc(
        date.year,
        date.month,
        date.day,
        hour,
        minute,
      ).subtract(offsets[timeZone]!);
}

final class ListCityDirectory implements CityDirectory {
  const ListCityDirectory(this.cities);

  final List<CityRecord> cities;

  @override
  Future<List<CityRecord>> search(String query, {int limit = 20}) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    return cities
        .where((city) => city.asciiName.toLowerCase().startsWith(q))
        .take(limit)
        .toList();
  }
}
