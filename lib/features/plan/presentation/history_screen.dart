import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/khushu_colors.dart';
import '../../../app/theme/khushu_layout.dart';
import '../../../app/theme/khushu_typography.dart';
import '../../schedule/presentation/schedule_providers.dart';
import '../../schedule/presentation/time_format.dart';
import '../domain/check_in.dart';
import '../domain/prayer_action_plan.dart';
import 'arrival_screen.dart';
import 'plan_providers.dart';
import 'rule_format.dart';

/// Factual history of voluntary check-ins, preparations, and unresolved
/// occurrences, retaining each day's saved calculation snapshot.
class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  Prayer? _selectedPrayer;
  HistoryPeriod _selectedPeriod = HistoryPeriod.all;

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    final historyAsync = ref.watch(habitHistoryProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Habit history')),
      body: SafeArea(
        child: historyAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Padding(
            padding: const EdgeInsets.all(KhushuSpacing.pageInset),
            child: Text(
              'Your habit history could not be opened.',
              style: type.bodyLarge,
            ),
          ),
          data: (history) {
            final selected = _selectedPrayer;
            final referenceDate = history.referenceDate;
            final entries = history.filter(
              prayer: selected,
              period: _selectedPeriod,
              referenceDate: referenceDate,
            );
            final summary = history.summaryFor(
              selected,
              period: _selectedPeriod,
              referenceDate: referenceDate,
            );

            return ListView(
              padding: const EdgeInsets.all(KhushuSpacing.pageInset),
              children: [
                _SummaryBox(
                  selectedPrayer: selected,
                  selectedPeriod: _selectedPeriod,
                  summary: summary,
                ),
                const SizedBox(height: KhushuSpacing.sectionGap),
                Wrap(
                  spacing: KhushuSpacing.small,
                  runSpacing: KhushuSpacing.small,
                  children: [
                    for (final period in HistoryPeriod.values)
                      FilterChip(
                        label: Text(period.label),
                        selected: _selectedPeriod == period,
                        onSelected: (_) =>
                            setState(() => _selectedPeriod = period),
                      ),
                  ],
                ),
                const SizedBox(height: KhushuSpacing.small),
                Wrap(
                  spacing: KhushuSpacing.small,
                  runSpacing: KhushuSpacing.small,
                  children: [
                    FilterChip(
                      label: const Text('All prayers'),
                      selected: selected == null,
                      onSelected: (_) => setState(() => _selectedPrayer = null),
                    ),
                    for (final prayer in Prayer.values)
                      FilterChip(
                        label: Text(prayer.label),
                        selected: selected == prayer,
                        onSelected: (_) =>
                            setState(() => _selectedPrayer = prayer),
                      ),
                  ],
                ),
                const SizedBox(height: KhushuSpacing.sectionGap),
                if (entries.isEmpty) ...[
                  Text('No occurrences yet', style: type.titleSection),
                  const SizedBox(height: KhushuSpacing.small),
                  Text(
                    'Once a planned reminder arrives or you record a check-in, '
                    'your history appears here.',
                    style: type.body,
                  ),
                ] else
                  for (final (i, entry) in entries.indexed) ...[
                    _HistoryRow(entry: entry),
                    if (i < entries.length - 1) const Divider(),
                  ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SummaryBox extends StatelessWidget {
  const _SummaryBox({
    required this.selectedPrayer,
    required this.selectedPeriod,
    required this.summary,
  });

  final Prayer? selectedPrayer;
  final HistoryPeriod selectedPeriod;
  final HabitSummary summary;

  @override
  Widget build(BuildContext context) {
    final colors = context.khushuColors;
    final type = context.khushuType;
    final heading = switch ((selectedPrayer, selectedPeriod)) {
      (null, HistoryPeriod.all) => 'All prayers',
      (null, final period) => 'All prayers · ${period.label}',
      (final prayer?, HistoryPeriod.all) => prayer.label,
      (final prayer?, final period) => '${prayer.label} · ${period.label}',
    };
    return Container(
      padding: const EdgeInsets.all(KhushuSpacing.large),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: KhushuRadii.container,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(heading, style: type.titleSection)),
              Text('${summary.total} total', style: type.meta),
            ],
          ),
          const SizedBox(height: KhushuSpacing.medium),
          Wrap(
            spacing: KhushuSpacing.large,
            runSpacing: KhushuSpacing.small,
            children: [
              _CountItem(label: 'Prayed', count: summary.prayed),
              _CountItem(label: 'Preparing', count: summary.preparing),
              _CountItem(label: 'Unresolved', count: summary.unresolved),
              _CountItem(
                label: 'Preparation started',
                count: summary.preparationStartedCount,
              ),
            ],
          ),
          const SizedBox(height: KhushuSpacing.medium),
          const Divider(),
          const SizedBox(height: KhushuSpacing.medium),
          Text(
            'Within calculated window: ${summary.prayedWithinWindow} · '
            'Before calculated window: ${summary.prayedBeforeWindow} · '
            'After calculated window: ${summary.prayedAfterWindow}',
            style: type.meta,
          ),
          const SizedBox(height: KhushuSpacing.xSmall),
          Text(
            'By planned time: ${summary.startedByPlannedTime} at or before · '
            '${summary.adherenceAfterPlanned} after',
            style: type.meta,
          ),
          const SizedBox(height: KhushuSpacing.small),
          Text(
            'Calculated windows are app tracking intervals from the profile '
            'saved that day. Isha tracks to the next calculated Fajr.',
            style: type.body,
          ),
        ],
      ),
    );
  }
}

class _CountItem extends StatelessWidget {
  const _CountItem({required this.label, required this.count});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$count', style: type.titleSection),
        Text(label, style: type.label),
      ],
    );
  }
}

