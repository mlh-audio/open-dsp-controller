import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Every English string has a German translation with the same
/// placeholders (section 14.3).
void main() {
  Map<String, dynamic> arb(String lang) =>
      jsonDecode(File('lib/l10n/app_$lang.arb').readAsStringSync()) as Map<String, dynamic>;
  Set<String> keys(Map<String, dynamic> m) => m.keys.where((k) => !k.startsWith('@')).toSet();
  Set<String> placeholders(String s) =>
      RegExp(r'\{(\w+)\}').allMatches(s).map((m) => m.group(1)!).toSet();

  test('German ARB has every key with the same placeholders', () {
    final en = arb('en');
    final de = arb('de');
    expect(keys(de), keys(en));
    for (final k in keys(en)) {
      expect(placeholders(de[k] as String), placeholders(en[k] as String), reason: k);
    }
  });
}
