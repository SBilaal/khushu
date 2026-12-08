import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/khushu_colors.dart';
import '../../../app/theme/khushu_layout.dart';
import '../../../app/theme/khushu_typography.dart';
import '../domain/calculation_settings.dart';
import '../domain/prayer_times_profile.dart';
import '../domain/schedule_location.dart';
import 'schedule_providers.dart';
import 'time_format.dart';

/// Lets the user review every calculation input before saving, and shows
/// the numeric values the chosen method resolves to.
class CalculationSettingsScreen extends ConsumerStatefulWidget {
  const CalculationSettingsScreen({
    super.key,
    required this.location,
    required this.timeZone,
    required this.initialSettings,
    this.isFirstSetup = false,
  });

  final ScheduleLocation location;
  final String timeZone;
  final CalculationSettings initialSettings;
  final bool isFirstSetup;

  @override
  ConsumerState<CalculationSettingsScreen> createState() =>
      _CalculationSettingsScreenState();
}

class _CalculationSettingsScreenState
    extends ConsumerState<CalculationSettingsScreen> {
  late var _settings = widget.initialSettings;
  var _saving = false;
  String? _error;

  void _update(CalculationSettings settings) =>
      setState(() => _settings = settings);

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    final service = ref.read(scheduleServiceProvider);
    try {
      await service.save(
        service.buildProfile(
          location: widget.location,
          timeZone: widget.timeZone,
          settings: _settings,
        ),
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Your settings could not be saved. Please try again.';
        });
      }
      return;
    }
    ref.invalidate(todayScheduleProvider);
    if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    final calculator = ref.watch(calculatorProvider);
    final resolved = calculator.resolve(_settings);
    return Scaffold(
      appBar: AppBar(title: const Text('Calculation settings')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(KhushuSpacing.pageInset),
          children: [
            Text(widget.location.label, style: type.titleSection),
            const SizedBox(height: KhushuSpacing.xSmall),
            Text(widget.timeZone, style: type.meta),
            const SizedBox(height: KhushuSpacing.sectionGap),
            _Choice<CalculationMethodId>(
              label: 'Calculation method',
              value: _settings.method,
              values: CalculationMethodId.values,
              describe: (m) => m.label,
              onChanged: (m) => _update(_settings.copyWith(method: m)),
            ),
            Padding(
              padding: const EdgeInsets.only(top: KhushuSpacing.small),
              child: Text(
                _describeResolved(resolved),
                key: const Key('resolved-parameters'),
                style: type.body,
              ),
            ),
            const SizedBox(height: KhushuSpacing.sectionGap),
            _Choice<AsrMadhhab>(
              label: 'Asr calculation',
              value: _settings.madhhab,
              values: AsrMadhhab.values,
              describe: (m) => m.label,
              onChanged: (m) => _update(_settings.copyWith(madhhab: m)),
            ),
            const SizedBox(height: KhushuSpacing.relatedGap),
            _Choice<HighLatitudeMethod>(
              label: 'High-latitude rule',
              value: _settings.highLatitude,
              values: HighLatitudeMethod.values,
              describe: (m) => m.label,
              onChanged: (m) => _update(_settings.copyWith(highLatitude: m)),
            ),
            const SizedBox(height: KhushuSpacing.relatedGap),
            _Choice<TimeRounding>(
              label: 'Rounding',
              value: _settings.rounding,
              values: TimeRounding.values,
              describe: (r) => r.label,
              onChanged: (r) => _update(_settings.copyWith(rounding: r)),
            ),
            const SizedBox(height: KhushuSpacing.sectionGap),
            Text('Manual offsets', style: type.titleSection),
            const SizedBox(height: KhushuSpacing.xSmall),
            Text(
              'Shift a time by whole minutes, for example to match a local '
              'timetable.',
              style: type.body,
            ),
            for (final time in DailyTime.values)
              _OffsetRow(
                time: time,
                minutes: _settings.offsetMinutes[time]!,
                onChanged: (minutes) =>
                    _update(_settings.withOffset(time, minutes)),
              ),
            const SizedBox(height: KhushuSpacing.sectionGap),
            Text(
              'Calculated on this phone with ${calculator.engine}.',
              style: type.meta,
            ),
            if (_error != null) ...[
              const SizedBox(height: KhushuSpacing.relatedGap),
              Text(
                _error!,
                style: type.body.copyWith(
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            ],
            const SizedBox(height: KhushuSpacing.sectionGap),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(
                widget.isFirstSetup ? 'Save and show today' : 'Save changes',
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _describeResolved(ResolvedCalculationParameters r) {
    String degrees(double value) =>
        '${value == value.roundToDouble() ? value.toInt() : value}°';
    final isha = r.ishaIntervalMinutes > 0
        ? 'Isha ${r.ishaIntervalMinutes} min after Maghrib'
        : 'Isha ${degrees(r.ishaAngle)}';
    final parts = ['Fajr ${degrees(r.fajrAngle)}', isha];
    if (r.maghribAngle != null) {
      parts.add('Maghrib ${degrees(r.maghribAngle!)}');
    }
    final adjusted = [
      for (final entry in r.methodAdjustmentMinutes.entries)
        if (entry.value != 0) '${entry.key.label} ${formatOffset(entry.value)}',
    ];
    if (adjusted.isNotEmpty) parts.add('method adjusts ${adjusted.join(', ')}');
    return 'This method uses ${parts.join(', ')}.';
  }
}

class _Choice<T> extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.value,
    required this.values,
    required this.describe,
    required this.onChanged,
  });

  final String label;
  final T value;
  final List<T> values;
  final String Function(T) describe;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<T>(
    key: ValueKey(label),
    initialValue: value,
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: [
      for (final option in values)
        DropdownMenuItem(
          value: option,
          child: Text(describe(option), overflow: TextOverflow.ellipsis),
        ),
    ],
    onChanged: (selected) {
      if (selected != null) onChanged(selected);
    },
  );
}

class _OffsetRow extends StatelessWidget {
  const _OffsetRow({
    required this.time,
    required this.minutes,
    required this.onChanged,
  });

  final DailyTime time;
  final int minutes;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    const max = CalculationSettings.maxOffsetMinutes;
    return Padding(
      padding: const EdgeInsets.only(top: KhushuSpacing.small),
      child: Row(
        children: [
          Expanded(child: Text(time.label, style: type.bodyLarge)),
          IconButton(
            tooltip: 'Earlier ${time.label}',
            icon: const Icon(Icons.remove),
            onPressed: minutes > -max ? () => onChanged(minutes - 1) : null,
          ),
          SizedBox(
            width: 88,
            child: Text(
              formatOffset(minutes),
              key: Key('offset-${time.name}'),
              textAlign: TextAlign.center,
              style: type.meta.copyWith(
                color: context.khushuColors.textPrimary,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Later ${time.label}',
            icon: const Icon(Icons.add),
            onPressed: minutes < max ? () => onChanged(minutes + 1) : null,
          ),
        ],
      ),
    );
  }
}
