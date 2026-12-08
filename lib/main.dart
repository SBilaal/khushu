import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khushu/app/app.dart';
import 'package:khushu/app/theme/khushu_font_licenses.dart';
import 'package:khushu/core/bootstrap.dart';
import 'package:khushu/features/plan/data/drift_plan_store.dart';
import 'package:khushu/features/plan/data/local_notification_scheduler.dart';
import 'package:khushu/features/plan/presentation/plan_providers.dart';
import 'package:khushu/features/schedule/data/drift_profile_repository.dart';
import 'package:khushu/features/schedule/data/geonames_attribution.dart';
import 'package:khushu/features/schedule/presentation/schedule_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerKhushuFontLicenses();
  registerGeoNamesAttribution();
  final database = await openLocalDatabase();
  final planStore = DriftPlanStore(database);
  runApp(
    ProviderScope(
      overrides: [
        profileRepositoryProvider.overrideWithValue(
          DriftProfileRepository(database),
        ),
        actionPlanRepositoryProvider.overrideWithValue(planStore),
        occurrenceStoreProvider.overrideWithValue(planStore),
        reminderSchedulerProvider.overrideWithValue(
          LocalNotificationScheduler(),
        ),
      ],
      child: const KhushuApp(),
    ),
  );
}
