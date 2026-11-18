import 'package:meta/meta.dart';

import 'city_record.dart';

/// The place a schedule is calculated for. Stored only on this device.
///
/// A snapshot, not a reference: the label and coordinates are copied when the
/// location is chosen, so a refreshed city directory cannot move a saved
/// schedule. Equality compares what the user sees and what calculation reads.
@immutable
final class ScheduleLocation {
  const ScheduleLocation({
    required this.label,
    required this.latitude,
    required this.longitude,
    this.sourceCityId,
  });

  factory ScheduleLocation.fromCity(CityRecord city) => ScheduleLocation(
    label: city.label,
    latitude: city.latitude,
    longitude: city.longitude,
    sourceCityId: city.id,
  );

  factory ScheduleLocation.fromJson(Map<String, Object?> json) =>
      ScheduleLocation(
        label: json['label'] as String,
        latitude: (json['latitude'] as num).toDouble(),
        longitude: (json['longitude'] as num).toDouble(),
        // Profiles saved before the rename stored this as `cityId`.
        sourceCityId: (json['sourceCityId'] ?? json['cityId']) as int?,
      );

  final String label;
  final double latitude;
  final double longitude;

  /// GeoNames id of the city this was copied from. Provenance only: nothing
  /// looks the city up again, and it is absent for locations not chosen from
  /// the city directory.
  final int? sourceCityId;

  Map<String, Object?> toJson() => {
    'label': label,
    'latitude': latitude,
    'longitude': longitude,
    if (sourceCityId != null) 'sourceCityId': sourceCityId,
  };

  @override
  bool operator ==(Object other) =>
      other is ScheduleLocation &&
      other.label == label &&
      other.latitude == latitude &&
      other.longitude == longitude;

  @override
  int get hashCode => Object.hash(label, latitude, longitude);
}
