import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khushu/app/theme/khushu_colors.dart';
import 'package:khushu/app/theme/khushu_layout.dart';
import 'package:khushu/app/theme/khushu_typography.dart';
import 'package:khushu/features/plan/application/prayer_action_plan_coordinator.dart';
import 'package:khushu/features/plan/domain/occurrence.dart';
import 'package:khushu/features/plan/presentation/arrival_screen.dart';
import 'package:khushu/features/plan/presentation/plan_providers.dart';
import 'package:khushu/features/plan/presentation/plan_screen.dart';
import 'package:khushu/features/schedule/application/prayer_schedule_service.dart';
import 'package:khushu/features/schedule/domain/calculation_settings.dart';
import 'package:khushu/features/schedule/presentation/calculation_settings_screen.dart';
import 'package:khushu/features/schedule/presentation/schedule_providers.dart';
import 'package:khushu/features/schedule/presentation/time_format.dart';

/// Today's offline-calculated schedule, or the first step of setup.
class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayScheduleProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text("khushu'"),
        actions: [
          IconButton(
            tooltip: 'Habit history',
            icon: const Icon(Icons.history),
            onPressed: () => Navigator.of(context).pushNamed('/history'),
          ),
          IconButton(
            tooltip: 'Appearance preview',
            icon: const Icon(Icons.palette_outlined),
            onPressed: () => Navigator.of(context).pushNamed('/preview'),
          ),
        ],
      ),
      body: SafeArea(
        child: today.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => const _Message(
            'Your saved schedule could not be opened on this phone.',
          ),
          data: (value) =>
              value == null ? const _Welcome() : _Schedule(today: value),
        ),
      ),
    );
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome();

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(KhushuSpacing.pageInset),
    children: [
      Text('Today', style: context.khushuType.displayWelcome),
      const SizedBox(height: KhushuSpacing.relatedGap),
      const Text('Make room for prayer.'),
      const SizedBox(height: KhushuSpacing.xSmall),
      const Text(
        'Choose your city to see today\'s prayer times. Everything stays on '
        'this phone, and no account is needed.',
      ),
      const SizedBox(height: KhushuSpacing.sectionGap),
      FilledButton(
        onPressed: () => Navigator.of(context).pushNamed('/choose-city'),
        child: const Text('Get started'),
      ),
    ],
  );
}

class _Schedule extends ConsumerWidget {
  const _Schedule({required this.today});

  final TodaySchedule today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    final zones = ref.watch(zoneConverterProvider);
    final (:profile, :schedule) = today;
    final exact = profile.settings.rounding == TimeRounding.none;
    return ListView(
      padding: const EdgeInsets.all(KhushuSpacing.pageInset),
      children: [
        Text('Today', style: type.displayWelcome),
        const SizedBox(height: KhushuSpacing.small),
        Text(profile.location.label, style: type.bodyLarge),
        Text(
          formatLongDate(
            schedule.date.year,
            schedule.date.month,
            schedule.date.day,
          ),
          style: type.meta.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: KhushuSpacing.sectionGap),
        for (final time in DailyTime.values) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: KhushuSpacing.medium),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Text(
                    time.label,
                    style: time == DailyTime.sunrise
                        ? type.bodyLarge
                        : type.titleSection,
                  ),
                ),
                Text(
                  (exact ? formatClockWithSeconds : formatClock)(
                    zones.wallClock(schedule.timeZone, schedule[time]),
                  ),
                  key: Key('time-${time.name}'),
                  style: type.displayPrayer,
                ),
              ],
            ),
          ),
          if (time != DailyTime.isha) const Divider(),
        ],
        const SizedBox(height: KhushuSpacing.sectionGap),
        Text(
          '${profile.settings.method.label} · '
          '${profile.settings.madhhab.label} Asr · calculated on this phone',
          style: type.body,
        ),
        const SizedBox(height: KhushuSpacing.relatedGap),
        OutlinedButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => CalculationSettingsScreen(
                location: profile.location,
                timeZone: profile.timeZone,
                initialSettings: profile.settings,
              ),
            ),
          ),
          child: const Text('Calculation settings'),
        ),
        const SizedBox(height: KhushuSpacing.sectionGap),
        _AwaitingSection(today: today),
        _PlanSection(today: today),
      ],
    );
  }
}

/// Occurrences whose planned time has arrived and are awaiting a voluntary
/// check-in (`unresolved` or `preparing`).
class _AwaitingSection extends ConsumerWidget {
  const _AwaitingSection({required this.today});

  final TodaySchedule today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(habitHistoryProvider).value;
    if (history == null) return const SizedBox.shrink();
    final awaiting = history.entries.where((e) => e.canRespond).toList();
    if (awaiting.isEmpty) return const SizedBox.shrink();

