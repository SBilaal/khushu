import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khushu/app/app.dart';
import 'package:khushu/app/theme/khushu_font_licenses.dart';
import 'package:khushu/core/bootstrap.dart';
import 'package:khushu/features/schedule/data/geonames_attribution.dart';
import 'package:khushu/features/schedule/presentation/schedule_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerKhushuFontLicenses();
  registerGeoNamesAttribution();
  final repository = await openLocalProfileRepository();
  runApp(
    ProviderScope(
      overrides: [profileRepositoryProvider.overrideWithValue(repository)],
      child: const KhushuApp(),
    ),
  );
}
