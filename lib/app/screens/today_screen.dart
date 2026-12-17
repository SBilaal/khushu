import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khushu/app/theme/khushu_colors.dart';
import 'package:khushu/app/theme/khushu_layout.dart';
import 'package:khushu/app/theme/khushu_typography.dart';
import 'package:khushu/app/widgets/widgets.dart';
import 'package:khushu/features/plan/application/prayer_action_plan_coordinator.dart';
import 'package:khushu/features/plan/domain/check_in.dart';
import 'package:khushu/features/plan/domain/occurrence.dart';
import 'package:khushu/features/plan/domain/notification_wording.dart';
import 'package:khushu/features/plan/domain/prayer_action_plan.dart';
import 'package:khushu/features/plan/presentation/arrival_screen.dart';
import 'package:khushu/features/plan/presentation/plan_providers.dart';
import 'package:khushu/features/plan/presentation/plan_screen.dart';
import 'package:khushu/features/plan/presentation/silence_screens.dart';
import 'package:khushu/features/plan/presentation/strict_arrival_screens.dart';
import 'package:khushu/features/plan/domain/silence.dart';
import 'package:khushu/features/plan/presentation/plan_widgets.dart';
import 'package:khushu/features/schedule/application/prayer_schedule_service.dart';
import 'package:khushu/features/schedule/domain/calculation_settings.dart';
import 'package:khushu/features/schedule/domain/daily_schedule.dart';
import 'package:khushu/features/schedule/presentation/schedule_providers.dart';
import 'package:khushu/features/schedule/presentation/time_format.dart';
import 'package:khushu/features/onboarding/intro_screen.dart';
import 'package:khushu/features/onboarding/onboarding_repository.dart';
import 'package:khushu/features/onboarding/today_tour.dart';

/// The greeting shown while signed out (visual guideline, adaptation 3).
const todayGreeting = 'Assalamu alaikum.';

/// The controls the first-use tour points at.
typedef _TourTargets = ({
  GlobalKey nextPrayer,
  GlobalKey viewPlan,
  GlobalKey prayers,
  GlobalKey history,
});

/// Today (mockup `1a`): the next prayer, today's five prayers with their
/// factual status, or the first step of setup. On first launch the intro
/// comes first, and once the first plan is saved, a short tour.
class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({super.key});

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> {
  final _TourTargets _targets = (
    nextPrayer: GlobalKey(debugLabel: 'tour-next-prayer'),
    viewPlan: GlobalKey(debugLabel: 'tour-view-plan'),
    prayers: GlobalKey(debugLabel: 'tour-prayers'),
    history: GlobalKey(debugLabel: 'tour-history'),
  );

  /// Set once the tour ends, so it goes at once while the flag saves.
  var _tourDone = false;

  Future<void> _finishIntro({required bool setup}) async {
    await ref.read(onboardingRepositoryProvider).markIntroSeen();
    ref.invalidate(onboardingProvider);
    if (setup && mounted) await Navigator.of(context).pushNamed('/setup');
  }

  Future<void> _finishTour() async {
    setState(() => _tourDone = true);
    await ref.read(onboardingRepositoryProvider).setTourSeen(true);
    ref.invalidate(onboardingProvider);
  }

  @override
  Widget build(BuildContext context) {
    final today = ref.watch(todayScheduleProvider);
    final onboarding = ref.watch(onboardingProvider);
    // Unreadable flags count as seen: nothing is worse than an intro that
    // keeps coming back.
    final seen =
        onboarding.value ??
        (onboarding.hasError ? (introSeen: true, tourSeen: true) : null);
    if (today case AsyncData(value: null)) {
      if (seen == null) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      if (!seen.introSeen) {
        return IntroScreen(
          onFinish: () => _finishIntro(setup: true),
          onSkip: () => _finishIntro(setup: false),
        );
      }
    }
    if (seen != null && !seen.tourSeen) _tourDone = false;
    final touring =
        !_tourDone &&
        seen != null &&
        !seen.tourSeen &&
        today.value != null &&
        ref.watch(planStatusProvider).value?.plan != null &&
        (ModalRoute.of(context)?.isCurrent ?? true);
    final scaffold = Scaffold(
      appBar: AppBar(
        centerTitle: false,
        titleSpacing: KhushuSpacing.pageInset,
        title: const KhushuWordmark(variant: KhushuWordmarkVariant.dot),
        actions: [
          IconButton(
            key: _targets.history,
            tooltip: 'Habit history',
            icon: const Icon(Icons.history),
            onPressed: () => Navigator.of(context).pushNamed('/history'),
          ),
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.of(context).pushNamed('/settings'),
          ),
          const SizedBox(width: KhushuSpacing.small),
        ],
      ),
      body: SafeArea(
        child: today.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => const _Message(
            'Your saved schedule could not be opened on this phone.',
          ),
          data: (value) => value == null
              ? const _Welcome()
              : _Schedule(today: value, targets: _targets),
        ),
      ),
    );
    if (!touring) return scaffold;
    return Stack(
      children: [
        scaffold,
        Positioned.fill(
          child: TodayTour(
            tips: [
              (
                target: _targets.nextPrayer,
                text: 'Your next prayer, and when you\'ll be called to it.',
              ),
              (
                target: _targets.viewPlan,
                text:
                    'Change your times, how you\'re called, or turn '
                    'reminders off here.',
              ),
              (
                target: _targets.prayers,
                text:
                    'Today\'s prayers. After praying, you can note it with '
                    'I prayed. No reply is fine too.',
              ),
              (
                target: _targets.history,
                text: 'What happened, day by day. Only facts, never a score.',
              ),
            ],
            onDone: _finishTour,
          ),
        ),
      ],
    );
  }
}

