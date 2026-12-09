import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/khushu_colors.dart';
import '../../../app/theme/khushu_layout.dart';
import '../../../app/theme/khushu_typography.dart';
import '../../../app/widgets/widgets.dart';
import '../domain/calculation_settings.dart';
import '../domain/city_record.dart';
import '../domain/schedule_location.dart';
import 'calculation_settings_screen.dart';
import 'schedule_providers.dart';

const citySearchHeadline = 'Where should your schedule begin?';

/// Choose a city from the offline directory (`5f`). No location permission,
/// network, coordinates or map are involved.
///
/// With [nextStep] it is step 1 of first setup; otherwise it changes the
/// saved location from Settings.
class CitySearchScreen extends ConsumerStatefulWidget {
  const CitySearchScreen({super.key, this.nextStep});

  /// Set during first setup: what follows once the profile is saved.
  final SetupNextStep? nextStep;

  @override
  ConsumerState<CitySearchScreen> createState() => _CitySearchScreenState();
}

class _CitySearchScreenState extends ConsumerState<CitySearchScreen> {
  var _query = '';
  Future<List<CityRecord>> _results = Future.value(const []);
  CityRecord? _selected;

  void _search(String query) {
    setState(() {
      _query = query;
      _results = ref.read(cityDirectoryProvider).search(query);
    });
  }

  void _continue(CityRecord city) {
    FocusScope.of(context).unfocus();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CalculationSettingsScreen(
          location: ScheduleLocation.fromCity(city),
          timeZone: city.timeZone,
          initialSettings: CalculationSettings.defaultsFor(city.latitude),
          view: CalculationView.profile,
          nextStep: widget.nextStep,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    final selected = _selected;
    final onboarding = widget.nextStep != null;
    return Scaffold(
      body: KhushuSetupFrame(
        step: onboarding ? 1 : null,
        showWordmark: onboarding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: FutureBuilder<List<CityRecord>>(
                future: _results,
                builder: (context, snapshot) {
                  final cities = snapshot.data ?? const <CityRecord>[];
                  final String? hint;
                  if (snapshot.hasError) {
                    hint =
                        'The city list could not be opened. Please restart '
                        'Khushu\'.';
                  } else if (_query.trim().isNotEmpty &&
                      snapshot.connectionState == ConnectionState.done &&
                      cities.isEmpty) {
                    hint = 'No matching city. Try a nearby larger city.';
                  } else {
                    hint = null;
                  }
                  return ListView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: KhushuSpacing.pageInset,
                    ),
                    children: [
                      SizedBox(height: khushuSetupTopSpace(context)),
                      const KhushuEyebrow('Prayer location'),
                      const SizedBox(height: KhushuSpacing.medium),
                      Text(citySearchHeadline, style: type.displayWelcome),
                      const SizedBox(height: KhushuSpacing.xLarge),
                      TextField(
                        autofocus: !onboarding,
                        textInputAction: TextInputAction.search,
                        style: type.bodyLarge,
                        decoration: InputDecoration(
                          hintText: 'Search for a city',
                          prefixIcon: Icon(
                            Icons.search,
                            color: colors.textSupport,
                          ),
                          enabledBorder: const OutlineInputBorder(
                            borderRadius: KhushuRadii.button,
                            borderSide: BorderSide.none,
                          ),
                        ),
                        onChanged: _search,
                      ),
                      const SizedBox(height: KhushuSpacing.medium),
                      if (hint != null)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: KhushuSpacing.medium,
                          ),
                          child: Text(hint, style: type.body),
                        )
                      else if (cities.isNotEmpty)
                        const Divider(),
                      for (final city in cities)
                        _CityRow(
                          city: city,
                          selected: city.id == selected?.id,
                          onTap: () => setState(() => _selected = city),
                        ),
                      const SizedBox(height: KhushuSpacing.large),
                    ],
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                KhushuSpacing.pageInset,
                KhushuSpacing.medium,
                KhushuSpacing.pageInset,
                KhushuSpacing.pageInset,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Works offline. No location permission needed.',
                    textAlign: TextAlign.center,
                    style: type.label.copyWith(
                      fontWeight: FontWeight.w400,
                      color: colors.textSupport,
                    ),
                  ),
                  const SizedBox(height: KhushuSpacing.medium),
                  FilledButton(
                    onPressed: selected == null
                        ? null
                        : () => _continue(selected),
                    child: const Text('Continue'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One result: the city name over its region and country, with the IANA
/// time zone it will use on the trailing edge.
class _CityRow extends StatelessWidget {
  const _CityRow({
    required this.city,
    required this.selected,
    required this.onTap,
  });

  final CityRecord city;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    final place = [
      city.region,
      city.country,
    ].where((s) => s.isNotEmpty && s != city.name).join(', ');
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: selected,
        child: InkWell(
          key: Key('city-${city.id}'),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(
              minHeight: KhushuSpacing.touchMin,
            ),
            padding: const EdgeInsets.symmetric(vertical: KhushuSpacing.medium),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: colors.divider)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        city.name,
                        style: type.body.copyWith(
                          fontWeight: FontWeight.w600,
                          color: selected ? colors.textEmphasis : null,
                        ),
                      ),
                      if (place.isNotEmpty)
                        Text(
                          place,
                          style: type.label.copyWith(
                            fontWeight: FontWeight.w400,
                            color: colors.textSupport,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: KhushuSpacing.medium),
                Flexible(
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: Text(
                      city.timeZone,
                      textAlign: TextAlign.end,
                      style: type.meta.copyWith(color: colors.textSupport),
                    ),
                  ),
                ),
                SizedBox(
                  width: 32,
                  child: selected
                      ? Icon(
                          Icons.check_circle,
                          size: 20,
                          color: colors.textEmphasis,
                        )
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
