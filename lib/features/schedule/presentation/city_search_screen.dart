import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/khushu_layout.dart';
import '../../../app/theme/khushu_typography.dart';
import '../domain/calculation_settings.dart';
import '../domain/city_record.dart';
import '../domain/prayer_times_profile.dart';
import 'calculation_settings_screen.dart';
import 'schedule_providers.dart';

/// First setup step: choose a city from the offline directory. No location
/// permission, network, coordinates or map are involved.
class CitySearchScreen extends ConsumerStatefulWidget {
  const CitySearchScreen({super.key});

  @override
  ConsumerState<CitySearchScreen> createState() => _CitySearchScreenState();
}

class _CitySearchScreenState extends ConsumerState<CitySearchScreen> {
  var _query = '';
  Future<List<CityRecord>> _results = Future.value(const []);

  void _search(String query) {
    setState(() {
      _query = query;
      _results = ref.read(cityDirectoryProvider).search(query);
    });
  }

  void _choose(CityRecord city) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CalculationSettingsScreen(
          location: LocationAnchor.fromCity(city),
          timeZone: city.timeZone,
          initialSettings: CalculationSettings.defaultsFor(city.latitude),
          isFirstSetup: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Choose your city')),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                KhushuSpacing.pageInset,
                KhushuSpacing.large,
                KhushuSpacing.pageInset,
                KhushuSpacing.medium,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Prayer times are calculated on this phone from the city '
                    'you choose. No location access or internet needed.',
                    style: context.khushuType.body,
                  ),
                  const SizedBox(height: KhushuSpacing.large),
                  TextField(
                    autofocus: true,
                    textInputAction: TextInputAction.search,
                    decoration: const InputDecoration(
                      labelText: 'City',
                      hintText: 'For example, London',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: _search,
                  ),
                ],
              ),
            ),
            Expanded(
              child: FutureBuilder<List<CityRecord>>(
                future: _results,
                builder: (context, snapshot) {
                  final cities = snapshot.data ?? const <CityRecord>[];
                  if (snapshot.hasError) {
                    return const _Hint(
                      'The city list could not be opened. Please restart '
                      'Khushu\'.',
                    );
                  }
                  if (_query.trim().isNotEmpty &&
                      snapshot.connectionState == ConnectionState.done &&
                      cities.isEmpty) {
                    return const _Hint(
                      'No matching city. Try a nearby larger city.',
                    );
                  }
                  return ListView.builder(
                    itemCount: cities.length,
                    itemBuilder: (context, i) {
                      final city = cities[i];
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: KhushuSpacing.pageInset,
                        ),
                        title: Text(city.name),
                        subtitle: Text(
                          [city.region, city.country]
                              .where((s) => s.isNotEmpty && s != city.name)
                              .join(', '),
                        ),
                        onTap: () => _choose(city),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(KhushuSpacing.pageInset),
    child: Text(message, style: context.khushuType.body),
  );
}