/// Date line and greeting, shared by the welcome and the schedule.
class _Greeting extends StatelessWidget {
  const _Greeting({required this.date});

  final LocalDate? date;

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    final date = this.date;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (date != null) ...[
          Text(
            formatDayLine(date.year, date.month, date.day),
            style: type.meta.copyWith(color: context.khushuColors.textSupport),
          ),
          const SizedBox(height: KhushuSpacing.medium),
        ],
        Semantics(
          header: true,
          child: Text(todayGreeting, style: type.displayWelcome),
        ),
      ],
    );
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome();

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(KhushuSpacing.pageInset),
    children: [
      const _Greeting(date: null),
      const SizedBox(height: KhushuSpacing.relatedGap),
      Text(
        'Choose your city to see today\'s prayer times. Everything stays on '
        'this phone, and no account is needed.',
        style: context.khushuType.bodyLarge,
      ),
      const SizedBox(height: KhushuSpacing.sectionGap),
      FilledButton(
        onPressed: () => Navigator.of(context).pushNamed('/setup'),
        child: const Text('Get started'),
      ),
    ],
  );
}

class _Schedule extends ConsumerStatefulWidget {
  const _Schedule({required this.today, required this.targets});

  final TodaySchedule today;
  final _TourTargets targets;

  @override
  ConsumerState<_Schedule> createState() => _ScheduleState();
}

