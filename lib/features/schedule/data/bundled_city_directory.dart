import '../domain/city_record.dart';
import '../domain/ports.dart';

/// Searches the GeoNames city list bundled with the app; no network needed.
///
/// The source is read once on first search. Rows are expected in descending
/// population order, which becomes the tie-breaker for equally good matches.
final class BundledCityDirectory implements CityDirectory {
  BundledCityDirectory(this._loadSource);

  final Future<String> Function() _loadSource;
  Future<List<_IndexedCity>>? _index;

  @override
  Future<List<CityRecord>> search(String query, {int limit = 20}) async {
    final terms = _terms(query);
    if (terms.isEmpty) return const [];
    final index = await (_index ??= _load());

    final nameMatches = <CityRecord>[];
    final otherMatches = <CityRecord>[];
    for (final city in index) {
      if (!terms.every((term) => city.words.any((w) => w.startsWith(term)))) {
        continue;
      }
      (city.nameStartsWith(terms.first) ? nameMatches : otherMatches).add(
        city.record,
      );
      if (nameMatches.length >= limit) break;
    }
    return [...nameMatches, ...otherMatches].take(limit).toList();
  }

  Future<List<_IndexedCity>> _load() async =>
      parseCityDirectory(await _loadSource()).map(_IndexedCity.new).toList();
}

/// Parses the tab-separated asset produced by `tool/convert_geonames.py`.
/// Lines starting with `#` are comments.
List<CityRecord> parseCityDirectory(String source) => [
  for (final line in source.split('\n'))
    if (line.isNotEmpty && !line.startsWith('#')) _parseRow(line),
];

CityRecord _parseRow(String line) {
  final f = line.split('\t');
  if (f.length != 10) {
    throw FormatException('Expected 10 city fields, found ${f.length}', line);
  }
  return CityRecord(
    id: int.parse(f[0]),
    name: f[1],
    asciiName: f[2],
    region: f[3],
    country: f[4],
    countryCode: f[5],
    latitude: double.parse(f[6]),
    longitude: double.parse(f[7]),
    timeZone: f[8],
    population: int.parse(f[9]),
  );
}

final _separators = RegExp(r"[\s,.'’\-()]+");

List<String> _terms(String text) => text
    .toLowerCase()
    .split(_separators)
    .where((term) => term.isNotEmpty)
    .toList();

final class _IndexedCity {
  _IndexedCity(this.record)
    : _names = {record.name.toLowerCase(), record.asciiName.toLowerCase()},
      words = {
        for (final part in [
          record.name,
          record.asciiName,
          record.region,
          record.country,
          record.countryCode,
        ])
          ..._terms(part),
      }.toList();

  final CityRecord record;
  final Set<String> _names;
  final List<String> words;

  bool nameStartsWith(String term) =>
      _names.any((name) => name.startsWith(term));
}
