import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/khushu_colors.dart';
import '../../../app/theme/khushu_layout.dart';
import '../../../app/theme/khushu_typography.dart';
import '../../../app/widgets/widgets.dart';
import '../domain/calculation_settings.dart';
import '../domain/daily_schedule.dart';
import '../domain/prayer_times_profile.dart';
import '../domain/schedule_location.dart';
import 'schedule_providers.dart';
import 'time_format.dart';

const calculationProfileHeadline = 'Check how times are found.';
const calculationAdvancedHeadline = 'Every input, visible.';

/// Which layout the calculation inputs use.
enum CalculationView {
  /// `1g`: location, method, Asr and the high-latitude rule, with today's
  /// times for this profile. Used after choosing a city.
  profile,

  /// `6d`: every input, including rounding and offsets. Opened from
  /// Settings.
  advanced,
}

/// What comes after first setup saves the profile, given today's schedule.
typedef SetupNextStep = Widget Function(DailySchedule today);

/// Lets the user review every calculation input before saving.
class CalculationSettingsScreen extends ConsumerStatefulWidget {
  const CalculationSettingsScreen({
    super.key,
    required this.location,
    required this.timeZone,
    required this.initialSettings,
    this.view = CalculationView.advanced,
    this.nextStep,
  });

  final ScheduleLocation location;
  final String timeZone;
  final CalculationSettings initialSettings;
  final CalculationView view;

  /// Set during first setup: this screen is step 2, and saving opens step 3.
  final SetupNextStep? nextStep;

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

  PrayerTimesProfile _profile() => ref
      .read(scheduleServiceProvider)
      .buildProfile(
        location: widget.location,
        timeZone: widget.timeZone,
        settings: _settings,
      );

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    final service = ref.read(scheduleServiceProvider);
    final profile = _profile();
    try {
      await service.save(profile);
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
    if (!mounted) return;
    final navigator = Navigator.of(context)..popUntil((r) => r.isFirst);
    final next = widget.nextStep;
    if (next != null) {
      final today = service.scheduleForToday(profile);
      navigator.push(MaterialPageRoute<void>(builder: (_) => next(today)));
    }
  }

  Future<void> _chooseMethod() async {
    final chosen = await _showChoice(
      context,
      title: 'Method',
      values: CalculationMethodId.values,
      current: _settings.method,
      describe: (m) => m.label,
    );
    if (chosen != null) _update(_settings.copyWith(method: chosen));
  }

  Future<void> _chooseHighLatitude() async {
    final chosen = await _showChoice(
      context,
      title: 'High-latitude rule',
      values: HighLatitudeMethod.values,
      current: _settings.highLatitude,
      describe: (m) => m.label,
    );
    if (chosen != null) _update(_settings.copyWith(highLatitude: chosen));
  }

  Future<void> _chooseMadhhab() async {
    final chosen = await _showChoice(
      context,
      title: 'Madhhab',
      values: AsrMadhhab.values,
      current: _settings.madhhab,
      describe: (m) => m.label,
    );
    if (chosen != null) _update(_settings.copyWith(madhhab: chosen));
  }