class _ScheduleState extends ConsumerState<_Schedule> {
  // "Begins in …" and Later/arrived states move with the clock.
  late final Timer _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(minutes: 1), (_) => _onTick());
  }

  /// Moves Today to the new day at midnight (which also rebuilds reminders);
  /// otherwise refreshes the "Begins in" countdown.
  void _onTick() {
    final schedule = widget.today.schedule;
    final now = ref.read(clockProvider)();
    if (ref.read(zoneConverterProvider).localDate(schedule.timeZone, now) !=
        schedule.date) {
      ref.invalidate(todayScheduleProvider);
    } else {
      setState(() {});
    }
  }

  /// Asks for notification permission; where the phone no longer asks, opens
  /// its notification settings instead (mockup `6c`).
  Future<void> _turnOnNotifications() async {
    final reminders = ref.read(reminderSchedulerProvider);
    if (!await reminders.requestPermission()) {
      await reminders.openNotificationSettings();
    }
    if (mounted) ref.invalidate(planStatusProvider);
  }

  /// How the last "End silence now" ended, and when that silence would
  /// have ended by itself. Shown until then, or until another silence
  /// starts, whichever is first; after that it is old news.
  ({SilenceStep step, DateTime until})? _silenceEnded;
  var _endingSilence = false;

  Future<void> _endSilence(DateTime until) async {
    setState(() => _endingSilence = true);
    SilenceStep? ended;
    try {
      ended = await ref.read(planCoordinatorProvider).endSilenceNow();
    } finally {
      if (mounted) {
        setState(() {
          _endingSilence = false;
          _silenceEnded = ended == null ? null : (step: ended, until: until);
        });
        ref.invalidate(planStatusProvider);
      }
    }
  }

  @override
  void dispose() {
    _tick.cancel();
    super.dispose();
  }

  void _openPlan(PlanStatus? status) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          PlanScreen(today: widget.today.schedule, current: status?.plan),
    ),
  );

  void _openArrival(OccurrenceSnapshot snapshot) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ArrivalScreen(occurrenceId: snapshot.id),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    final zones = ref.watch(zoneConverterProvider);
    final now = ref.watch(clockProvider)();
    final planStatus = ref.watch(planStatusProvider);
    final status = planStatus.value;
    final history = ref.watch(habitHistoryProvider).value;
    final (:profile, :schedule) = widget.today;
    final date = schedule.date;
    final exact = profile.settings.rounding == TimeRounding.none;
    String clock(DateTime instant) => (exact
        ? formatClockWithSeconds
        : formatClock)(zones.wallClock(schedule.timeZone, instant));

    // The next prayer today, or tomorrow's Fajr once Isha has begun.
    final upcomingToday = Prayer.values.where(
      (p) => schedule[p.time].isAfter(now),
    );
    final (nextPrayer, nextDate, nextAt) = upcomingToday.isNotEmpty
        ? (upcomingToday.first, date, schedule[upcomingToday.first.time])
        : (
            Prayer.fajr,
            date.addDays(1),
            ref
                .watch(calculatorProvider)
                .calculate(profile, date.addDays(1))[DailyTime.fajr],
          );
    final nextReminder = status?.upcoming
        .where(
          (r) =>
              r.delivery.trigger == DeliveryTrigger.arrival &&
              r.occurrence.prayer == nextPrayer &&
              r.occurrence.localDate == nextDate,
        )
        .firstOrNull;
    final detail = [
      if (nextDate != date) 'Tomorrow',
      'Begins in ${formatSpan(nextAt.difference(now))}',
      if (nextReminder != null)
        'reminder ${formatClock(zones.wallClock(nextReminder.occurrence.occurrence.timeZone, nextReminder.delivery.at))}',
    ].join(' · ');

    HabitOccurrenceEntry? entryFor(Prayer prayer) => history?.entries
        .where(
          (e) => e.snapshot.prayer == prayer && e.snapshot.localDate == date,
        )
        .firstOrNull;
    bool remindedLaterToday(Prayer prayer) =>
        status?.upcoming.any(
          (r) =>
              r.occurrence.prayer == prayer && r.occurrence.localDate == date,
        ) ??
        false;

    // Check-ins still open from earlier days; today's appear in Today's prayers.
    final earlierOpen = [
      for (final e
          in ref.watch(openCheckInsProvider).value ??
              const <HabitOccurrenceEntry>[])
        if (e.snapshot.localDate != date) e,
    ];
    // The ended card gives way to a new silence, and goes once the ended
    // one would have run out anyway. The minute tick re-checks it.
    final activeSilence = status?.activeSilence;
    if (activeSilence != null ||
        (_silenceEnded != null && !now.isBefore(_silenceEnded!.until))) {
      _silenceEnded = null;
    }
    final silenceEnded = _silenceEnded;
    final remindersOff =
        status != null && status.plan != null && !status.notificationsAllowed;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        KhushuSpacing.pageInset,
        KhushuSpacing.medium,
        KhushuSpacing.pageInset,
        KhushuSpacing.pageInset,
      ),
      children: [
        _Greeting(date: date),
        const SizedBox(height: KhushuSpacing.sectionGap),
        if (remindersOff)
          _RemindersOffCard(onTurnOn: _turnOnNotifications)
        else
          KeyedSubtree(
            key: widget.targets.nextPrayer,
            child: KhushuNextPrayerCard(
              key: const Key('next-prayer'),
              actionKey: widget.targets.viewPlan,
              prayer: nextPrayer.label,
              time: clock(nextAt),
              detail: detail,
              actionLabel: status?.plan == null
                  ? 'Set up reminders'
                  : 'View plan',
              onAction: planStatus.isLoading ? null : () => _openPlan(status),
            ),
          ),
        if (status != null && status.strictDisarmed) ...[
          const SizedBox(height: KhushuSpacing.relatedGap),
          _StrictDisarmedCard(
            disarm: status.plan!.strictDisarm!,
            onRepair: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const StrictRepairScreen(),
              ),
            ),
          ),
        ],
        if (activeSilence != null || silenceEnded != null) ...[
          const SizedBox(height: KhushuSpacing.relatedGap),
          SilenceCard(
            active: activeSilence,
            ended: silenceEnded?.step,
            wallClock: (utc) => zones.wallClock(schedule.timeZone, utc),
            onEnd: _endingSilence || activeSilence == null
                ? null
                : () => _endSilence(activeSilence.endAt),
          ),
        ],
        ..._planNotes(context, planStatus),
        const SizedBox(height: KhushuSpacing.sectionGap),
        KeyedSubtree(
          key: widget.targets.prayers,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const KhushuSectionHeading(title: 'Today\'s prayers'),
              const Divider(),
              for (final prayer in Prayer.values)
                _rhythmRow(
                  prayer: prayer,
                  time: clock(schedule[prayer.time]),
                  entry: entryFor(prayer),
                  arrived: !schedule[prayer.time].isAfter(now),
                  remindedLater: remindedLaterToday(prayer),
                  // Until the plan and history load, a begun prayer's state
                  // is unknown, not "No reminder".
                  known: history != null && status != null,
                ),
            ],
          ),
        ),
        if (earlierOpen.isNotEmpty) ...[
          const SizedBox(height: KhushuSpacing.sectionGap),
          const KhushuSectionHeading(title: 'Awaiting check-in'),
          const Divider(),
          for (final entry in earlierOpen)
            KhushuPrayerRow(
              name: entry.snapshot.prayer.label,
              time: formatShortDate(
                entry.snapshot.localDate.year,
                entry.snapshot.localDate.month,
                entry.snapshot.localDate.day,
              ),
              status: _markFor(entry.status),
              onTap: () => _openArrival(entry.snapshot),
            ),
        ],
        const SizedBox(height: KhushuSpacing.sectionGap),
        Text(
          '${profile.location.label} · ${profile.settings.method.label} · '
          '${profile.settings.madhhab.label} Asr · calculated on this phone',
          key: const Key('provenance'),
          style: type.meta.copyWith(color: colors.textSupport),
        ),
      ],
    );
  }

  Widget _rhythmRow({
    required Prayer prayer,
    required String time,
    required HabitOccurrenceEntry? entry,
    required bool arrived,
    required bool remindedLater,
    required bool known,
  }) {
    final row = switch (entry) {
      final entry? => KhushuPrayerRow(
        name: prayer.label,
        time: time,
        status: _markFor(entry.status),
        onTap: entry.canRespond ? () => _openArrival(entry.snapshot) : null,
      ),
      // Not yet begun, a reminder is still to come, or still loading.
      null when !arrived || remindedLater || !known => KhushuPrayerRow(
        name: prayer.label,
        time: time,
      ),
      // Begun with no planned reminder, so there is nothing to record.
      null => KhushuPrayerRow(
        name: prayer.label,
        time: time,
        stateLabel: 'No reminder',
      ),
    };
    return KeyedSubtree(key: Key('rhythm-${prayer.name}'), child: row);
  }

  List<Widget> _planNotes(
    BuildContext context,
    AsyncValue<PlanStatus> planStatus,
  ) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    Widget note(String text, {Key? key, Color? color}) => Padding(
      padding: const EdgeInsets.only(top: KhushuSpacing.medium),
      child: Text(
        text,
        key: key,
        style: type.body.copyWith(color: color ?? colors.textSupport),
      ),
    );
    return planStatus.when(
      loading: () => const [],
      error: (_, _) => [
        note(
          'Your reminders could not be updated. Reopen Khushu\' to try again.',
        ),
      ],
      data: (status) => [
        if (status.strictArmed)
          note(
            'Strict Arrival is armed. The screen locks once at each '
            'reminder.',
            key: const Key('strict-armed'),
          ),
        if (status.plan != null && status.notificationsAllowed)
          BackgroundLimitNote(limits: status.backgroundLimits),
        if (status.plan != null &&
            status.notificationsAllowed &&
            !status.exactTimingAllowed)
          KhushuCapabilityNote(
            key: const Key('exact-timing-off'),
            text: 'Reminders can arrive up to an hour late on this phone.',
            action: (
              label: 'Allow exact timing',
              onPressed: () =>
                  ref.read(reminderSchedulerProvider).openExactTimingSettings(),
            ),
          ),
        ?silenceInactiveNote(context, ref, status),
        // Only the repairable state: Discreet is the user's own choice.
        if (status.plan?.tier
            case InterventionTier.focused || InterventionTier.strict
            when status.notificationsAllowed &&
                status.wording == NotificationWording.detailed)
          FocusedCapabilityNote(status: status),
        if (status.finished)
          note(
            'This plan has no reminders left. Set it again when you are '
            'ready.',
          ),
      ],
    );
  }
}

