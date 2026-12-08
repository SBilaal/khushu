import 'package:flutter/foundation.dart';

/// Credits the bundled city list, as its CC BY 4.0 licence requires.
void registerGeoNamesAttribution() {
  LicenseRegistry.addLicense(
    () => Stream.value(
      const LicenseEntryWithLineBreaks(
        ['GeoNames'],
        'City names, coordinates and time zones are from GeoNames '
        '(https://www.geonames.org), cities15000 export, licensed under '
        'the Creative Commons Attribution 4.0 License '
        '(https://creativecommons.org/licenses/by/4.0/). The data was '
        'converted to a compact table; names and values are unchanged.',
      ),
    ),
  );
}