class _HistoryRow extends ConsumerWidget {
  const _HistoryRow({required this.entry});

  final HabitOccurrenceEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.khushuColors;
    final type = context.khushuType;
    final zones = ref.watch(zoneConverterProvider);
    final snapshot = entry.snapshot;
    final occurrence = snapshot.occurrence;
    final startWall = zones.wallClock(
      occurrence.timeZone,
      occurrence.calculatedStart,
    );
    final endWall = zones.wallClock(occurrence.timeZone, occurrence.windowEnd);
    final actionWall = zones.wallClock(
      occurrence.timeZone,
      occurrence.actionAt,
    );

    final (statusIcon, statusColor) = switch (entry.status) {
      PrayerStatus.prayed => (Icons.check_circle_outline, colors.complete),
      PrayerStatus.preparing => (Icons.schedule, colors.textEmphasis),
      PrayerStatus.unresolved => (
        Icons.radio_button_unchecked,
        colors.textPrimary,
      ),
    };

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: KhushuSpacing.medium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  snapshot.prayer.label,
                  style: type.bodyLarge.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              Text(
                '${formatShortDate(occurrence.localDate.year, occurrence.localDate.month, occurrence.localDate.day)} · '
                '${formatClock(actionWall)}',
                style: type.meta,
              ),
            ],
          ),
          const SizedBox(height: KhushuSpacing.xSmall),
          Row(
            children: [
              Icon(statusIcon, size: 18, color: statusColor),
              const SizedBox(width: KhushuSpacing.xSmall),
              Text(
                entry.status.label,
                style: type.label.copyWith(color: statusColor),
              ),
            ],
          ),
          if (entry.timing case final timing?) ...[
            const SizedBox(height: KhushuSpacing.xSmall),
            Text(timing.label, style: type.body),
          ],
          const SizedBox(height: KhushuSpacing.small),
          Text(
            'Window ${formatClock(startWall)}–${formatClock(endWall)} · '
            'Planned ${formatClock(actionWall)} (${describePrayerRule(occurrence.rule)})',
            style: type.meta,
          ),
          if (entry.preparingEvent case final prep?) ...[
            const SizedBox(height: KhushuSpacing.xSmall),
            Text(
              'Prep ${formatClock(zones.wallClock(occurrence.timeZone, prep.recordedAt))} · '
              '${prep.planAdherence.label}',
              style: type.meta,
            ),
          ],
          if (entry.prayedEvent case final prayed?) ...[
            const SizedBox(height: KhushuSpacing.xSmall),
            Text(
              'Checked in ${formatClock(zones.wallClock(occurrence.timeZone, prayed.recordedAt))} · '
              '${prayed.planAdherence.label}',
              style: type.meta,
            ),
          ],
          const SizedBox(height: KhushuSpacing.xSmall),
          Text(
            '${snapshot.profile.location.label} · '
            '${snapshot.profile.settings.method.label} · '
            '${snapshot.profile.settings.madhhab.label} Asr',
            style: type.meta,
          ),
          if (entry.canRespond) ...[
            const SizedBox(height: KhushuSpacing.small),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ArrivalScreen(occurrenceId: snapshot.id),
                  ),
                ),
                child: const Text('Respond'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
