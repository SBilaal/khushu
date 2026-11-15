import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:khushu/features/schedule/data/bundled_city_directory.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

const _fixture = '''
# comment line
2643743\tLondon\tLondon\tEngland\tUnited Kingdom\tGB\t51.50853\t-0.12574\tEurope/London\t8961989
6058560\tLondon\tLondon\tOntario\tCanada\tCA\t42.98339\t-81.23304\tAmerica/Toronto\t422324
2988507\tParis\tParis\tÎle-de-France\tFrance\tFR\t48.85341\t2.34880\tEurope/Paris\t2138551
2654675\tBristol\tBristol\tEngland\tUnited Kingdom\tGB\t51.45523\t-2.59665\tEurope/London\t430713
3117735\tMadrid\tMadrid\tMadrid\tSpain\tES\t40.41650\t-3.70256\tEurope/Madrid\t3255944
2950159\tSão Paulo\tSao Paulo\tSão Paulo\tBrazil\tBR\t-23.54750\t-46.63611\tAmerica/Sao_Paulo\t10021295
''';

void main() {
  BundledCityDirectory directory([String source = _fixture]) =>
      BundledCityDirectory(() async => source);

  test('parses latitude, longitude and IANA time zone for each city', () {
    final cities = parseCityDirectory(_fixture);
    expect(cities, hasLength(6));
    final london = cities.first;
    expect(london.id, 2643743);
    expect(london.latitude, 51.50853);
    expect(london.longitude, -0.12574);
    expect(london.timeZone, 'Europe/London');
    expect(london.label, 'London, England, United Kingdom');
  });

  test('name prefixes match, in population order', () async {
    final results = await directory().search('lon');
    expect(results.map((c) => c.label), [
      'London, England, United Kingdom',
      'London, Ontario, Canada',
    ]);
  });

  test('extra words narrow by region or country', () async {
    expect(
      (await directory().search('london canada')).single.countryCode,
      'CA',
    );
    expect((await directory().search('London, ON')).single.region, 'Ontario');
  });

  test('accented names match plain-letter queries', () async {
    expect((await directory().search('sao p')).single.name, 'São Paulo');
  });

  test('cities whose name matches rank above region-only matches', () async {
    final results = await directory().search('madrid');
    expect(results.single.name, 'Madrid');
    final england = await directory().search('england');
    expect(england.map((c) => c.name), ['London', 'Bristol']);
  });

  test('blank queries return nothing', () async {
    expect(await directory().search('  '), isEmpty);
  });

  test('rejects malformed rows instead of guessing', () {
    expect(() => parseCityDirectory('1\tOnly'), throwsFormatException);
  });

  test('the bundled asset is global, valid and uses known time zones', () {
    tzdata.initializeTimeZones();
    final cities = parseCityDirectory(
      File('assets/data/cities15000.tsv').readAsStringSync(),
    );
    expect(cities.length, greaterThan(30000));
    expect(cities.map((c) => c.countryCode).toSet().length, greaterThan(200));
    for (final zone in cities.map((c) => c.timeZone).toSet()) {
      expect(() => tz.getLocation(zone), returnsNormally, reason: zone);
    }
    for (final city in cities) {
      expect(city.latitude, inInclusiveRange(-90, 90));
      expect(city.longitude, inInclusiveRange(-180, 180));
    }
  });
}
