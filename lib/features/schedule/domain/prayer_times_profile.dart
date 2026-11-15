import 'package:meta/meta.dart';

import 'calculation_settings.dart';
import 'city_record.dart';

/// The place a schedule is calculated for. Stored only on this device.
@immutable
final class LocationAnchor {
  const LocationAnchor({
    required this.cityId,
    required this.label,
    required this.latitude,
    required this.longitude,
  });

  factory LocationAnchor.fromCity(CityRecord city) => LocationAnchor(
    cityId: city.id,
    label: city.label,
    latitude: city.latitude,
    longitude: city.longitude,
  );

  factory LocationAnchor.fromJson(Map<String, Object?> json) => LocationAnchor(
    cityId: json['cityId'] as int,
    label: json['label'] as String,
    latitude: (json['latitude'] as num).toDouble(),
    longitude: (json['longitude'] as num).toDouble(),
  );

  final int cityId;
  final String label;
  final double latitude;
  final double longitude;

  Map<String, Object?> toJson() => {
    'cityId': cityId,
    'label': label,
    'latitude': latitude,
    'longitude': longitude,
  };

  @override
  bool operator ==(Object other) =>
      other is LocationAnchor &&
      other.cityId == cityId &&
      other.label == label &&
      other.latitude == latitude &&
      other.longitude == longitude;

  @override
  int get hashCode => Object.hash(cityId, label, latitude, longitude);
}

/// Numeric values a named method resolved to when the profile was saved.
///
/// Calculation reads these, not the method name, so a library update that
/// changes a preset cannot silently change a saved schedule.
@immutable
final class ResolvedCalculationParameters {
  ResolvedCalculationParameters({
    required this.fajrAngle,
    required this.ishaAngle,
    required this.ishaIntervalMinutes,
    required this.maghribAngle,
    required this.polarResolution,
    Map<DailyTime, int> methodAdjustmentMinutes = const {},
  }) : methodAdjustmentMinutes = Map.unmodifiable({
         for (final time in DailyTime.values)
           time: methodAdjustmentMinutes[time] ?? 0,
       });

  factory ResolvedCalculationParameters.fromJson(Map<String, Object?> json) {
    final adjustments = (json['methodAdjustmentMinutes'] as Map)
        .cast<String, Object?>();
    return ResolvedCalculationParameters(
      fajrAngle: (json['fajrAngle'] as num).toDouble(),
      ishaAngle: (json['ishaAngle'] as num).toDouble(),
      ishaIntervalMinutes: json['ishaIntervalMinutes'] as int,
      maghribAngle: (json['maghribAngle'] as num?)?.toDouble(),
      polarResolution: json['polarResolution'] as String,
      methodAdjustmentMinutes: {
        for (final entry in adjustments.entries)
          DailyTime.values.byName(entry.key): entry.value as int,
      },
    );
  }

  final double fajrAngle;
  final double ishaAngle;

  /// Minutes after Maghrib when Isha is interval-based; 0 when angle-based.
  final int ishaIntervalMinutes;
  final double? maghribAngle;

  /// Engine strategy for days with no sunrise or sunset.
  final String polarResolution;
  final Map<DailyTime, int> methodAdjustmentMinutes;

  Map<String, Object?> toJson() => {
    'fajrAngle': fajrAngle,
    'ishaAngle': ishaAngle,
    'ishaIntervalMinutes': ishaIntervalMinutes,
    'maghribAngle': maghribAngle,
    'polarResolution': polarResolution,
    'methodAdjustmentMinutes': {
      for (final entry in methodAdjustmentMinutes.entries)
        entry.key.name: entry.value,
    },
  };

  @override
  bool operator ==(Object other) =>
      other is ResolvedCalculationParameters &&
      other.fajrAngle == fajrAngle &&
      other.ishaAngle == ishaAngle &&
      other.ishaIntervalMinutes == ishaIntervalMinutes &&
      other.maghribAngle == maghribAngle &&
      other.polarResolution == polarResolution &&
      DailyTime.values.every(
        (time) =>
            other.methodAdjustmentMinutes[time] ==
            methodAdjustmentMinutes[time],
      );

  @override
  int get hashCode => Object.hash(
    fajrAngle,
    ishaAngle,
    ishaIntervalMinutes,
    maghribAngle,
    polarResolution,
    Object.hashAll(
      DailyTime.values.map((time) => methodAdjustmentMinutes[time]),
    ),
  );
}

/// Identifies the calculation library that produced a profile's times.
@immutable
final class CalculationEngine {
  const CalculationEngine({required this.name, required this.version});

  factory CalculationEngine.fromJson(Map<String, Object?> json) =>
      CalculationEngine(
        name: json['name'] as String,
        version: json['version'] as String,
      );

  final String name;
  final String version;

  Map<String, Object?> toJson() => {'name': name, 'version': version};

  @override
  bool operator ==(Object other) =>
      other is CalculationEngine &&
      other.name == name &&
      other.version == version;

  @override
  int get hashCode => Object.hash(name, version);

  @override
  String toString() => '$name $version';
}

/// The complete input vector for a prayer schedule.
@immutable
final class PrayerTimesProfile {
  const PrayerTimesProfile({
    required this.location,
    required this.timeZone,
    required this.settings,
    required this.resolved,
    required this.engine,
  });

  factory PrayerTimesProfile.fromJson(Map<String, Object?> json) {
    final version = json['schemaVersion'];
    if (version != schemaVersion) {
      throw FormatException('Unsupported profile schema version: $version');
    }
    return PrayerTimesProfile(
      location: LocationAnchor.fromJson(
        (json['location'] as Map).cast<String, Object?>(),
      ),
      timeZone: json['timeZone'] as String,
      settings: CalculationSettings.fromJson(
        (json['settings'] as Map).cast<String, Object?>(),
      ),
      resolved: ResolvedCalculationParameters.fromJson(
        (json['resolved'] as Map).cast<String, Object?>(),
      ),
      engine: CalculationEngine.fromJson(
        (json['engine'] as Map).cast<String, Object?>(),
      ),
    );
  }

  static const schemaVersion = 1;

  final LocationAnchor location;

  /// IANA time zone the schedule is shown in.
  final String timeZone;
  final CalculationSettings settings;
  final ResolvedCalculationParameters resolved;
  final CalculationEngine engine;

  Map<String, Object?> toJson() => {
    'schemaVersion': schemaVersion,
    'location': location.toJson(),
    'timeZone': timeZone,
    'settings': settings.toJson(),
    'resolved': resolved.toJson(),
    'engine': engine.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      other is PrayerTimesProfile &&
      other.location == location &&
      other.timeZone == timeZone &&
      other.settings == settings &&
      other.resolved == resolved &&
      other.engine == engine;

  @override
  int get hashCode =>
      Object.hash(location, timeZone, settings, resolved, engine);
}
