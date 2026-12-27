# hugeicons_stroke_font

[Hugeicons](https://hugeicons.com)（免费 Stroke Rounded 图标集）的可变线宽字体版，供 Flutter 原生 `Icon` 组件使用。

- 用 `Icon(HugeIcons.strokeRoundedHome01, size: 24)` 代替官方的 `HugeIcon(icon: HugeIcons.strokeRoundedHome01)`。
- **常量名与官方 `hugeicons` 包完全一致**：6,107 个名字一个不少，包括官方已标记 `@Deprecated` 的旧名（同样带 `@Deprecated`，仍可使用）。
- 线宽可调：`Icon(..., weight: 0.5 .. 3.0)`，不传时默认 1.5（Hugeicons 的设计线宽）。
- 不依赖 `flutter_svg`，`IconTheme`、`IconButton`、`NavigationBar` 等一切接受 `IconData` 的地方直接可用。

当前生成自官方 `hugeicons` **4.5.0**。

## 用法

```yaml
dependencies:
  hugeicons_stroke_font:
    git:
      url: git@github.com:<you>/hugeicons_stroke_font.git
      ref: main
```

```dart
import 'package:hugeicons_stroke_font/hugeicons.dart';

Icon(HugeIcons.strokeRoundedHome01)                    // 默认 1.5
Icon(HugeIcons.strokeRoundedHome01, size: 24, weight: 0.5)  // 细
Icon(HugeIcons.strokeRoundedSearch01, color: Colors.teal, weight: 2)
IconButton(icon: Icon(HugeIcons.strokeRoundedSettings02), onPressed: () {})
```

`Icon.weight` 需要 Flutter 3.16+。更老的 Flutter 可用
`Text(String.fromCharCode(HugeIcons.strokeRoundedHome01.codePoint), style: TextStyle(fontFamily: HugeIcons.fontFamily, package: HugeIcons.fontPackage, fontSize: 24, fontVariations: [FontVariation('wght', 1.5)]))`。

## 名称规则

- `HugeIcons.strokeRoundedXxx` 与官方 `HugeIcons` 类中的名字一一对应（4.5.0 共 6,107 个）。
- 其中 6,033 个是真实字形；74 个是与字形完全相同的别名（例如官方弃用的 `strokeRounded3DMove` 与现行的 `strokeRounded3dMove` 指向同一个字形），别名声明为 `= 目标常量`。
- 仅大小写不同的名字（如 `strokeRoundedTrademark` / `strokeRoundedTradeMark`）是两个不同的图标，均保留为独立字形。
- 官方 `styles/stroke_rounded.dart` 里的短名别名（`HugeIconsStrokeRounded.abacus` 等）不在 `HugeIcons` 类公开 API 内，本包不提供。

## 更新图标集

需要 Dart 3.11+（fontify_plus 的要求）。

```sh
cd tool
dart pub get
dart run bin/generate.dart 4.5.0     # 传官方 hugeicons 的版本号
```

生成器会：从 pub.dev 下载官方 `hugeicons-<版本>.tar.gz` → 解析 `lib/hugeicons.dart` 与
`lib/styles/stroke_rounded.dart` 得到全部官方名字与 SVG 元素数据 → 每个唯一字形重建为
SVG（文件名即官方标识符）→ 用 `fontify_plus` 生成可变字体 `fonts/HugeIcons.otf` 和
`lib/hugeicons.dart` → 按官方顺序写出全部 6,107 个名字（含 `@Deprecated` 注解）。
缓存位于 `tool/.cache/`（已 gitignore）。

更新后跑：

```sh
flutter pub get
flutter test
```

## 目录

```
lib/hugeicons.dart     生成物：HugeIcons 类（6,107 个 IconData 常量）
fonts/HugeIcons.otf    生成物：可变字体（wght 0.5–3.0，默认 1.5），约 8.8 MB
tool/bin/generate.dart 生成器
test/                  测试（含与官方包同名的编译期校验）
example/               示例
```

## 注意事项

- 字体在 debug 下整包约 8.8 MB；release 构建依赖 Flutter 的 `--tree-shake-icons`（默认开启）
  只保留用到的图标。动态取用（非常量 `IconData`）会导致整个字体进包。
- 31 个图标本身混用两种线宽，可变字体会对整字统一用一种宽度，这些差异会丢失。
- 官方数据里带 `opacity` 的多图层效果在单色字形中无法表达（字体只能单色）。
- 只包含免费的 Stroke Rounded 风格；Solid / Duotone / Twotone / Bulk 属于 Hugeicons Pro，
  需另行购买授权后自行生成。
- 若改包名：同步修改 `pubspec.yaml` 的 `name` 和 `tool/bin/generate.dart` 中的 `_packageName`，再重新生成。

## 协议

MIT。图标版权归 Hugeicons 所有，按其免费图标集的 MIT 协议使用，详见 `LICENSE`。
