import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Registers the licences of the bundled fonts with Flutter's
/// [LicenseRegistry], so `showLicensePage()` lists them next to the SDK and
/// package licences (UI spec 14.2, NOTICE).
void registerFontLicenses({AssetBundle? bundle}) {
  if (_registered) return;
  _registered = true;
  final b = bundle ?? rootBundle;
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const [
      'Inter',
    ], await b.loadString('assets/fonts/inter/OFL.txt'));
    yield LicenseEntryWithLineBreaks(const [
      'JetBrains Mono',
    ], await b.loadString('assets/fonts/jetbrains_mono/OFL.txt'));
  });
}

bool _registered = false;
