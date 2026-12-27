import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hugeicons_stroke_font/hugeicons_stroke_font.dart';
import 'package:hugeicons/hugeicons.dart' as official;

void main() {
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
              Icon(HugeIcons.strokeRoundedHome01, size: 32, weight: 2.0),
            ],
          ),
        ),
      ),
    );

    expect(find.byIcon(HugeIcons.strokeRoundedHome01), findsNWidgets(2));
    final icons = tester.widgetList<Icon>(find.byType(Icon)).toList();
    expect(icons[0].size, 24);
    expect(icons[1].weight, 2.0);
  });
}