  Future<void> _editOffset(DailyTime time) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => _OffsetSheet(
        time: time,
        initial: _settings.offsetMinutes[time]!,
        onChanged: (minutes) => _update(_settings.withOffset(time, minutes)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => switch (widget.view) {
    CalculationView.profile => _buildProfile(context),
    CalculationView.advanced => _buildAdvanced(context),
  };

  Widget _buildProfile(BuildContext context) {
    final type = context.khushuType;
    final resolved = ref.watch(calculatorProvider).resolve(_settings);
    final isDefaultMethod =
        _settings.method ==
        CalculationSettings.defaultsFor(widget.location.latitude).method;
    final schedule = ref
        .read(scheduleServiceProvider)
        .scheduleForToday(_profile());
    return Scaffold(
      body: KhushuSetupFrame(
        step: widget.nextStep != null ? 2 : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.symmetric(horizontal: context.pageInset),
                children: [
                  SizedBox(height: khushuSetupTopSpace(context)),
                  const KhushuEyebrow('Calculation'),
                  const SizedBox(height: KhushuSpacing.medium),
                  Text(calculationProfileHeadline, style: type.displayWelcome),
                  const SizedBox(height: KhushuSpacing.xLarge),
                  const Divider(height: 1),
                  KhushuSettingsRow(
                    label: 'Location',
                    value: widget.location.label,
                  ),
                  KhushuSettingsRow(
                    key: const Key('method-row'),
                    label: 'Method',
                    support: isDefaultMethod
                        ? 'A common default, not the only correct one.'
                        : _describeResolved(resolved),
                    value: _settings.method.shortLabel,
                    onTap: _chooseMethod,
                  ),
                  _PickerRow(
                    label: 'Asr',
                    support: 'Madhhab changes only Asr.',
                    picker: KhushuSegmentedPicker<AsrMadhhab>(
                      label: 'Asr',
                      value: _settings.madhhab,
                      segments: [
                        for (final m in AsrMadhhab.values)
                          KhushuSegment(value: m, label: m.shortLabel),
                      ],
                      onChanged: (m) => _update(_settings.copyWith(madhhab: m)),
                    ),
                  ),
                  KhushuSettingsRow(
                    key: const Key('high-latitude-row'),
                    label: 'High-latitude rule',
                    value: _settings.highLatitude.label,
                    onTap: _chooseHighLatitude,
                  ),
                  const SizedBox(height: KhushuSpacing.sectionGap),
                  const KhushuEyebrow('Today with this profile'),
                  const SizedBox(height: KhushuSpacing.medium),
                  _TimesGrid(schedule: schedule),
                  const SizedBox(height: KhushuSpacing.large),
                ],
              ),
            ),
            _Footer(
              error: _error,
              button: FilledButton(
                onPressed: _saving ? null : _save,
                child: const Text('Use this profile'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAdvanced(BuildContext context) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    final calculator = ref.watch(calculatorProvider);
    final resolved = calculator.resolve(_settings);
    final changed = _settings != widget.initialSettings;
    return Scaffold(
      appBar: AppBar(
        actions: [
          Padding(
            padding: EdgeInsetsDirectional.only(end: context.pageInset),
            child: Center(
              child: Text(
                widget.location.label.split(',').first,
                style: type.label.copyWith(
                  fontWeight: FontWeight.w400,
                  color: colors.textSupport,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.symmetric(horizontal: context.pageInset),
                children: [
                  const SizedBox(height: KhushuSpacing.large),
                  Text(calculationAdvancedHeadline, style: type.displayWelcome),
                  const SizedBox(height: KhushuSpacing.xLarge),
                  const Divider(height: 1),
                  KhushuSettingsRow(
                    key: const Key('method-row'),
                    label: 'Method',
                    support: _describeResolved(resolved),
                    value: _settings.method.label,
                    onTap: _chooseMethod,
                  ),
                  KhushuSettingsRow(
                    key: const Key('madhhab-row'),
                    label: 'Madhhab',
                    support: 'Changes Asr only',
                    value: _settings.madhhab.shortLabel,
                    onTap: _chooseMadhhab,
                  ),
                  _Block(
                    label: 'High-latitude rule',
                    support: _describeHighLatitude(_settings.highLatitude),
                    child: KhushuSegmentedPicker<HighLatitudeMethod>(
                      label: 'High-latitude rule',
                      value: _settings.highLatitude,
                      segments: const [
                        KhushuSegment(
                          value: HighLatitudeMethod.middleOfTheNight,
                          label: 'Middle',
                        ),
                        KhushuSegment(
                          value: HighLatitudeMethod.seventhOfTheNight,
                          label: 'Seventh',
                        ),
                        KhushuSegment(
                          value: HighLatitudeMethod.twilightAngle,
                          label: 'Angle',
                        ),
                      ],
                      onChanged: (m) =>
                          _update(_settings.copyWith(highLatitude: m)),
                    ),
                  ),
                  _Block(
                    label: 'Offsets',
                    support: 'Minutes added to each calculated start.',
                    child: _OffsetTiles(
                      offsets: _settings.offsetMinutes,
                      onTap: _editOffset,
                    ),
                  ),
                  _PickerRow(
                    label: 'Rounding',
                    picker: KhushuSegmentedPicker<TimeRounding>(
                      label: 'Rounding',
                      value: _settings.rounding,
                      segments: const [
                        KhushuSegment(
                          value: TimeRounding.nearest,
                          label: 'Nearest',
                        ),
                        KhushuSegment(value: TimeRounding.up, label: 'Up'),
                        KhushuSegment(value: TimeRounding.none, label: 'Exact'),
                      ],
                      onChanged: (r) =>
                          _update(_settings.copyWith(rounding: r)),
                    ),
                  ),
                  const SizedBox(height: KhushuSpacing.sectionGap),
                  Text(
                    'Calculated on this phone with ${calculator.engine}. '
                    'These values and the engine version are saved with each '
                    'scheduled prayer. Changing them never rewrites past '
                    'history.',
                    key: const Key('calculation-provenance'),
                    style: type.label.copyWith(
                      fontWeight: FontWeight.w400,
                      color: colors.textSupport,
                    ),
                  ),
                  const SizedBox(height: KhushuSpacing.large),
                ],
              ),
            ),
            _Footer(
              error: _error,
              button: FilledButton(
                onPressed: _saving || !changed ? null : _save,
                child: const Text('Save changes'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The numbers the method resolves to, such as `Fajr 18° · Isha 17°`.
  static String _describeResolved(ResolvedCalculationParameters r) {
    String degrees(double value) =>
        '${value == value.roundToDouble() ? value.toInt() : value}°';
    final parts = [
      'Fajr ${degrees(r.fajrAngle)}',
      r.ishaIntervalMinutes > 0
          ? 'Isha ${r.ishaIntervalMinutes} min after Maghrib'
          : 'Isha ${degrees(r.ishaAngle)}',
      if (r.maghribAngle != null) 'Maghrib ${degrees(r.maghribAngle!)}',
      for (final entry in r.methodAdjustmentMinutes.entries)
        if (entry.value != 0) '${entry.key.label} ${formatOffset(entry.value)}',
    ];
    return parts.join(' · ');
  }

  static String _describeHighLatitude(HighLatitudeMethod method) =>
      switch (method) {
        HighLatitudeMethod.middleOfTheNight =>
          'Fajr and Isha are kept to either half of the night.',
        HighLatitudeMethod.seventhOfTheNight =>
          'Fajr and Isha use the last and first seventh of the night.',
        HighLatitudeMethod.twilightAngle =>
          'Fajr and Isha use a share of the night set by their angles.',
      };
}

/// Opens a sheet listing [values] and returns the one chosen, if any.
Future<T?> _showChoice<T>(
  BuildContext context, {
  required String title,
  required List<T> values,
  required T current,
  required String Function(T) describe,
}) => showModalBottomSheet<T>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (context) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .75,
        ),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.only(bottom: KhushuSpacing.large),
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                context.pageInset,
                0,
                context.pageInset,
                KhushuSpacing.small,
              ),
              child: Text(title, style: type.titleSection),
            ),
            for (final value in values)
              Semantics(
                selected: value == current,
                child: ListTile(
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: context.pageInset,
                  ),
                  title: Text(describe(value), style: type.body),
                  trailing: value == current
                      ? Icon(Icons.check, color: colors.textEmphasis)
                      : null,
                  onTap: () => Navigator.of(context).pop(value),
                ),
              ),
          ],
        ),
      ),
    );
  },
);

/// A row with a segmented picker on its trailing edge, which moves under
/// the label when text is enlarged so nothing is cut off.
class _PickerRow extends StatelessWidget {
  const _PickerRow({required this.label, this.support, required this.picker});

  final String label;
  final String? support;
  final Widget picker;

  @override
  Widget build(BuildContext context) {
    final colors = context.khushuColors;
    final text = _LabelAndSupport(label: label, support: support);
    return LayoutBuilder(
      builder: (context, box) {
        // The picker goes beneath the label once enlarged text or a narrow
        // screen would squeeze them side by side.
        final scale = MediaQuery.textScalerOf(context).scale(1);
        final stacked = scale > 1.3 || box.maxWidth < 280 * scale;
        return _row(colors, text, stacked);
      },
    );
  }

  Widget _row(KhushuColors colors, Widget text, bool stacked) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.divider)),
      ),
      child: stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                text,
                const SizedBox(height: KhushuSpacing.medium),
                picker,
              ],
            )
          : Row(
              children: [
                Expanded(child: text),
                const SizedBox(width: KhushuSpacing.large),
                picker,
              ],
            ),
    );
  }
}

