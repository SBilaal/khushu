import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

void registerKhushuFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    for (final entry in const {
      'Literata': 'literata',
      'Plus Jakarta Sans': 'plusjakartasans',
      'DM Mono': 'dmmono',
    }.entries) {
      final text = await rootBundle.loadString(
        'assets/fonts/${entry.value}/OFL.txt',
      );
      yield LicenseEntryWithLineBreaks([entry.key], text);
    }
  });
}