/// Mockup `6c`: in place of the next prayer while a plan is on but this
/// phone blocks Khushu's notifications. A missing permission, stated plainly
/// with the way to fix it; the times below still show.
class _RemindersOffCard extends StatelessWidget {
  const _RemindersOffCard({required this.onTurnOn});

  final VoidCallback onTurnOn;

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    return Container(
      key: const Key('notifications-off'),
      padding: const EdgeInsets.all(KhushuSpacing.pageInset),
      decoration: BoxDecoration(
        color: colors.focusSurface,
        borderRadius: KhushuRadii.focus,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const KhushuEyebrow(
            'Reminders inactive',
            tone: KhushuEyebrowTone.focus,
          ),
          const SizedBox(height: 10),
          Text(
            'Notifications are off for Khushu\'.',
            style: type.titleSection.copyWith(color: colors.textOnFocus),
          ),
          const SizedBox(height: 10),
          Text(
            'Times still show here, but no reminder will arrive until '
            'notifications are allowed.',
            style: type.body.copyWith(color: colors.textOnFocusMuted),
          ),
          const SizedBox(height: KhushuSpacing.large),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colors.arrivalAction,
              foregroundColor: colors.arrivalActionText,
            ),
            onPressed: onTurnOn,
            child: const Text('Turn on notifications'),
          ),
        ],
      ),
    );
  }
}

