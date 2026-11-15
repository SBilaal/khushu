import 'package:meta/meta.dart';

/// One entry in the bundled offline city directory.
@immutable
final class CityRecord {
  const CityRecord({
    required this.id,
    required this.name,
    required this.asciiName,
    required this.region,
    required this.country,
    required this.countryCode,
    required this.latitude,
    required this.longitude,
    required this.timeZone,
    required this.population,
  });

  /// Stable GeoNames identifier.
  final int id;
  final String name;
  final String asciiName;
  final String region;
  final String country;
  final String countryCode;
  final double latitude;
  final double longitude;

  /// IANA time-zone identifier, for example `Europe/London`.
  final String timeZone;
  final int population;

  /// Human-readable label that distinguishes cities sharing a name.
  String get label => region.isEmpty || region == name
      ? '$name, $country'
      : '$name, $region, $country';

  @override
  bool operator ==(Object other) => other is CityRecord && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'CityRecord($id, $label)';
}
