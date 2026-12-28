import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Design v4 glossary (design-v4/DECISIONS.md, global rules and sections
/// 9, 13, 16): user-facing texts use one word per thing and no developer
/// jargon. This test keeps old or internal words from coming back.
///
/// Each rule is a pattern that must not appear in any string of the ARB
/// file, with the reason and the word to use instead.
void main() {
  Map<String, String> strings(String lang) {
    final m = jsonDecode(File('lib/l10n/app_$lang.arb').readAsStringSync()) as Map<String, dynamic>;
    return {
      for (final e in m.entries)
        if (!e.key.startsWith('@')) e.key: e.value as String,
    };
  }

  void check(String lang, Map<RegExp, String> rules) {
    final failures = <String>[];
    strings(lang).forEach((key, value) {
      for (final r in rules.entries) {
        if (r.key.hasMatch(value)) failures.add('$key: "${r.key.pattern}" -> ${r.value}\n  $value');
      }
    });
    expect(failures, isEmpty, reason: failures.join('\n'));
  }

  test('German texts follow the design v4 glossary', () {
    check('de', {
      RegExp(r'Verstärker'): 'Amp',
      RegExp(r'\bSlot'): 'Speicherplatz',
      RegExp(r'[Ss]ichern|[Gg]esichert'): 'Speichern / Gespeichert',
      RegExp(r'Szenen im Amp|Szenen-Speicherpl|Szenenplatz|Szenennamen'): 'Speicherplätze im Amp',
      RegExp(r'Leerlauf'): 'Bereit (status code 8)',
      RegExp(r'\bVpk\b'): 'Vp',
      RegExp(r'Bypass|umgangen|EQ überbrückt'): 'Filter überbrücken / an, aus',
      RegExp(r'Gruppenlaufzeit'): 'Laufzeit',
      RegExp(r'reserviert'): 'nutzt Band …',
      RegExp(r'Pegelanpassung'): 'Quellenabgleich',
      RegExp(r'Erneut setzen'): 'Erneut senden',
      RegExp(r'Amp hat anderen Wert'): 'Wert weicht ab',
      RegExp(r'Kein Lautsprecher erkannt'): 'Keine Last erkannt',
      RegExp(r'Ereignisprotokoll'): 'Protokoll',
      RegExp(r'\b[Tt]ipp(e|en)\b|antippen'): 'neutral wording ("wähle")',
      RegExp(r'wörtlich'): '1:1 aus der Datei',
      RegExp(r'Workaround|Einzelbefehl|geprüfte[mnr]? Import|per Import'): 'user language',
      RegExp(r'Plattform'): 'Firmware 1.18 / 1.19',
      RegExp(r'\bByte\b'): 'user language',
      RegExp(r'Telemetrie'): 'Live-Werte',
      RegExp(r'Emulator'): 'noch nicht am Amp geprüft',
      RegExp(r'verifiziert|unbestätigt|Unbestätigt|echten Amp|auf Hardware'):
          'noch nicht am Amp geprüft',
      RegExp(r'Platzhalter'): 'noch nicht am Amp geprüft',
      RegExp(r'Klasse G|\bG\{'): 'no gain class codes',
      RegExp(r'UDP \d'): 'port only in the support facts',
      RegExp(r'\bfolgt\b'): 'no placeholder rows',
    });
  });

  test('English texts follow the design v4 glossary', () {
    check('en', {
      RegExp(r'amplifier', caseSensitive: false): 'amp',
      RegExp(r'(?<=[a-z,;:]) Amps?\b'): 'lowercase "amp" in running text',
      RegExp(r'\bVpk\b'): 'Vp',
      // "bypassed" stays as the chain state of "Bypass filters" (DECISIONS 3c).
      RegExp(r'^Bypass$|EQ bypass'): 'Bypass filters / on, off',
      RegExp(r'reserved bands?|bands? reserved|[Rr]eserve bands'): 'uses band …',
      RegExp(r'Gain matching'): 'Source matching',
      RegExp(r'Set again'): 'Send again',
      RegExp(r'Amp has another value'): 'Value differs',
      RegExp(r'No speaker detected'): 'No load detected',
      RegExp(r'[Ee]vent log'): 'log',
      RegExp(r'\b[Tt]ap (Try|Retry|a cell)'): 'neutral wording ("choose")',
      RegExp(r'literally'): '1:1 from the file',
      RegExp(r'[Ww]orkaround|single command|verified import|by import'): 'user language',
      RegExp(r'[Pp]latform'): 'firmware 1.18 / 1.19',
      RegExp(r'\bbytes?\b'): 'user language',
      RegExp(r'[Tt]elemetry'): 'live values',
      RegExp(r'[Ee]mulator'): 'not yet checked on an amp',
      RegExp(r'[Uu]nverified|[Uu]nconfirmed|on a real amp|on hardware|on a device|not confirmed\)'):
          'not yet checked on an amp',
      RegExp(r'placeholder'): 'not yet checked on an amp',
      RegExp(r'Class G|\bG\{'): 'no gain class codes',
      RegExp(r'UDP \d'): 'port only in the support facts',
      RegExp(r'changed on (the )?device|device page'): 'amp',
    });
  });
}
