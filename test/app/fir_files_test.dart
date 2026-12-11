// Reading FIR coefficient files for the FIR panel (U4 part 2, spec 5.4).

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/app/fir_files.dart';
import 'package:open_dsp_controller/core/core.dart';

PickedFile text(String name, String body) =>
    PickedFile(name, Uint8List.fromList(utf8.encode(body)));

void main() {
  test('CSV and text files: values, zero padding, name from the file name', () {
    final f = FirFileImport.read(text('Top Corr 3.csv', '1.0, 0.5\n-0.25;0.125\n# comment\n'));
    expect(f.import.valuesInFile, 4);
    expect(f.import.padded, isTrue);
    expect(f.import.taps.length, FirFilter.tapCount);
    expect(f.import.taps.sublist(0, 5), [1.0, 0.5, -0.25, 0.125, 0.0]);
    expect(f.proposedName, 'Top Corr 3');
    expect(f.import.toFilter(f.proposedName).name, 'Top Corr 3');

    final full = FirFileImport.read(
      text('full.txt', List.generate(512, (i) => i == 0 ? '1' : '0').join('\n')),
    );
    expect(full.import.padded, isFalse);
  });

  test('names: non-ASCII replaced, cut to 32 characters, never empty', () {
    expect(FirFileImport.proposeName('Höhen-Korrektur.txt'), 'H_hen-Korrektur');
    expect(FirFileImport.proposeName('${'x' * 40}.csv'), 'x' * 32);
    expect(FirFileImport.proposeName('.csv'), '.csv');
    expect(FirFileImport.proposeName('   .txt'), 'FIR');
  });

  test('unusable files are refused with FIR_FILE_INVALID and a reason', () {
    void refused(PickedFile f, Matcher reason, {bool spreadsheet = false}) {
      try {
        FirFileImport.read(f);
        fail('accepted ${f.name}');
      } on FirFileException catch (e) {
        expect(e.reason, reason);
        expect(e.spreadsheet, spreadsheet);
        expect(e.problem.code, ProblemCode.firFileInvalid);
        expect(e.problem.toString(), isNot(contains(f.name)), reason: 'no file names in problems');
      }
    }

    refused(text('a.csv', '1, x'), contains('line 1'));
    refused(text('a.csv', '1, 200'), contains('outside'));
    refused(text('a.csv', List.filled(513, '0').join('\n')), contains('more than 512'));
    refused(text('a.csv', ''), contains('no coefficients'));
    refused(PickedFile('a.xls', Uint8List(16)), contains('spreadsheet'), spreadsheet: true);
    refused(PickedFile('a.xlsx', Uint8List(16)), contains('spreadsheet'), spreadsheet: true);
    refused(PickedFile('a.bin', Uint8List.fromList([0, 0, 128, 63])), contains('binary'));
    refused(PickedFile('big.txt', Uint8List(FirFileImport.maxBytes + 1)), contains('larger'));
  });

  test('Latin-1 files are read', () {
    final f = FirFileImport.read(
      PickedFile('l.txt', Uint8List.fromList(latin1.encode('; Höhe\n0.5'))),
    );
    expect(f.import.valuesInFile, 1);
  });
}
