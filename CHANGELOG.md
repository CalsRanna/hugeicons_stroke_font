## 0.2.0

* **Breaking:** the font's `wght` axis now uses the CSS weight scale
  100–900 with 400 as the default instance, instead of literal stroke widths
  0.5–3.0. Flutter's `Icon` sends `FontVariation('wght', 400)` when `weight`
  is omitted (via `IconThemeData.weight`), which previously clamped to 3.0;
  now 400 draws the designed 1.5 stroke.
* `weight` mapping: 100 = stroke 0.5 (thinnest), 400 = 1.5 (default),
  900 = 3.0 (thickest), interpolated linearly on both sides
  (e.g. 700 = 2.4). Replace old literal `weight: 0.5..3.0` values with the
  new scale.
* Generator: relabel the `wght` axis in the built font; test asserts the
  axis values.

## 0.1.1

* English README.
* Add `repository` metadata pointing at the GitHub repository.

## 0.1.0

* Initial release.
* Hugeicons free Stroke Rounded set (official `hugeicons` 4.5.0) as a
  variable-stroke OTF (weight 0.5–3.0, default 1.5) for Flutter's `Icon`.
* 6,107 `HugeIcons.strokeRoundedXxx` constants matching the official package
  names one-for-one: 6,033 glyphs plus 74 aliases, with the official
  `@Deprecated` annotations preserved.
