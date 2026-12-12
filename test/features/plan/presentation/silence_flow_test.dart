import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khushu/features/plan/domain/prayer_action_plan.dart';
import 'package:khushu/features/plan/domain/silence.dart';
import 'package:khushu/features/plan/presentation/prayer_time_screen.dart';
import 'package:khushu/features/schedule/data/adhan_prayer_times_calculator.dart';
import 'package:khushu/features/schedule/domain/calculation_settings.dart';
import 'package:khushu/features/schedule/domain/prayer_times_profile.dart';
import 'package:khushu/features/schedule/domain/schedule_location.dart';

import '../../../helpers/khushu_test_app.dart';
import '../../schedule/fakes.dart';
import '../fakes.dart';

/// Arrival actions 04: silence is chosen per prayer, access is explained
/// only once it is chosen, and Today shows silence while it holds.
void main() {
  const calculator = AdhanPrayerTimesCalculator();
  final london = testCities.first;
  final settings = CalculationSettings.defaultsFor(london.latitude);
  final profile = PrayerTimesProfile(
    location: ScheduleLocation.fromCity(london),
    timeZone: london.timeZone,
    settings: settings,
    resolved: calculator.resolve(settings),
    engine: calculator.engine,
  );

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        finder,
        200,
        scrollable: find.byType(Scrollable).last,
      );
    }
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> resume(WidgetTester tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
  }

  Future<void> armDhuhr(WidgetTester tester) async {
    await tapVisible(
      tester,
      find.textContaining('Set up reminders', findRichText: true),
    );
    await tapVisible(tester, find.byKey(const Key('toggle-dhuhr')));
    await tapVisible(tester, find.text('Save plan'));
  }

  testWidgets('silence is chosen from a prayer\'s action time; access is '
      'explained only once it is turned on, and the screen closes itself '
      'once access is allowed', (tester) async {
    final silence = FakeSilenceControl()..access = false;
    final silenceSettings = InMemorySilenceSettingsRepository();
    await pumpKhushu(
      tester,
      repository: InMemoryProfileRepository(profile),
      planStore: InMemoryPlanStore(),
      silence: silence,
      silenceSettings: silenceSettings,
    );
    await tester.pumpAndSettle();
    await tapVisible(
      tester,
      find.textContaining('Set up reminders', findRichText: true),
    );
    await tapVisible(tester, find.byKey(const Key('plan-dhuhr')));
    expect(find.text(prayerTimeHeadline), findsOneWidget);

    // 1i → 5a: off to begin with, and nothing asked for yet.
    final row = find.byKey(const Key('arrival-actions'));
    await tapVisible(tester, row);
    expect(find.text('At your action time, also…'), findsOneWidget);
    expect(find.text('For'), findsNothing);
    expect(silence.accessSettingsOpened, 0);

    // Turning it on explains access first (5c); "Not now" keeps the choice.
    await tapVisible(tester, find.byKey(const Key('silence-switch')));
    expect(
      find.text('Let the phone go quiet.', findRichText: true),
      findsOneWidget,
    );
    await tapVisible(tester, find.text('Not now'));
    expect(find.text('20 min'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('silence-access-missing')),
      100,
      scrollable: find.byType(Scrollable).last,
    );

    // 25 minutes, letting only alarms through.
    await tapVisible(tester, find.byTooltip('Longer silence'));
    expect(find.text('25 min'), findsOneWidget);
    await tapVisible(tester, find.text('Alarms only'));
    await tapVisible(tester, find.text('Save for Dhuhr'));
    expect(silenceSettings.settings.minutes, {Prayer.dhuhr: 25});
    expect(silenceSettings.settings.level, SilenceLevel.alarms);
    expect(find.byType(PrayerTimeScreen), findsOneWidget);
    expect(find.text('Silence · 25 min'), findsOneWidget);

    // Allowing access later: system settings, then back to Khushu'.
    await tapVisible(tester, row);
    await tapVisible(tester, find.text('Allow Do Not Disturb'));
    await tapVisible(tester, find.text('Open system settings'));
    expect(silence.accessSettingsOpened, 1);
    silence.access = true;
    await resume(tester);
    expect(find.text('At your action time, also…'), findsOneWidget);
    expect(find.byKey(const Key('silence-access-missing')), findsNothing);

    // Off again: the prayer loses its silence.
    await tapVisible(tester, find.byKey(const Key('silence-switch')));
    await tapVisible(tester, find.text('Save for Dhuhr'));
    expect(silenceSettings.settings.minutes, isEmpty);
    expect(find.text('Off'), findsWidgets);
  });

  testWidgets('without Do Not Disturb access, Today says silence is off and '
      'how to fix it; reminders are unaffected', (tester) async {
    final silence = FakeSilenceControl()..access = false;
    await pumpKhushu(
      tester,
      repository: InMemoryProfileRepository(profile),
      planStore: InMemoryPlanStore(),
      silence: silence,
      silenceSettings: InMemorySilenceSettingsRepository(
        SilenceSettings(minutes: {Prayer.dhuhr: 20}),
      ),
    );
    await tester.pumpAndSettle();
    await armDhuhr(tester);

    expect(find.byKey(const Key('silence-inactive')), findsOneWidget);
    expect(silence.pending, isEmpty);
    await tapVisible(tester, find.text('Allow Do Not Disturb'));
    expect(
      find.text('Let the phone go quiet.', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('Today shows silence while it holds, and "End silence now" '
      'says the previous setting is back', (tester) async {
    final store = InMemoryPlanStore();
    final silence = FakeSilenceControl();
    var now = testNow;
    await pumpKhushu(
      tester,
      repository: InMemoryProfileRepository(profile),
      planStore: store,
      clock: () => now,
      silence: silence,
      silenceSettings: InMemorySilenceSettingsRepository(
        SilenceSettings(minutes: {Prayer.dhuhr: 20}),
      ),
    );
    await tester.pumpAndSettle();
    await armDhuhr(tester);
    expect(find.byKey(const Key('silence-inactive')), findsNothing);
    expect(find.byKey(const Key('silence-active')), findsNothing);

    // The phone starts the next window.
    final next = silence.pending.values.reduce(
      (a, b) => a.startAt.isBefore(b.startAt) ? a : b,
    );
    silence.start(next.id, next.startAt);
    await resume(tester);
    expect(find.byKey(const Key('silence-active')), findsOneWidget);
    expect(find.textContaining('Silent until'), findsOneWidget);
    expect(
      find.text('Do Not Disturb · priority only · for Dhuhr'),
      findsOneWidget,
    );

    now = next.startAt.add(const Duration(minutes: 6));
    silence.now = () => now;
    await tapVisible(tester, find.text('End silence now'));
    expect(silence.endedEarly, [next.id]);
    expect(find.byKey(const Key('silence-active')), findsNothing);
    expect(find.textContaining('Silence ended at'), findsOneWidget);
    expect(find.text('Your previous setting is back.'), findsOneWidget);
    expect(store.silenceWindowsById[next.id]!.outcome, SilenceOutcome.restored);

    // Still there a minute later, while the silence would have lasted.
    now = now.add(const Duration(minutes: 1));
    await tester.pump(const Duration(minutes: 1));
    expect(find.byKey(const Key('silence-ended')), findsOneWidget);

    // Gone once that silence would have ended by itself.
    now = next.endAt;
    await tester.pump(const Duration(minutes: 1));
    expect(find.byKey(const Key('silence-ended')), findsNothing);
  });

  testWidgets('the "Silence ended" card gives way to a new silence and does '
      'not come back after it', (tester) async {
    final silence = FakeSilenceControl();
    var now = testNow;
    await pumpKhushu(
      tester,
      repository: InMemoryProfileRepository(profile),
      planStore: InMemoryPlanStore(),
      clock: () => now,
      silence: silence,
      silenceSettings: InMemorySilenceSettingsRepository(
        SilenceSettings(minutes: {Prayer.dhuhr: 20}),
      ),
    );
    await tester.pumpAndSettle();
    await armDhuhr(tester);
    final windows = silence.pending.values.toList()
      ..sort((a, b) => a.startAt.compareTo(b.startAt));
    final (first, second) = (windows[0], windows[1]);

    silence.start(first.id, first.startAt);
    now = first.startAt.add(const Duration(minutes: 2));
    silence.now = () => now;
    await resume(tester);
    await tapVisible(tester, find.text('End silence now'));
    expect(find.byKey(const Key('silence-ended')), findsOneWidget);

    // Another silence starts while the ended card is showing.
    silence.start(second.id, second.startAt);
    await resume(tester);
    expect(find.byKey(const Key('silence-active')), findsOneWidget);
    expect(find.byKey(const Key('silence-ended')), findsNothing);

    // It ends by itself: no card from earlier comes back.
    silence.end(second.id, second.endAt);
    await resume(tester);
    expect(find.byKey(const Key('silence-active')), findsNothing);
    expect(find.byKey(const Key('silence-ended')), findsNothing);
  });
}
