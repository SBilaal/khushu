import 'package:meta/meta.dart';

/// The six daily times shown in a schedule. Sunrise is not a prayer, but it
/// ends the Fajr window, so it is calculated and shown alongside them.
enum DailyTime {
  fajr('Fajr'),
  sunrise('Sunrise'),
  dhuhr('Dhuhr'),
  asr('Asr'),
  maghrib('Maghrib'),
  isha('Isha');

  const DailyTime(this.label);

  final String label;
}

/// Named calculation conventions the user can choose from.
///
/// The stored identifier is [name]; never reorder-dependent.
enum CalculationMethodId {
  muslimWorldLeague('Muslim World League', 'MWL'),
  northAmerica('Islamic Society of North America', 'ISNA'),
  egyptian('Egyptian General Authority of Survey', 'Egypt'),
  ummAlQura('Umm al-Qura, Makkah', 'Umm al-Qura'),
  karachi('University of Islamic Sciences, Karachi', 'Karachi'),
  dubai('Dubai'),
  kuwait('Kuwait'),
  qatar('Qatar'),
  gulfRegion('Gulf Region'),
  singapore('Singapore'),
  indonesian('Indonesia (KEMENAG)', 'KEMENAG'),
  turkiye('Türkiye (Diyanet)', 'Diyanet'),
  tehran('Institute of Geophysics, Tehran', 'Tehran'),
  jafari('Shia Ithna-Ashari (Jafari)', 'Jafari'),
  moonsightingCommittee('Moonsighting Committee', 'Moonsighting'),
  jordan('Jordan'),
  france('Union des Organisations Islamiques de France', 'UOIF'),
  russia('Spiritual Administration of Muslims of Russia', 'Russia'),
  morocco('Morocco'),
  portugal('Islamic Community of Lisbon', 'Lisbon'),
  tunisia('Tunisia'),
  algerian('Algerian Ministry of Religious Affairs', 'Algeria');

  const CalculationMethodId(this.label, [String? shortLabel])
    : shortLabel = shortLabel ?? label;

  final String label;

  /// A compact form for summaries, such as a settings row value.
  final String shortLabel;
}

/// Shadow-length convention used for Asr.
enum AsrMadhhab {
  standard('Standard (Shafiʿi, Maliki, Hanbali)', 'Standard'),
  hanafi('Hanafi');

  const AsrMadhhab(this.label, [String? shortLabel])
    : shortLabel = shortLabel ?? label;

  final String label;

  /// A compact form for summaries, such as a settings row value.
  final String shortLabel;
}

/// How Fajr and Isha are bounded where twilight is unreliable.
enum HighLatitudeMethod {
  middleOfTheNight('Middle of the night'),
  seventhOfTheNight('Seventh of the night'),
  twilightAngle('Twilight angle');

  const HighLatitudeMethod(this.label);

  final String label;

  /// Latitude above which [seventhOfTheNight] is the recommended default.
  static const recommendedSwitchLatitude = 48.0;

  static HighLatitudeMethod recommendedFor(double latitude) =>
      latitude.abs() > recommendedSwitchLatitude
      ? seventhOfTheNight
      : middleOfTheNight;
}

/// Rounding applied to calculated times.
enum TimeRounding {
  nearest('Nearest minute'),
  up('Round up to the minute'),
  none('Exact (seconds)');

  const TimeRounding(this.label);

  final String label;
}

/// The settings a user reviews and may change. These are inputs; the
/// numeric values they resolve to are stored separately in the profile.
@immutable
final class CalculationSettings {
  CalculationSettings({
    required this.method,
    required this.madhhab,
    required this.highLatitude,
    required this.rounding,
    Map<DailyTime, int> offsetMinutes = const {},
  }) : offsetMinutes = Map.unmodifiable({
         for (final time in DailyTime.values) time: offsetMinutes[time] ?? 0,
       });

  /// Defaults for a location: Muslim World League, standard Asr, nearest
  /// minute, and the high-latitude rule recommended for that latitude.
  factory CalculationSettings.defaultsFor(double latitude) =>
      CalculationSettings(
        method: CalculationMethodId.muslimWorldLeague,
        madhhab: AsrMadhhab.standard,
        highLatitude: HighLatitudeMethod.recommendedFor(latitude),
        rounding: TimeRounding.nearest,
      );

  factory CalculationSettings.fromJson(Map<String, Object?> json) {
    final offsets = (json['offsetMinutes'] as Map).cast<String, Object?>();
    return CalculationSettings(
      method: CalculationMethodId.values.byName(json['method'] as String),
      madhhab: AsrMadhhab.values.byName(json['madhhab'] as String),
      highLatitude: HighLatitudeMethod.values.byName(
        json['highLatitude'] as String,
      ),
      rounding: TimeRounding.values.byName(json['rounding'] as String),
      offsetMinutes: {
        for (final entry in offsets.entries)
          DailyTime.values.byName(entry.key): entry.value as int,
      },
    );
  }

  static const maxOffsetMinutes = 60;

  final CalculationMethodId method;
  final AsrMadhhab madhhab;
  final HighLatitudeMethod highLatitude;
  final TimeRounding rounding;

  /// Manual per-time adjustments in minutes; every [DailyTime] has an entry.
  final Map<DailyTime, int> offsetMinutes;

  CalculationSettings copyWith({
    CalculationMethodId? method,
    AsrMadhhab? madhhab,
    HighLatitudeMethod? highLatitude,
    TimeRounding? rounding,
    Map<DailyTime, int>? offsetMinutes,
  }) => CalculationSettings(
    method: method ?? this.method,
    madhhab: madhhab ?? this.madhhab,
    highLatitude: highLatitude ?? this.highLatitude,
    rounding: rounding ?? this.rounding,
    offsetMinutes: offsetMinutes ?? this.offsetMinutes,
  );

  CalculationSettings withOffset(DailyTime time, int minutes) => copyWith(
    offsetMinutes: {
      ...offsetMinutes,
      time: minutes.clamp(-maxOffsetMinutes, maxOffsetMinutes),
    },
  );

  Map<String, Object?> toJson() => {
    'method': method.name,
    'madhhab': madhhab.name,
    'highLatitude': highLatitude.name,
    'rounding': rounding.name,
    'offsetMinutes': {
      for (final entry in offsetMinutes.entries) entry.key.name: entry.value,
    },
  };

  @override
  bool operator ==(Object other) =>
      other is CalculationSettings &&
      other.method == method &&
      other.madhhab == madhhab &&
      other.highLatitude == highLatitude &&
      other.rounding == rounding &&
      DailyTime.values.every(
        (time) => other.offsetMinutes[time] == offsetMinutes[time],
      );

  @override
  int get hashCode => Object.hash(
    method,
    madhhab,
    highLatitude,
    rounding,
    Object.hashAll(DailyTime.values.map((time) => offsetMinutes[time])),
  );
}
