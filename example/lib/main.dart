import 'package:flutter/material.dart';
import 'package:hugeicons_stroke_font/hugeicons_stroke_font.dart';

void main() => runApp(const ExampleApp());

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'hugeicons_stroke_font example',
      theme: ThemeData(colorSchemeSeed: Colors.indigo),
      home: const _HomePage(),
    );
  }
}

class _HomePage extends StatefulWidget {
  const _HomePage();

  @override
  State<_HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<_HomePage> {
  double _weight = 400;
  double _size = 32;

  static const _icons = <IconData>[
    HugeIcons.strokeRoundedHome01,
    HugeIcons.strokeRoundedSearch01,
    HugeIcons.strokeRoundedSettings02,
    HugeIcons.strokeRoundedUser,
    HugeIcons.strokeRoundedArrowLeft01,
    HugeIcons.strokeRoundedArrowRight01,
    HugeIcons.strokeRoundedHeart,
    HugeIcons.strokeRoundedStar,
    HugeIcons.strokeRoundedNotification01,
    HugeIcons.strokeRoundedShoppingCart01,
    HugeIcons.strokeRoundedCalendar03,
    HugeIcons.strokeRoundedCamera01,
    HugeIcons.strokeRoundedCloud,
    HugeIcons.strokeRoundedMenu01,
    HugeIcons.strokeRoundedBarChart,
    HugeIcons.strokeRoundedAiChat01,
    HugeIcons.strokeRoundedFingerprintScan,
    HugeIcons.strokeRoundedTrademark,
    // ignore: deprecated_member_use
    HugeIcons.strokeRounded3DMove,
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('hugeicons_stroke_font')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              children: [
                Row(
                  children: [
                    const SizedBox(width: 56, child: Text('weight')),
                    Expanded(
                      child: Slider(
                        value: _weight,
                        min: 100,
                        max: 900,
                        divisions: 32,
                        label: _weight.toStringAsFixed(0),
                        onChanged: (v) => setState(() => _weight = v),
                      ),
                    ),
                    SizedBox(
                      width: 40,
                      child: Text(_weight.toStringAsFixed(0)),
                    ),
                  ],
                ),
                Row(
                  children: [
                    const SizedBox(width: 56, child: Text('size')),
                    Expanded(
                      child: Slider(
                        value: _size,
                        min: 16,
                        max: 64,
                        divisions: 12,
                        label: _size.toStringAsFixed(0),
                        onChanged: (v) => setState(() => _size = v),
                      ),
                    ),
                    SizedBox(width: 40, child: Text(_size.toStringAsFixed(0))),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: GridView.count(
              crossAxisCount: 4,
              children: [
                for (final icon in _icons)
                  Icon(icon, size: _size, weight: _weight),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