    final type = context.khushuType;
    final zones = ref.watch(zoneConverterProvider);
    final todayDate = today.schedule.date;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Awaiting check-in', style: type.titleSection),
        const SizedBox(height: KhushuSpacing.small),
        for (final (i, entry) in awaiting.indexed) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: KhushuSpacing.small),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(entry.snapshot.prayer.label, style: type.bodyLarge),
                      Text(
                        '${entry.status.label} · '
                        '${formatClock(zones.wallClock(entry.snapshot.occurrence.timeZone, entry.snapshot.actionAt))}'
                        '${entry.snapshot.localDate == todayDate ? '' : ' · ${formatShortDate(entry.snapshot.localDate.year, entry.snapshot.localDate.month, entry.snapshot.localDate.day)}'}',
                        style: type.meta,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: KhushuSpacing.small),
                OutlinedButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          ArrivalScreen(occurrenceId: entry.snapshot.id),
                    ),
                  ),
                  child: const Text('Respond'),
                ),
              ],
            ),
          ),
          if (i < awaiting.length - 1) const Divider(),
        ],
        const SizedBox(height: KhushuSpacing.sectionGap),
      ],
    );
  }
}

/// The personal action plan: its upcoming reminders, or an invitation to
/// set one up.
class _PlanSection extends ConsumerWidget {
  const _PlanSection({required this.today});

  final TodaySchedule today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = context.khushuType;
    final status = ref.watch(planStatusProvider);
    final zones = ref.watch(zoneConverterProvider);
    final todayDate = today.schedule.date;

    void openPlan(PlanStatus? current) => Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            PlanScreen(today: today.schedule, current: current?.plan),
      ),
    );

    String when(UpcomingReminder reminder) {
      final occurrence = reminder.occurrence.occurrence;
      final wall = zones.wallClock(occurrence.timeZone, reminder.delivery.at);
      final day = switch (occurrence.localDate) {
        final d when d == todayDate => 'today',
        final d when d == todayDate.addDays(1) => 'tomorrow',
        final d => formatShortDate(d.year, d.month, d.day),
      };
      return '${formatClock(wall)} $day';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Prayer plan', style: type.titleSection),
        const SizedBox(height: KhushuSpacing.xSmall),
        ...status.when(
          loading: () => [const LinearProgressIndicator()],
          error: (_, _) => [
            Text(
              'Your reminders could not be updated. Reopen Khushu\' to try '
              'again.',
              style: type.body,
            ),
          ],
          data: (status) => [
            if (status.plan == null)
              Text(
                'Get a reminder at your own time for the prayers you choose.',
                style: type.body,
              )
            else ...[
              Text(
                '${status.plan!.tier.label} reminders · '
                '${status.plan!.arming.label.toLowerCase()}',
                style: type.body,
              ),
              if (!status.notificationsAllowed) ...[
                const SizedBox(height: KhushuSpacing.small),
                Text(
                  'Notifications are off for Khushu\', so reminders will not '
                  'appear. You can turn them on in your phone\'s settings.',
                  key: const Key('notifications-off'),
                  style: type.body.copyWith(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ],
              const SizedBox(height: KhushuSpacing.small),
              if (status.finished)
                Text(
                  'This plan has no reminders left. Set it again when you '
                  'are ready.',
                  style: type.body,
                )
              else
                for (final reminder in status.upcoming.take(3))
                  if (reminder.delivery.trigger == DeliveryTrigger.arrival)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: KhushuSpacing.xSmall,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              reminder.occurrence.prayer.label,
                              style: type.bodyLarge,
                            ),
                          ),
                          Text(
                            when(reminder),
                            key: Key(
                              'reminder-${reminder.occurrence.prayer.name}-'
                              '${reminder.occurrence.localDate}',
                            ),
                            style: type.meta,
                          ),
                        ],
                      ),
                    )
                  else
                    InkWell(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ArrivalScreen(
                            occurrenceId: reminder.occurrence.id,
                          ),
                        ),
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minHeight: KhushuSpacing.touchMin,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(switch (reminder.delivery.trigger) {
                                DeliveryTrigger.followUp =>
                                  '${reminder.occurrence.prayer.label} · follow-up',
                                DeliveryTrigger.completionPrompt =>
                                  '${reminder.occurrence.prayer.label} · check-in',
                                DeliveryTrigger.arrival =>
                                  reminder.occurrence.prayer.label,
                              }, style: type.bodyLarge),
                            ),
                            Text(
                              when(reminder),
                              key: Key(
                                'delivery-${reminder.delivery.trigger.name}-'
                                '${reminder.occurrence.prayer.name}-'
                                '${reminder.occurrence.localDate}',
                              ),
                              style: type.meta,
                            ),
                          ],
                        ),
                      ),
                    ),
            ],
            const SizedBox(height: KhushuSpacing.relatedGap),
            OutlinedButton(
              onPressed: () => openPlan(status),
              child: Text(
                status.plan == null ? 'Set up reminders' : 'Edit plan',
              ),
            ),
            const SizedBox(height: KhushuSpacing.small),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pushNamed('/history'),
              child: const Text('Habit history'),
            ),
          ],
        ),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(KhushuSpacing.pageInset),
    child: Text(text, style: context.khushuType.bodyLarge),
  );
}
