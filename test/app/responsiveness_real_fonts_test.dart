import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'responsiveness_sweep.dart';

/// The same sweep in the app's real fonts, where a word that breaks
/// mid-word ("Magh/rib") also fails.
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final manifest =
        jsonDecode(await rootBundle.loadString('FontManifest.json'))
            as List<dynamic>;
    for (final family in manifest.cast<Map<String, dynamic>>()) {
      final loader = FontLoader(family['family'] as String);
      for (final font
          in (family['fonts'] as List<dynamic>).cast<Map<String, dynamic>>()) {
        loader.addFont(
          rootBundle.load(Uri.decodeFull(font['asset'] as String)),
        );
      }
      await loader.load();
    }
  });

  responsivenessSweep(checkWords: true);
}
