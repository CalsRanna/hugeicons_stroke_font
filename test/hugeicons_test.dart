import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hugeicons_stroke_font/hugeicons_stroke_font.dart';
import 'package:hugeicons/hugeicons.dart' as official;

/// Reads the (min, default, max) user coordinates of the font's `wght` axis.
(double, double, double) _wghtAxis(String fontPath) {
  final bytes = File(fontPath).readAsBytesSync();
  final data = ByteData.sublistView(bytes);
  final numTables = data.getUint16(4);
  var fvar = -1;
  for (var i = 0; i < numTables; i++) {
    final entry = 12 + i * 16;
    if (String.fromCharCodes(bytes.sublist(entry, entry + 4)) == 'fvar') {
      fvar = data.getUint32(entry + 8);
    }
  }
  expect(fvar, isNonNegative, reason: 'font has no fvar table');
  final axesArrayOffset = data.getUint16(fvar + 4);
  final axisCount = data.getUint16(fvar + 8);
  final axisSize = data.getUint16(fvar + 10);
  for (var i = 0; i < axisCount; i++) {
    final axis = fvar + axesArrayOffset + i * axisSize;
    if (String.fromCharCodes(bytes.sublist(axis, axis + 4)) == 'wght') {
      double fixed(int offset) => data.getInt32(offset) / 65536.0;
      return (fixed(axis + 4), fixed(axis + 8), fixed(axis + 12));
    }
  }
  fail('font has no wght axis');
}

void main() {
  test('wght axis uses the CSS scale so Icon default (400) is stroke 1.5', () {
    expect(_wghtAxis('fonts/HugeIcons.otf'), (100.0, 400.0, 900.0));
  });

  test('constants are IconData and match official names', () {
    expect(HugeIcons.strokeRoundedHome01, isA<IconData>());
    expect(HugeIcons.strokeRoundedArrowLeft01, isA<IconData>());
    expect(HugeIcons.strokeRounded1stBracket, isA<IconData>());
    expect(HugeIcons.strokeRounded24HoursClock, isA<IconData>());
    expect(HugeIcons.strokeRoundedGoBackward10Sec, isA<IconData>());
    expect(HugeIcons.strokeRoundedHome01.fontFamily, 'HugeIcons');
    expect(HugeIcons.strokeRoundedHome01.fontPackage, 'hugeicons_stroke_font');

    // The same official names exist on the official package.
    expect(official.HugeIcons.strokeRoundedHome01, isA<List<List<dynamic>>>());
    expect(
      official.HugeIcons.strokeRoundedArrowLeft01,
      isA<List<List<dynamic>>>(),
    );
  });

  test('official deprecated aliases keep working', () {
    // ignore: deprecated_member_use
    expect(HugeIcons.strokeRounded3DMove, HugeIcons.strokeRounded3dMove);
    // ignore: deprecated_member_use
    expect(HugeIcons.strokeRounded0Circle, HugeIcons.strokeRoundedZeroCircle);
  });

  test('names differing only by case are distinct glyphs', () {
    expect(
      HugeIcons.strokeRoundedTrademark,
      isNot(HugeIcons.strokeRoundedTradeMark),
    );
    expect(
      HugeIcons.strokeRoundedFingerprintScan,
      isNot(HugeIcons.strokeRoundedFingerPrintScan),
    );
    expect(
      HugeIcons.strokeRoundedFullscreen,
      isNot(HugeIcons.strokeRoundedFullScreen),
    );
  });

  testWidgets('Icon widget accepts HugeIcons constants', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              Icon(HugeIcons.strokeRoundedHome01, size: 24),
              Icon(HugeIcons.strokeRoundedHome01, size: 32, weight: 900),
            ],
          ),
        ),
      ),
    );

    expect(find.byIcon(HugeIcons.strokeRoundedHome01), findsNWidgets(2));
    final icons = tester.widgetList<Icon>(find.byType(Icon)).toList();
    expect(icons[0].size, 24);
    expect(icons[1].weight, 900);
  });
}
