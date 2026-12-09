import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/khushu_colors.dart';
import '../../../app/theme/khushu_layout.dart';
import '../../../app/theme/khushu_typography.dart';
import '../../../app/widgets/widgets.dart';
import '../../schedule/presentation/schedule_providers.dart';
import '../../schedule/presentation/time_format.dart';
import '../domain/check_in.dart';
import 'plan_providers.dart';

/// Late "I prayed" (mockup `6g`): the check-ins still open, so the user can
/// say which prayer a late check-in is for. Nothing is chosen for them unless
/// they came from a particular prayer, and the timing it will record is shown
/// before it is saved.
class LateCheckInScreen extends ConsumerStatefulWidget {
  const LateCheckInScreen({super.key, this.initialOccurrenceId});

  /// Chosen when the screen opens, if it is still open.
  final String? initialOccurrenceId;

  @override
  ConsumerState<LateCheckInScreen> createState() => _LateCheckInScreenState();
}

class _LateCheckInScreenState extends ConsumerState<LateCheckInScreen> {
  late String? _selected = widget.initialOccurrenceId;
  var _saving = false;
  String? _error;

  Future<void> _record(String occurrenceId) async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(planCoordinatorProvider).recordPrayed(occurrenceId);
      invalidatePlanAndHistory(ref, occurrenceId);
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Could not save this check-in. Please try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    final zones = ref.watch(zoneConverterProvider);
    final now = ref.watch(clockProvider)().toUtc();
    final openAsync = ref.watch(openCheckInsProvider);
    final profileZone = ref
        .watch(todayScheduleProvider)
        .value
        ?.profile
        .timeZone;

    return Scaffold(
      appBar: AppBar(
        actions: [
          if (profileZone != null)
            Center(
              child: Text(
                'Now · ${formatClock(zones.wallClock(profileZone, now))}',
                style: type.meta.copyWith(color: colors.textSupport),
              ),
            ),
          const SizedBox(width: KhushuSpacing.pageInset),
        ],
      ),
      body: SafeArea(
        child: openAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Padding(
            padding: const EdgeInsets.all(KhushuSpacing.pageInset),
            child: Text(
              'Your open check-ins could not be loaded.',
              style: type.bodyLarge,
            ),
          ),
          data: (open) {
            final selected = open
                .where((e) => e.snapshot.id == _selected)
                .firstOrNull;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(
                      KhushuSpacing.pageInset,
                      KhushuSpacing.small,
                      KhushuSpacing.pageInset,
                      KhushuSpacing.pageInset,
                    ),
                    children: [
                      const KhushuEyebrow('Unresolved'),
                      const SizedBox(height: KhushuSpacing.small),
                      Semantics(
                        header: true,
                        child: Text.rich(
                          TextSpan(
                            text: 'Which prayer\nis this ',
                            children: [
                              TextSpan(
                                text: 'for?',
                                style: TextStyle(color: colors.textEmphasis),
                              ),
                            ],
                          ),
                          style: type.displayWelcome,
                        ),
                      ),
                      const SizedBox(height: KhushuSpacing.medium),
                      Text(
                        open.isEmpty
                            ? 'Nothing is open. Every check-in from the last '
                                  'seven days is recorded.'
                            : 'These are still open. Choose one. Nothing is '
                                  'guessed.',
                        style: type.body.copyWith(color: colors.textSecondary),
                      ),
                      const SizedBox(height: KhushuSpacing.sectionGap),
                      if (open.isNotEmpty) const Divider(),
                      for (final entry in open)
                        _OpenRow(
                          entry: entry,
                          selected: entry == selected,
                          time: formatClock(
                            zones.wallClock(
                              entry.snapshot.occurrence.timeZone,
                              entry.snapshot.occurrence.calculatedStart,
                            ),
                          ),
                          onTap: _saving
                              ? null
                              : () => setState(
                                  () => _selected = entry.snapshot.id,
                                ),
                        ),
                      if (selected != null) ...[
                        const SizedBox(height: KhushuSpacing.sectionGap),
                        _WillRecord(
                          '${selected.snapshot.prayer.label} · '
                          '${_lowerFirst(selected.timingIfPrayedAt(now).label)}',
                        ),
                      ],
                      if (_error != null) ...[
                        const SizedBox(height: KhushuSpacing.medium),
                        Text(
                          _error!,
                          style: type.body.copyWith(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (open.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      KhushuSpacing.pageInset,
                      0,
                      KhushuSpacing.pageInset,
                      KhushuSpacing.xLarge,
                    ),
                    child: FilledButton(
                      onPressed: selected == null || _saving
                          ? null
                          : () => _record(selected.snapshot.id),
                      child: const Text('Record “I prayed”'),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

String _lowerFirst(String text) =>
    text.isEmpty ? text : text[0].toLowerCase() + text.substring(1);

/// One open occurrence: a choice ring, the prayer and its day, and its
/// calculated start.
class _OpenRow extends StatelessWidget {
  const _OpenRow({
    required this.entry,
    required this.selected,
    required this.time,
    required this.onTap,
  });

  final HabitOccurrenceEntry entry;
  final bool selected;
  final String time;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    final date = entry.snapshot.localDate;
    final day = formatLongDate(date.year, date.month, date.day);
    // "Sunday 15 November 2026" without the year, as in the mockup.
    final dayLine = day.substring(0, day.lastIndexOf(' '));
    final prayer = entry.snapshot.prayer.label;
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label:
          '$prayer, $dayLine, $time'
          '${entry.status == PrayerStatus.preparing ? ', preparation started' : ''}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 60),
          padding: const EdgeInsets.symmetric(vertical: KhushuSpacing.small),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: colors.divider)),
          ),
          child: Row(
            children: [
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: selected
                      ? Border.all(color: colors.selected, width: 5)
                      : Border.all(color: colors.textSecondary, width: 1.5),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      prayer,
                      style: type.label.copyWith(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      entry.status == PrayerStatus.preparing
                          ? '$dayLine · preparation started'
                          : dayLine,
                      style: type.meta.copyWith(color: colors.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: KhushuSpacing.small),
              Text(
                time,
                style: type.meta.copyWith(color: colors.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// What the check-in will record, shown before it is saved.
class _WillRecord extends StatelessWidget {
  const _WillRecord(this.result);

  final String result;

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: KhushuSpacing.large,
        vertical: KhushuSpacing.medium,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: KhushuRadii.focus,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Will be recorded as',
            style: type.meta.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: KhushuSpacing.xSmall),
          Text(result, style: type.label.copyWith(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