/// A labelled section with its control underneath, such as the
/// high-latitude picker or the offset tiles.
class _Block extends StatelessWidget {
  const _Block({required this.label, this.support, required this.child});

  final String label;
  final String? support;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: KhushuSpacing.large),
    decoration: BoxDecoration(
      border: Border(bottom: BorderSide(color: context.khushuColors.divider)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _LabelAndSupport(label: label, support: support),
        const SizedBox(height: KhushuSpacing.medium),
        child,
      ],
    ),
  );
}

class _LabelAndSupport extends StatelessWidget {
  const _LabelAndSupport({required this.label, this.support});

  final String label;
  final String? support;

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: type.body.copyWith(fontWeight: FontWeight.w600)),
        if (support != null) ...[
          const SizedBox(height: 2),
          Text(
            support!,
            style: type.label.copyWith(
              fontWeight: FontWeight.w400,
              color: context.khushuColors.textSupport,
            ),
          ),
        ],
      ],
    );
  }
}

/// Today's six calculated times under the profile being reviewed, in a
/// bordered three-by-two grid.
class _TimesGrid extends ConsumerWidget {
  const _TimesGrid({required this.schedule});

  final DailySchedule schedule;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    final zones = ref.watch(zoneConverterProvider);
    final border = BorderSide(color: colors.divider);
    const perRow = 3;
    final rows = [
      for (var i = 0; i < DailyTime.values.length; i += perRow)
        DailyTime.values.sublist(i, i + perRow),
    ];
    return Container(
      decoration: BoxDecoration(
        border: Border.fromBorderSide(border),
        borderRadius: KhushuRadii.button,
      ),
      child: Column(
        children: [
          for (final (r, row) in rows.indexed)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (c, time) in row.indexed)
                    Expanded(
                      child: Container(
                        key: Key('preview-${time.name}'),
                        padding: const EdgeInsets.all(KhushuSpacing.medium),
                        decoration: BoxDecoration(
                          border: Border(
                            top: r > 0 ? border : BorderSide.none,
                            left: c > 0 ? border : BorderSide.none,
                          ),
                        ),
                        child: MergeSemantics(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                time.label,
                                style: type.label.copyWith(
                                  fontWeight: FontWeight.w400,
                                  color: colors.textSupport,
                                ),
                              ),
                              Text(
                                formatClock(
                                  zones.wallClock(
                                    schedule.timeZone,
                                    schedule[time],
                                  ),
                                ),
                                style: type.meta.copyWith(
                                  fontSize: 20,
                                  color: colors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// One tile per calculated time, showing its offset in minutes. Tapping a
/// tile opens a stepper for it.
class _OffsetTiles extends StatelessWidget {
  const _OffsetTiles({required this.offsets, required this.onTap});

  final Map<DailyTime, int> offsets;
  final ValueChanged<DailyTime> onTap;

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    // Three to a row while the longest name fits on one line, else two,
    // else one, so a name never breaks mid-word.
    return LayoutBuilder(
      builder: (context, box) {
        final scaler = MediaQuery.textScalerOf(context);
        final style = type.label.copyWith(fontWeight: FontWeight.w400);
        var longest = 0.0;
        for (final time in DailyTime.values) {
          final painter = TextPainter(
            text: TextSpan(text: time.label, style: style),
            textDirection: Directionality.of(context),
            textScaler: scaler,
            maxLines: 1,
          )..layout();
          if (painter.width > longest) longest = painter.width;
          painter.dispose();
        }
        final tile = longest + 2 * KhushuSpacing.small;
        bool fits(int n) =>
            n * tile + (n - 1) * KhushuSpacing.small <= box.maxWidth;
        final perRow = fits(3) ? 3 : (fits(2) ? 2 : 1);
        return _tiles(type, colors, perRow);
      },
    );
  }

  Widget _tiles(KhushuTypography type, KhushuColors colors, int perRow) {
    final rows = [
      for (var i = 0; i < DailyTime.values.length; i += perRow)
        DailyTime.values.sublist(i, i + perRow),
    ];
    return Column(
      children: [
        for (final (r, row) in rows.indexed) ...[
          if (r > 0) const SizedBox(height: KhushuSpacing.small),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (c, time) in row.indexed) ...[
                  if (c > 0) const SizedBox(width: KhushuSpacing.small),
                  Expanded(
                    child: Material(
                      color: colors.surface,
                      borderRadius: KhushuRadii.button,
                      child: InkWell(
                        borderRadius: KhushuRadii.button,
                        onTap: () => onTap(time),
                        child: Semantics(
                          button: true,
                          label:
                              '${time.label} offset, '
                              '${formatOffset(offsets[time]!)}',
                          excludeSemantics: true,
                          child: Container(
                            constraints: const BoxConstraints(
                              minHeight: KhushuSpacing.touchMin,
                            ),
                            padding: const EdgeInsets.all(KhushuSpacing.small),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  time.label,
                                  textAlign: TextAlign.center,
                                  style: type.label.copyWith(
                                    fontWeight: FontWeight.w400,
                                    color: colors.textSupport,
                                  ),
                                ),
                                Text(
                                  _shortOffset(offsets[time]!),
                                  key: Key('offset-${time.name}'),
                                  style: type.meta.copyWith(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                    color: colors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

String _shortOffset(int minutes) => switch (minutes) {
  0 => '0',
  > 0 => '+$minutes',
  _ => '−${-minutes}',
};

/// A minute stepper for one time's offset, applied as it changes.
class _OffsetSheet extends StatefulWidget {
  const _OffsetSheet({
    required this.time,
    required this.initial,
    required this.onChanged,
  });

  final DailyTime time;
  final int initial;
  final ValueChanged<int> onChanged;

  @override
  State<_OffsetSheet> createState() => _OffsetSheetState();
}

class _OffsetSheetState extends State<_OffsetSheet> {
  late var _minutes = widget.initial;

  void _set(int minutes) {
    setState(() => _minutes = minutes);
    widget.onChanged(minutes);
  }

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    const max = CalculationSettings.maxOffsetMinutes;
    final label = widget.time.label;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          context.pageInset,
          0,
          context.pageInset,
          context.pageInset,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('$label offset', style: type.titleSection),
            const SizedBox(height: KhushuSpacing.xSmall),
            Text(
              'Shift $label by whole minutes, for example to match a local '
              'timetable.',
              style: type.label.copyWith(
                fontWeight: FontWeight.w400,
                color: colors.textSupport,
              ),
            ),
            const SizedBox(height: KhushuSpacing.large),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton.outlined(
                  tooltip: 'Earlier $label',
                  icon: const Icon(Icons.remove),
                  onPressed: _minutes > -max ? () => _set(_minutes - 1) : null,
                ),
                SizedBox(
                  width: 120,
                  child: Text(
                    formatOffset(_minutes),
                    textAlign: TextAlign.center,
                    style: type.meta.copyWith(
                      fontSize: 18,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
                IconButton.outlined(
                  tooltip: 'Later $label',
                  icon: const Icon(Icons.add),
                  onPressed: _minutes < max ? () => _set(_minutes + 1) : null,
                ),
              ],
            ),
            const SizedBox(height: KhushuSpacing.large),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
  }
}

/// The bottom action, with any save error above it.
class _Footer extends StatelessWidget {
  const _Footer({required this.error, required this.button});

  final String? error;
  final Widget button;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      context.pageInset,
      KhushuSpacing.medium,
      context.pageInset,
      context.pageInset,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (error != null) ...[
          Text(
            error!,
            style: context.khushuType.body.copyWith(
              color: Theme.of(context).colorScheme.error,
            ),
          ),
          const SizedBox(height: KhushuSpacing.medium),
        ],
        button,
      ],
    ),
  );
}