/// Mockup `1j`'s entry on Today: Strict was disarmed and says why. Reminders
/// still arrive, as Focused; nothing re-arms until the user does.
class _StrictDisarmedCard extends StatelessWidget {
  const _StrictDisarmedCard({required this.disarm, required this.onRepair});

  final StrictDisarm disarm;
  final VoidCallback onRepair;

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    return Container(
      key: const Key('strict-disarmed'),
      padding: const EdgeInsets.all(KhushuSpacing.pageInset),
      decoration: BoxDecoration(
        color: colors.focusSurface,
        borderRadius: KhushuRadii.focus,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const KhushuEyebrow(
            'Strict Arrival disarmed',
            tone: KhushuEyebrowTone.focus,
          ),
          const SizedBox(height: 10),
          Text(
            StrictDisarmCause.of(disarm).title,
            style: type.titleSection.copyWith(color: colors.textOnFocus),
          ),
          const SizedBox(height: 10),
          Text(
            'Your reminders still arrive, as Focused. The screen will not '
            'lock until you arm Strict again.',
            style: type.body.copyWith(color: colors.textOnFocusMuted),
          ),
          const SizedBox(height: KhushuSpacing.large),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colors.arrivalAction,
              foregroundColor: colors.arrivalActionText,
            ),
            onPressed: onRepair,
            child: const Text('Repair Strict Arrival'),
          ),
        ],
      ),
    );
  }
}

KhushuStatus _markFor(PrayerStatus status) => switch (status) {
  PrayerStatus.prayed => KhushuStatus.prayed,
  PrayerStatus.preparing => KhushuStatus.preparing,
  PrayerStatus.unresolved => KhushuStatus.unresolved,
};

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(KhushuSpacing.pageInset),
    child: Text(text, style: context.khushuType.bodyLarge),
  );
}
