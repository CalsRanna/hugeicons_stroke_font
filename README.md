# hugeicons_stroke_font

A variable-stroke font build of [Hugeicons](https://hugeicons.com) (the free Stroke Rounded set) for Flutter's native `Icon` widget.

- Use `Icon(HugeIcons.strokeRoundedHome01, size: 24)` instead of the official `HugeIcon(icon: HugeIcons.strokeRoundedHome01)`.
- **Constant names match the official `hugeicons` package one-for-one**: all 6,107 names are present, including the ones the official package marks `@Deprecated` (also marked `@Deprecated` here and still usable).
- Adjustable stroke width: `Icon(..., weight: 0.5 .. 3.0)`; defaults to 1.5 (Hugeicons' designed width).
- No `flutter_svg` dependency. Works anywhere `IconData` is accepted: `IconTheme`, `IconButton`, `NavigationBar`, and so on.

Currently generated from official `hugeicons` **4.5.0**.

## Usage

```yaml
dependencies:
  hugeicons_stroke_font: ^0.1.1
```

```dart
import 'package:hugeicons_stroke_font/hugeicons_stroke_font.dart';

Icon(HugeIcons.strokeRoundedHome01)                          // default 1.5
Icon(HugeIcons.strokeRoundedHome01, size: 24, weight: 0.5)  // thin
Icon(HugeIcons.strokeRoundedSearch01, color: Colors.teal, weight: 2)
IconButton(icon: Icon(HugeIcons.strokeRoundedSettings02), onPressed: () {})
```

`Icon.weight` requires Flutter 3.16+. On older Flutter versions use
`Text(String.fromCharCode(HugeIcons.strokeRoundedHome01.codePoint), style: TextStyle(fontFamily: HugeIcons.fontFamily, package: HugeIcons.fontPackage, fontSize: 24, fontVariations: [FontVariation('wght', 1.5)]))`.

## Naming

- `HugeIcons.strokeRoundedXxx` corresponds one-to-one with the names in the official `HugeIcons` class (6,107 names in 4.5.0).
- 6,033 of them are real glyphs; 74 are aliases with identical geometry (for example, the officially deprecated `strokeRounded3DMove` and the current `strokeRounded3dMove` render the same glyph). Aliases are declared as `= target constant`.
- Names that differ only in case (such as `strokeRoundedTrademark` and `strokeRoundedTradeMark`) are two different icons and are kept as separate glyphs.
- The short-name aliases in the official `styles/stroke_rounded.dart` (`HugeIconsStrokeRounded.abacus`, etc.) are not part of the public `HugeIcons` API and are not provided by this package.

## Updating the icon set

Requires Dart 3.11+ (a requirement of fontify_plus).

```sh
cd tool
dart pub get
dart run bin/generate.dart 4.5.0     # the official hugeicons version to build from
```

The generator downloads the official `hugeicons-<version>.tar.gz` from pub.dev, parses
`lib/hugeicons.dart` and `lib/styles/stroke_rounded.dart` to collect every official name and
its SVG element data, rebuilds each unique glyph as an SVG (the file name is the official
identifier), runs `fontify_plus` to produce the variable font `fonts/HugeIcons.otf` and
`lib/hugeicons_stroke_font.dart`, and writes all 6,107 names in official order (with their
`@Deprecated` annotations). Its cache lives in `tool/.cache/` (gitignored).

After updating, run:

```sh
flutter pub get
flutter test
```

## Layout

```
lib/hugeicons_stroke_font.dart    generated: the HugeIcons class (6,107 IconData constants)
fonts/HugeIcons.otf               generated: variable font (wght 0.5–3.0, default 1.5), ~8.8 MB
tool/bin/generate.dart            generator (kept in the git repo only, not in the pub package)
test/                             tests (including compile-time checks against the official names)
example/                          example app
```

## Notes

- The whole font is about 8.8 MB in debug builds. Release builds rely on Flutter's
  `--tree-shake-icons` (on by default) to keep only the icons you use. Picking `IconData`
  dynamically (non-constant) pulls the entire font into the bundle.
- 31 icons are drawn with two different stroke widths; a variable font applies one width per
  glyph, so those differences are lost.
- Multi-layer `opacity` effects in the official data cannot be expressed by a single-color
  glyph (a font glyph has one color).
- Only the free Stroke Rounded style is included. Solid / Duotone / Twotone / Bulk belong to
  Hugeicons Pro and require a separate license if you want to generate them.
- If you rename the package, update both `name` in `pubspec.yaml` and `_packageName` in
  `tool/bin/generate.dart`, then regenerate.

## License

MIT. The icon artwork is © Hugeicons and used under the MIT license of their free icon set;
see `LICENSE`.
