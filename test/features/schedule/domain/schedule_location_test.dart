import 'package:flutter_test/flutter_test.dart';
import 'package:khushu/features/schedule/domain/schedule_location.dart';

void main() {
  const london = ScheduleLocation(
    label: 'London, England, United Kingdom',
    latitude: 51.50853,
    longitude: -0.12574,
    sourceCityId: 2643743,
  );

  test('equality ignores the source city id', () {
    const sameInputs = ScheduleLocation(
      label: 'London, England, United Kingdom',
      latitude: 51.50853,
      longitude: -0.12574,
    );
    expect(london, sameInputs);
    expect(london.hashCode, sameInputs.hashCode);
  });

  test('different coordinates are different locations', () {
    const moved = ScheduleLocation(
      label: 'London, England, United Kingdom',
      latitude: 51.51,
      longitude: -0.12574,
      sourceCityId: 2643743,
    );
    expect(london, isNot(moved));
  });

  test('round-trips through JSON, omitting an absent source city', () {
    expect(ScheduleLocation.fromJson(london.toJson()), london);
    expect(ScheduleLocation.fromJson(london.toJson()).sourceCityId, 2643743);

    const noCity = ScheduleLocation(label: 'Pin', latitude: 1, longitude: 2);
    expect(noCity.toJson().containsKey('sourceCityId'), isFalse);
    expect(ScheduleLocation.fromJson(noCity.toJson()).sourceCityId, isNull);
  });

  test('reads profiles saved with the old cityId key', () {
    final legacy = ScheduleLocation.fromJson({
      'cityId': 2643743,
      'label': 'London, England, United Kingdom',
      'latitude': 51.50853,
      'longitude': -0.12574,
    });
    expect(legacy.sourceCityId, 2643743);
    expect(legacy, london);
  });
}
