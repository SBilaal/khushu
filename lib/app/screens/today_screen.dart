import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khushu/app/theme/khushu_colors.dart';
import 'package:khushu/app/theme/khushu_layout.dart';
import 'package:khushu/app/theme/khushu_typography.dart';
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
