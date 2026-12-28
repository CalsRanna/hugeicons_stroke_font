# hugeicons_stroke_font

A variable-stroke font build of [Hugeicons](https://hugeicons.com) (the free Stroke Rounded set) for Flutter's native `Icon` widget.

- Use `Icon(HugeIcons.strokeRoundedHome01, size: 24)` instead of the official `HugeIcon(icon: HugeIcons.strokeRoundedHome01)`.
- **Constant names match the official `hugeicons` package one-for-one**: all 6,107 names are present, including the ones the official package marks `@Deprecated` (also marked `@Deprecated` here and still usable).
- Adjustable stroke width on the CSS weight scale: `Icon(..., weight: 100 .. 900)`. `400` — also what `Icon` uses when `weight` is omitted — is Hugeicons' designed 1.5 stroke; `100` is the thinnest (0.5) and `900` the thickest (3.0).
- No `flutter_svg` dependency. Works anywhere `IconData` is accepted: `IconTheme`, `IconButton`, `NavigationBar`, and so on.
- Requires Flutter 3.10 or newer.

Currently generated from official `hugeicons` **4.5.0**.

## Usage

```yaml
dependencies:
  hugeicons_stroke_font: ^0.2.1
```

```dart
import 'package:hugeicons_stroke_font/hugeicons_stroke_font.dart';

Icon(HugeIcons.strokeRoundedHome01)                           // weight 400 -> stroke 1.5
Icon(HugeIcons.strokeRoundedHome01, size: 24, weight: 100)   // thinnest, stroke 0.5
Icon(HugeIcons.strokeRoundedSearch01, color: Colors.teal, weight: 700) // stroke 2.4
IconButton(icon: Icon(HugeIcons.strokeRoundedSettings02), onPressed: () {})
```

### Stroke width and the weight scale

The font's `wght` axis uses the CSS weight scale 100–900 with 400 as the default instance.
This matters because Flutter's `Icon` does not leave `wght` unset when `weight` is omitted:
it reads `IconTheme.of(context).weight`, whose fallback is `400.0`, and always passes
`FontVariation('wght', ...)`. Mapping 400 to the designed 1.5 stroke is what makes
`Icon(HugeIcons.strokeRoundedHome01)` render at 1.5.

| `weight` | stroke width |
|---|---|
| 100 | 0.5 |
| 200 | 0.83 |
| 300 | 1.17 |
| 400 (default) | 1.5 |
| 500 | 1.8 |
| 600 | 2.1 |
| 700 | 2.4 |
| 800 | 2.7 |
| 900 | 3.0 |

Values in between interpolate linearly on the 100–400 and 400–900 segments.

`Icon.weight` and `IconThemeData.weight` have been available since Flutter 3.10, and this
package requires Flutter 3.10 or newer, so the `weight` argument is always available —
there is no older-SDK fallback to reach for.

> Upgrading from 0.1.x: the axis was relabelled from literal stroke widths (0.5–3.0) to
> 100–900. Replace `weight: 0.5..3.0` calls with values from the table above; an omitted
> `weight` now renders at 1.5 instead of being clamped to the thickest stroke (3.0).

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
`lib/hugeicons_stroke_font.dart`, relabels the font's `wght` axis to 100 / 400 / 900 (see
above), and writes all 6,107 names in official order (with their `@Deprecated` annotations).
Its cache lives in `tool/.cache/` (gitignored).

After updating, run:

```sh
flutter pub get
flutter test
```

## Layout

```
lib/hugeicons_stroke_font.dart    generated: the HugeIcons class (6,107 IconData constants)
fonts/HugeIcons.otf               generated: variable font (wght 100–900, default 400 = stroke 1.5), ~8.8 MB
tool/bin/generate.dart            generator (kept in the git repo only, not in the pub package)
test/                             tests (including compile-time checks against the official names)
example/                          example app
```

## Notes

- The whole font is about 8.8 MB. Debug builds ship it as-is; release builds rely on
  Flutter's `--tree-shake-icons` (on by default) to subset it to the code points your app
  actually references.
- `IconData` must be a compile-time constant. Flutter's icon tree shaker scans the app for
  `IconData` instances, and if it finds one that is not constant it **fails the release
  build** with `This application cannot tree shake icons fonts.` — it does not fall back to
  bundling the whole font. The `HugeIcons` constants are `static const IconData`, so using
  them directly, or picking from a `const` list of them, is fine. If you really do need to
  construct an `IconData` at runtime, build with `--no-tree-shake-icons`; the full font is
  then bundled.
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
