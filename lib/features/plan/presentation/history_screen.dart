import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/khushu_colors.dart';
import '../../../app/theme/khushu_layout.dart';
import '../../../app/theme/khushu_typography.dart';
import '../../../app/widgets/widgets.dart';
import '../../schedule/domain/daily_schedule.dart';
import '../../schedule/presentation/schedule_providers.dart';
import '../../schedule/presentation/time_format.dart';
import '../domain/check_in.dart';
import '../domain/prayer_action_plan.dart';
import '../domain/strict_lock.dart';
import 'arrival_screen.dart';
import 'late_check_in_screen.dart';
import 'plan_providers.dart';
import 'rule_format.dart';

/// Headline shared by both views (mockups `1e`/`3c`).
const historyHeadline = 'What you recorded.';

enum _View { week, month }

/// Factual history of voluntary check-ins, preparations and unresolved
/// occurrences. Facts only: no streaks, scores or judgements. Each entry's
/// saved calculation snapshot is one tap away (visual guideline, adaptation 4).
class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  var _view = _View.week;

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    final historyAsync = ref.watch(habitHistoryProvider);
    final now = ref.watch(clockProvider)();

    return Scaffold(
      appBar: AppBar(
        actions: [
          KhushuSegmentedPicker<_View>(
            label: 'History range',
            value: _view,
            onChanged: (view) => setState(() => _view = view),
            segments: const [
              KhushuSegment(value: _View.week, label: 'Week'),
              KhushuSegment(value: _View.month, label: 'Month'),
            ],
          ),
          SizedBox(width: context.pageInset),
        ],
      ),
      body: SafeArea(
        child: historyAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Padding(
            padding: EdgeInsets.all(context.pageInset),
            child: Text(
              'Your habit history could not be opened.',
              style: type.bodyLarge,
            ),
          ),
          data: (history) {
            final today =
                history.referenceDate ??
                LocalDate(now.year, now.month, now.day);
            final period = switch (_view) {
              _View.week => HistoryPeriod.thisWeek,
              _View.month => HistoryPeriod.thisMonth,
            };
            final entries = history.filter(
              period: period,
              referenceDate: today,
            );
            final summary = HabitSummary.fromEntries(entries);
            final weekStart = today.addDays(-(_weekday(today) - 1));
            final weekEnd = weekStart.addDays(6);
            final rangeLine = switch (_view) {
              _View.week => formatDayRange(
                (
                  year: weekStart.year,
                  month: weekStart.month,
                  day: weekStart.day,
                ),
                (year: weekEnd.year, month: weekEnd.month, day: weekEnd.day),
              ),
              _View.month =>
                '${formatMonthYear(today.year, today.month)} · '
                    '${today.day} ${today.day == 1 ? 'day' : 'days'} so far',
            };

            return ListView(
              padding: EdgeInsets.fromLTRB(
                context.pageInset,
                KhushuSpacing.small,
                context.pageInset,
                context.pageInset,
              ),
              children: [
                Text(
                  rangeLine,
                  style: type.meta.copyWith(color: colors.textSupport),
                ),
                const SizedBox(height: KhushuSpacing.medium),
                Semantics(
                  header: true,
                  child: Text(historyHeadline, style: type.displayWelcome),
                ),
                const SizedBox(height: KhushuSpacing.sectionGap),
                _CountCard(summary: summary),
                if (summary.startedByPlannedTime +
                        summary.adherenceAfterPlanned >
                    0) ...[
                  const SizedBox(height: KhushuSpacing.small),
                  Text(
                    'By planned time: ${summary.startedByPlannedTime} at or '
                    'before · ${summary.adherenceAfterPlanned} after',
                    style: type.meta.copyWith(color: colors.textSupport),
                  ),
                ],
                // Recovery, not a failure: open check-ins can still be
                // recorded (mockup `6g`).
                if (ref.watch(openCheckInsProvider).value case final open?
                    when open.isNotEmpty) ...[
                  const SizedBox(height: KhushuSpacing.small),
                  KhushuSectionHeading(
                    title: open.length == 1
                        ? '1 check-in still open'
                        : '${open.length} check-ins still open',
                    actionLabel: 'I prayed, later',
                    onAction: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const LateCheckInScreen(),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: KhushuSpacing.sectionGap),
                if (history.entries.isEmpty) ...[
                  Text('Nothing recorded yet', style: type.titleSection),
                  const SizedBox(height: KhushuSpacing.small),
                  Text(
                    'Once a planned reminder arrives or you record a '
                    'check-in, your history appears here.',
                    style: type.body,
                  ),
                ] else ...[
                  switch (_view) {
                    _View.week => _WeekGrid(
                      weekStart: weekStart,
                      today: today,
                      entries: entries,
                    ),
                    _View.month => _MonthCalendar(
                      today: today,
                      entries: entries,
                    ),
                  },
                  const SizedBox(height: KhushuSpacing.medium),
                  _Legend(week: _view == _View.week),
                ],
                const SizedBox(height: KhushuSpacing.medium),
                Text(
                  'Windows are app calculations under the profile saved that '
                  'day, not rulings. Isha runs to the next calculated Fajr.',
                  style: type.meta.copyWith(color: colors.textSupport),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

int _weekday(LocalDate date) =>
    DateTime.utc(date.year, date.month, date.day).weekday;

const _dayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

/// Opens the factual detail of [entries] (adaptation 4).
void _showEntries(
  BuildContext context,
  String title,
  List<HabitOccurrenceEntry> entries,
) {
  if (entries.isEmpty) return;
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _EntriesSheet(
      title: title,
      ids: [for (final e in entries) e.snapshot.id],
    ),
  );
}

class _CountCard extends StatelessWidget {
  const _CountCard({required this.summary});

  final HabitSummary summary;

  @override
  Widget build(BuildContext context) {
    final colors = context.khushuColors;
    final rows = [
      ('Recorded within calculated window', summary.prayedWithinWindow),
      if (summary.prayedBeforeWindow > 0)
        ('Recorded before calculated window', summary.prayedBeforeWindow),
      ('Recorded after calculated window', summary.prayedAfterWindow),
      ('Preparation started by your plan', summary.preparationStartedCount),
      if (summary.preparing > 0) ('Preparing now', summary.preparing),
      ('Unresolved', summary.unresolved),
    ];
    return Container(
      key: const Key('history-counts'),
      padding: const EdgeInsets.symmetric(
        horizontal: KhushuSpacing.large,
        vertical: KhushuSpacing.small,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: KhushuRadii.container,
      ),
      child: Column(
        children: [
          for (final (i, (label, count)) in rows.indexed)
            _CountRow(label: label, count: count, last: i == rows.length - 1),
        ],
      ),
    );
  }
}

class _CountRow extends StatelessWidget {
  const _CountRow({
    required this.label,
    required this.count,
    required this.last,
  });

  final String label;
  final int count;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    return MergeSemantics(
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        decoration: BoxDecoration(
          border: last
              ? null
              : Border(bottom: BorderSide(color: colors.divider)),
        ),
        child: Row(
          children: [
            Expanded(child: Text(label, style: type.body)),
            const SizedBox(width: KhushuSpacing.medium),
            Text('$count', style: type.displayPrayer),
          ],
        ),
      ),
    );
  }
}

/// Five prayers by seven days (Monday to Sunday). A row opens that prayer's
/// entries for the week; single cells are too small to be touch targets.
class _WeekGrid extends StatelessWidget {
  const _WeekGrid({
    required this.weekStart,
    required this.today,
    required this.entries,
  });

  final LocalDate weekStart;
  final LocalDate today;
  final List<HabitOccurrenceEntry> entries;

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    final days = [for (var i = 0; i < 7; i++) weekStart.addDays(i)];

    // The name column grows with the text, up to a third of the row; past
    // that the name shrinks to fit rather than breaking mid-word.
    return LayoutBuilder(
      builder: (context, box) {
        final nameWidth = math.min(
          MediaQuery.textScalerOf(context).scale(84),
          box.maxWidth / 3,
        );
        return _grid(context, type, colors, days, nameWidth);
      },
    );
  }

  Widget _grid(
    BuildContext context,
    KhushuTypography type,
    KhushuColors colors,
    List<LocalDate> days,
    double nameWidth,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const KhushuSectionHeading(title: 'By prayer'),
        ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsets.only(bottom: KhushuSpacing.small),
            child: Row(
              children: [
                SizedBox(width: nameWidth),
                for (final letter in _dayLetters)
                  Expanded(
                    child: Text(
                      letter,
                      textAlign: TextAlign.center,
                      style: type.meta.copyWith(color: colors.textSupport),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const Divider(),
        for (final prayer in Prayer.values)
          () {
            final own = [
              for (final e in entries)
                if (e.snapshot.prayer == prayer) e,
            ];
            HabitOccurrenceEntry? on(LocalDate day) =>
                own.where((e) => e.snapshot.localDate == day).firstOrNull;
            final spoken = [
              for (final day in days)
                if (day.compareTo(today) <= 0)
                  '${formatShortDate(day.year, day.month, day.day)} '
                      '${on(day)?.status.label ?? 'no record'}',
            ].join(', ');
            return Semantics(
              key: Key('week-${prayer.name}'),
              container: true,
              button: own.isNotEmpty,
              label: '${prayer.label}: $spoken',
              excludeSemantics: true,
              child: InkWell(
                onTap: own.isEmpty
                    ? null
                    : () => _showEntries(
                        context,
                        '${prayer.label} · this week',
                        own,
                      ),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 56),
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: colors.divider)),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: nameWidth,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            prayer.label,
                            maxLines: 1,
                            style: type.body.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      for (final day in days)
                        Expanded(
                          child: Center(
                            child: day.compareTo(today) > 0
                                ? const SizedBox.shrink()
                                : switch (on(day)) {
                                    final entry? => KhushuStatusMark(
                                      status: _mark(entry.status),
                                      size: 18,
                                    ),
                                    null => const _NoRecordDot(),
                                  },
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          }(),
      ],
    );
  }
}

/// A calendar month, one cell per day with a dot per prayer, Fajr to Isha.
class _MonthCalendar extends StatelessWidget {
  const _MonthCalendar({required this.today, required this.entries});

  final LocalDate today;
  final List<HabitOccurrenceEntry> entries;

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    final first = LocalDate(today.year, today.month, 1);
    final daysInMonth = DateTime.utc(today.year, today.month + 1, 0).day;
    final lead = _weekday(first) - 1;
    final cells = <LocalDate?>[
      for (var i = 0; i < lead; i++) null,
      for (var d = 1; d <= daysInMonth; d++)
        LocalDate(today.year, today.month, d),
    ];
    while (cells.length % 7 != 0) {
      cells.add(null);
    }

    Widget cell(LocalDate? day) {
      if (day == null) return const SizedBox.shrink();
      final future = day.compareTo(today) > 0;
      final own = [
        for (final e in entries)
          if (e.snapshot.localDate == day) e,
      ];
      HabitOccurrenceEntry? of(Prayer p) =>
          own.where((e) => e.snapshot.prayer == p).firstOrNull;
      final label = formatShortDate(day.year, day.month, day.day);
      final spoken = future
          ? label
          : '$label: ${[for (final p in Prayer.values) '${p.label} ${of(p)?.status.label ?? 'no record'}'].join(', ')}';
      return Semantics(
        key: Key('month-${day.day}'),
        container: true,
        button: own.isNotEmpty,
        label: spoken,
        excludeSemantics: true,
        child: InkWell(
          borderRadius: KhushuRadii.button,
          onTap: own.isEmpty ? null : () => _showEntries(context, label, own),
          child: Container(
            constraints: const BoxConstraints(
              minHeight: KhushuSpacing.touchMin + 8,
            ),
            decoration: day == today
                ? BoxDecoration(
                    color: colors.surface,
                    borderRadius: KhushuRadii.button,
                  )
                : null,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${day.day}',
                  style: type.meta.copyWith(
                    color: future ? colors.textSupport : colors.textPrimary,
                  ),
                ),
                if (!future) ...[
                  const SizedBox(height: KhushuSpacing.xSmall),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 2,
                    runSpacing: 2,
                    children: [
                      for (final p in Prayer.values)
                        _MiniDot(status: of(p)?.status),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsets.only(bottom: KhushuSpacing.small),
            child: Row(
              children: [
                for (final letter in _dayLetters)
                  Expanded(
                    child: Text(
                      letter,
                      textAlign: TextAlign.center,
                      style: type.meta.copyWith(color: colors.textSupport),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const Divider(),
        const SizedBox(height: KhushuSpacing.small),
        for (var row = 0; row < cells.length; row += 7)
          Padding(
            padding: const EdgeInsets.only(bottom: KhushuSpacing.xSmall),
            child: Row(
              children: [
                for (final day in cells.sublist(row, row + 7))
                  Expanded(child: cell(day)),
              ],
            ),
          ),
      ],
    );
  }
}

KhushuStatus _mark(PrayerStatus status) => switch (status) {
  PrayerStatus.prayed => KhushuStatus.prayed,
  PrayerStatus.preparing => KhushuStatus.preparing,
  PrayerStatus.unresolved => KhushuStatus.unresolved,
};

/// A prayer with no planned reminder that day: nothing was left unresolved,
/// so it is a faint dot rather than the unresolved ring.
class _NoRecordDot extends StatelessWidget {
  const _NoRecordDot();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      key: const ValueKey('no-record'),
      width: 4,
      height: 4,
      decoration: BoxDecoration(
        color: context.khushuColors.divider,
        shape: BoxShape.circle,
      ),
    ),
  );
}

class _MiniDot extends StatelessWidget {
  const _MiniDot({required this.status});

  /// Null when the prayer had no planned reminder that day.
  final PrayerStatus? status;

  @override
  Widget build(BuildContext context) {
    final colors = context.khushuColors;
    final decoration = switch (status) {
      PrayerStatus.prayed => BoxDecoration(
        color: colors.complete,
        shape: BoxShape.circle,
      ),
      // Half-filled, so it differs from the unresolved ring by shape and not
      // by colour alone.
      PrayerStatus.preparing => BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: colors.textEmphasis),
        gradient: LinearGradient(
          colors: [
            colors.textEmphasis,
            colors.textEmphasis,
            colors.textEmphasis.withValues(alpha: 0),
            colors.textEmphasis.withValues(alpha: 0),
          ],
          stops: const [0, .5, .5, 1],
        ),
      ),
      PrayerStatus.unresolved => BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: colors.textSupport),
      ),
      null => BoxDecoration(color: colors.divider, shape: BoxShape.circle),
    };
    return SizedBox.square(
      dimension: 5,
      child: DecoratedBox(decoration: decoration),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.week});

  final bool week;

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    final style = type.label.copyWith(
      fontWeight: FontWeight.w400,
      color: colors.textSupport,
    );
    Widget item(Widget mark, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(width: 6),
        // Flexible so a label wraps at large text instead of overflowing.
        Flexible(child: Text(text, style: style)),
      ],
    );
    return Wrap(
      spacing: KhushuSpacing.large,
      runSpacing: KhushuSpacing.small,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (!week) Text('Each dot is one prayer, Fajr to Isha.', style: style),
        item(
          week
              ? const KhushuStatusMark(status: KhushuStatus.prayed, size: 12)
              : const _MiniDot(status: PrayerStatus.prayed),
          'Prayed',
        ),
        item(
          week
              ? const KhushuStatusMark(status: KhushuStatus.preparing, size: 12)
              : const _MiniDot(status: PrayerStatus.preparing),
          'Preparing',
        ),
        item(
          week
              ? const KhushuStatusMark(
                  status: KhushuStatus.unresolved,
                  size: 12,
                )
              : const _MiniDot(status: PrayerStatus.unresolved),
          'Unresolved',
        ),
        item(
          week ? const _NoRecordDot() : const _MiniDot(status: null),
          'No reminder planned',
        ),
      ],
    );
  }
}

/// The detail sheet: each entry with its immutable snapshot. It watches the
/// history so a check-in recorded from here shows straight away.
class _EntriesSheet extends ConsumerWidget {
  const _EntriesSheet({required this.title, required this.ids});

  final String title;
  final List<String> ids;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = context.khushuType;
    final history = ref.watch(habitHistoryProvider).value;
    final entries = [
      for (final id in ids)
        ?history?.entries.where((e) => e.snapshot.id == id).firstOrNull,
    ];
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: .6,
      maxChildSize: .95,
      builder: (context, controller) => ListView(
        controller: controller,
        padding: EdgeInsets.fromLTRB(
          context.pageInset,
          0,
          context.pageInset,
          context.pageInset,
        ),
        children: [
          Semantics(header: true, child: Text(title, style: type.titleSection)),
          const SizedBox(height: KhushuSpacing.small),
          for (final (i, entry) in entries.indexed) ...[
            _EntryDetail(entry: entry),
            if (i < entries.length - 1) const Divider(),
          ],
        ],
      ),
    );
  }
}

class _EntryDetail extends ConsumerWidget {
  const _EntryDetail({required this.entry});

  final HabitOccurrenceEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    final zones = ref.watch(zoneConverterProvider);
    final snapshot = entry.snapshot;
    final occurrence = snapshot.occurrence;
    String wall(DateTime instant) =>
        formatClock(zones.wallClock(occurrence.timeZone, instant));
    final meta = type.meta.copyWith(color: colors.textSupport);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: KhushuSpacing.medium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              KhushuStatusMark(status: _mark(entry.status)),
              const SizedBox(width: KhushuSpacing.small),
              Expanded(
                child: Text(
                  '${snapshot.prayer.label} · ${entry.status.label}',
                  style: type.bodyLarge.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              Text(
                formatShortDate(
                  occurrence.localDate.year,
                  occurrence.localDate.month,
                  occurrence.localDate.day,
                ),
                style: meta,
              ),
            ],
          ),
          if (entry.timing case final timing?) ...[
            const SizedBox(height: KhushuSpacing.xSmall),
            Text(timing.label, style: type.body),
          ],
          const SizedBox(height: KhushuSpacing.small),
          Text(
            'Window ${wall(occurrence.calculatedStart)}–'
            '${wall(occurrence.windowEnd)} · Planned ${wall(occurrence.actionAt)} '
            '(${describePrayerRule(occurrence.rule)})',
            style: meta,
          ),
          if (entry.preparingEvent case final prep?) ...[
            const SizedBox(height: KhushuSpacing.xSmall),
            Text(
              'Prep ${wall(prep.recordedAt)} · ${prep.planAdherence.label}',
              style: meta,
            ),
          ],
          if (entry.prayedEvent case final prayed?) ...[
            const SizedBox(height: KhushuSpacing.xSmall),
            Text(
              'Checked in ${wall(prayed.recordedAt)} · '
              '${prayed.planAdherence.label}',
              style: meta,
            ),
          ],
          const SizedBox(height: KhushuSpacing.xSmall),
          Text(
            '${snapshot.profile.location.label} · '
            '${snapshot.profile.settings.method.label} · '
            '${snapshot.profile.settings.madhhab.label} Asr',
            style: meta,
          ),
          // Last and quiet: detail for anyone who looks, not a headline.
          if (entry.strictLock case final lock?
              when !lock.at.isAfter(ref.watch(clockProvider)())) ...[
            const SizedBox(height: KhushuSpacing.xSmall),
            Text(
              strictLockLine(lock, wall),
              key: Key('strict-lock-${snapshot.id}'),
              style: meta,
            ),
          ],
          if (entry.canRespond) ...[
            const SizedBox(height: KhushuSpacing.small),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ArrivalScreen(occurrenceId: snapshot.id),
                  ),
                ),
                child: const Text('Record check-in'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// What is known about a Strict lock, kept short: asked for, then what the
/// phone saw. Never claims a lock the phone did not see.
String strictLockLine(StrictLockRecord lock, String Function(DateTime) wall) =>
    switch (lock.attempt) {
      null => 'Lock ${wall(lock.at)} · nothing recorded',
      StrictLockAttempt(:final attemptedAt, :final outcome, :final reason) =>
        switch (outcome) {
          StrictLockOutcome.locked => 'Locked ${wall(attemptedAt)}',
          StrictLockOutcome.alreadyLocked =>
            'Lock ${wall(attemptedAt)} · already locked',
          StrictLockOutcome.unconfirmed =>
            'Lock ${wall(attemptedAt)} · not confirmed',
          StrictLockOutcome.failed =>
            'Lock failed ${wall(attemptedAt)} · ${switch (reason) {
              'late' => 'too late',
              'notPermitted' => 'refused',
              'deviceAdminOff' => 'Device Admin off',
              'notificationsOff' => 'notifications off',
              _ => 'unknown',
            }}',
        },
    };
