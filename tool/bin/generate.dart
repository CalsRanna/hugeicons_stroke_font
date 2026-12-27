// Regenerates the hugeicons_stroke_font package from an official `hugeicons` release.
//
// Usage:
//   dart run bin/generate.dart [<hugeicons-version>] [--sample=N]
//
// Steps:
//   1. Download the official `hugeicons` package archive from pub.dev.
//   2. Read every `HugeIcons.strokeRoundedXxx` name and its SVG element data.
//   3. Collapse aliases that share geometry; write one SVG per unique glyph,
//      named with the exact official identifier.
//   4. Convert them into a variable-stroke OTF with fontify_plus, then remap
//      its `wght` axis to the CSS weight scale 100-900 (default 400).
//   5. Write lib/hugeicons_stroke_font.dart keeping every official name: real glyphs as
//      IconData, the official deprecated aliases as deprecated aliases.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:fontify_plus/fontify_plus.dart';
import 'package:path/path.dart' as p;

const _defaultVersion = '4.5.0';

/// Placeholder package name; must match pubspec.yaml `name` and the generated
/// `fontPackage`.
const _packageName = 'hugeicons_stroke_font';

/// User coordinates for the font's `wght` axis: the CSS weight scale.
///
/// Flutter's `Icon` falls back to `IconThemeData.weight`, whose fallback is
/// 400.0, and always passes it as `FontVariation('wght', ...)`. So 400 must
/// be the designed stroke width (1.5) for `Icon(icon)` with no `weight` to
/// render as drawn. fontify_plus builds the masters at stroke width 0.5
/// (thinnest) and 3.0 (thickest) with 1.5 as the default instance; this
/// relabels the axis to 100 / 900 around 400 — normalization is relative to
/// the default, so the outlines and variations stay untouched.
const _wghtMin = 100.0;
const _wghtDefault = 400.0;
const _wghtMax = 900.0;

Future<void> main(List<String> args) async {
  final positional = args.where((a) => !a.startsWith('--')).toList();
  final sampleArg = args.firstWhere(
    (a) => a.startsWith('--sample='),
    orElse: () => '',
  );
  final sample = sampleArg.isEmpty ? null : int.parse(sampleArg.split('=').last);
  final version = positional.isEmpty ? _defaultVersion : positional.first;

  final toolDir = _toolDir();
  final packageDir = toolDir.parent;
  final cacheDir = Directory(p.join(toolDir.path, '.cache'));
  cacheDir.createSync(recursive: true);

  final officialDir = await _ensureOfficial(version, cacheDir);
  stdout.writeln('Using official hugeicons $version at ${officialDir.path}');

  // ---------------------------------------------------------------------------
  // 1. Official names exposed on `HugeIcons` (with deprecation messages).
  // ---------------------------------------------------------------------------
  final hugeiconsSrc = File(p.join(officialDir.path, 'lib', 'hugeicons.dart'))
      .readAsStringSync();
  final entries = _parseOfficialEntries(hugeiconsSrc);
  stdout.writeln('Official HugeIcons names: ${entries.length}');

  // ---------------------------------------------------------------------------
  // 2. Style data + aliases.
  // ---------------------------------------------------------------------------
  final styleSrc = File(
    p.join(officialDir.path, 'lib', 'styles', 'stroke_rounded.dart'),
  ).readAsStringSync();
  final style = _parseStyle(styleSrc);
  stdout.writeln(
    'Style declarations: ${style.data.length} data, ${style.alias.length} alias',
  );

  String resolve(String name) {
    var current = name;
    final seen = <String>{};
    while (style.alias.containsKey(current)) {
      if (!seen.add(current)) {
        throw StateError('Alias cycle at $current');
      }
      current = style.alias[current]!;
    }
    if (!style.data.containsKey(current)) {
      throw StateError('Unresolved style constant $name -> $current');
    }
    return current;
  }

  // ---------------------------------------------------------------------------
  // 3. Collapse identical geometry so aliases share one glyph / one IconData.
  // ---------------------------------------------------------------------------
  final glyphByKey = <String, String>{};
  final glyphData = <String, List<List<dynamic>>>{};
  final glyphOrder = <String>[];
  final glyphOfName = <String, String>{};

  for (final entry in entries) {
    final resolved = resolve(entry.styleName);
    final data = style.data[resolved]!;
    final key = jsonEncode(data);
    var glyph = glyphByKey[key];
    if (glyph == null) {
      // The first official name that carries this geometry becomes the glyph,
      // so glyph names are always official identifiers.
      glyph = entry.name;
      glyphByKey[key] = glyph;
      glyphData[glyph] = data;
      glyphOrder.add(glyph);
    }
    glyphOfName[entry.name] = glyph;
  }
  stdout.writeln(
    'Unique glyphs: ${glyphOrder.length} '
    '(aliases collapsed: ${entries.length - glyphOrder.length})',
  );

  // ---------------------------------------------------------------------------
  // 4. Write SVGs. File stems are the official identifier, except that names
  //    differing only by case (e.g. strokeRoundedTrademark vs strokeRoundedTradeMark:
  //    two different icons) would collide on case-insensitive filesystems, so
  //    later ones get a numeric suffix. `_camelCase` maps each stem back.
  // ---------------------------------------------------------------------------
  final svgDir = Directory(
    p.join(cacheDir.path, 'svg', sample == null ? version : '$version-sample$sample'),
  );
  if (svgDir.existsSync()) svgDir.deleteSync(recursive: true);
  svgDir.createSync(recursive: true);

  final stemsByLower = <String>{};
  final stemOfGlyph = <String, String>{};
  for (final glyph in glyphOrder) {
    var stem = glyph;
    var n = 1;
    while (!stemsByLower.add(stem.toLowerCase())) {
      n++;
      stem = '${glyph}_$n';
    }
    stemOfGlyph[glyph] = stem;
  }

  var glyphs = glyphOrder;
  if (sample != null) {
    glyphs = glyphOrder.take(sample).toList();
  }
  for (final glyph in glyphs) {
    File(p.join(svgDir.path, '${stemOfGlyph[glyph]}.svg'))
        .writeAsStringSync(_buildSvg(glyphData[glyph]!));
  }
  stdout.writeln('Wrote ${glyphs.length} SVGs to ${svgDir.path}');
  final suffixed = glyphOrder.where((g) => stemOfGlyph[g] != g).toList();
  if (suffixed.isNotEmpty) {
    stdout.writeln('Case-colliding names suffixed on disk: $suffixed');
  }

  // ---------------------------------------------------------------------------
  // 5. Build the font and the class.
  // ---------------------------------------------------------------------------
  final outDir = sample == null
      ? packageDir
      : Directory(p.join(cacheDir.path, 'sample-out'))..createSync(recursive: true);
  final fontFile = p.join(outDir.path, 'fonts', 'HugeIcons.otf');
  final classFile = sample == null
      ? p.join(outDir.path, 'lib', 'hugeicons_stroke_font.dart')
      : p.join(outDir.path, 'hugeicons_sample.dart');
  Directory(p.dirname(fontFile)).createSync(recursive: true);
  Directory(p.dirname(classFile)).createSync(recursive: true);

  final stopwatch = Stopwatch()..start();
  runFontJob(
    FontJob(
      inputSvgDir: svgDir.path,
      outputFontFile: fontFile,
      outputClassFile: classFile,
      className: 'HugeIcons',
      fontName: 'HugeIcons',
      package: sample == null ? _packageName : null,
      preview: false,
      // Keep the 24×24 artboard so Icon(size: 24) matches the SVG at 24 px.
      normalize: false,
      // `wght` axis is the SVG stroke width in units; 1.5 is Hugeicons' width.
      strokeWidthRange: StrokeWidthRange(0.5, 3),
      defaultStrokeWidth: 1.5,
    ),
  );
  stdout.writeln(
    'fontify_plus finished in ${(stopwatch.elapsedMilliseconds / 1000).toStringAsFixed(1)}s',
  );
  _remapWghtAxis(
    fontFile,
    minValue: _wghtMin,
    defaultValue: _wghtDefault,
    maxValue: _wghtMax,
  );
  stdout.writeln(
    'Remapped wght axis to $_wghtMin / $_wghtDefault / $_wghtMax '
    '(100 = stroke 0.5, 400 = stroke 1.5, 900 = stroke 3.0)',
  );

  if (sample != null) {
    stdout.writeln('Sample output: $classFile');
    return;
  }

  // ---------------------------------------------------------------------------
  // 6. Rebuild the class file in official order, with every official name.
  // ---------------------------------------------------------------------------
  final generated = File(classFile).readAsStringSync();
  final iconDataByGeneratedName = <String, String>{};
  final re = RegExp(r'static const IconData (\w+) = (IconData\([^;]*?\));',
      multiLine: true, dotAll: true);
  for (final m in re.allMatches(generated)) {
    iconDataByGeneratedName[m[1]!] = m[2]!;
  }
  // fontify_plus names each constant lowerCamelCase(file stem).
  final iconDataByGlyph = <String, String>{};
  for (final glyph in glyphOrder) {
    final generatedName = _camelCase(stemOfGlyph[glyph]!);
    final literal = iconDataByGeneratedName[generatedName];
    if (literal == null) {
      throw StateError(
        'Generated class is missing $generatedName (from ${stemOfGlyph[glyph]}); '
        'naming mismatch?',
      );
    }
    iconDataByGlyph[glyph] = literal;
  }
  if (iconDataByGeneratedName.length != glyphOrder.length) {
    throw StateError(
      'Generated class has ${iconDataByGeneratedName.length} constants for '
      '${glyphOrder.length} glyphs',
    );
  }

  final out = StringBuffer()
    ..writeln('// GENERATED FILE — do not edit by hand.')
    ..writeln('//')
    ..writeln('// Source: official `hugeicons` $version '
        '(HugeIcons.strokeRoundedXxx, ${entries.length} names).')
    ..writeln('// Regenerate: cd tool && dart run bin/generate.dart $version')
    ..writeln('//')
    ..writeln('// Icons © Hugeicons, MIT license. See LICENSE.')
    ..writeln()
    ..writeln("import 'package:flutter/widgets.dart';")
    ..writeln()
    ..writeln('/// Hugeicons (free stroke-rounded set) as a variable-stroke font.')
    ..writeln('///')
    ..writeln('/// Names match the official `hugeicons` package one-for-one, so')
    ..writeln('/// `HugeIcon(icon: HugeIcons.strokeRoundedXxx)` becomes')
    ..writeln('/// `Icon(HugeIcons.strokeRoundedXxx)`.')
    ..writeln('///')
    ..writeln('/// Stroke width: `Icon(..., weight: 100..900)` on the CSS weight scale.')
    ..writeln('/// 400 is the `Icon` default and draws the designed 1.5 stroke;')
    ..writeln('/// 100 is the thinnest (0.5) and 900 the thickest (3.0).')
    ..writeln('abstract final class HugeIcons {')
    ..writeln("  static const fontFamily = 'HugeIcons';")
    ..writeln("  static const fontPackage = '$_packageName';");

  var aliases = 0;
  for (final entry in entries) {
    out.writeln();
    if (entry.deprecation != null) {
      out.writeln("  @Deprecated('${_escape(entry.deprecation!)}')");
    }
    final glyph = glyphOfName[entry.name]!;
    if (glyph == entry.name) {
      out.writeln(
        '  static const IconData ${entry.name} = '
        '${_compactIconData(iconDataByGlyph[glyph]!)};',
      );
    } else {
      aliases++;
      out.writeln('  static const IconData ${entry.name} = $glyph;');
    }
  }
  out.writeln('}');
  File(classFile).writeAsStringSync(out.toString());
  stdout.writeln(
    'Wrote $classFile: ${entries.length} names '
    '(${glyphOrder.length} glyphs + $aliases aliases)',
  );
}

// -----------------------------------------------------------------------------
// Paths
// -----------------------------------------------------------------------------

Directory _toolDir() {
  final scriptPath = Platform.script.toFilePath();
  // .../tool/bin/generate.dart -> .../tool
  final binDir = p.dirname(scriptPath);
  if (p.basename(binDir) == 'bin') return Directory(p.dirname(binDir));
  // `dart run bin/generate.dart` may resolve to a snapshot under .dart_tool.
  return Directory(p.join(Directory.current.path, 'tool'));
}

// -----------------------------------------------------------------------------
// Official package download
// -----------------------------------------------------------------------------

Future<Directory> _ensureOfficial(String version, Directory cacheDir) async {
  final dir = Directory(p.join(cacheDir.path, 'official-$version'));
  if (File(p.join(dir.path, 'lib', 'hugeicons.dart')).existsSync()) {
    return dir;
  }
  dir.createSync(recursive: true);
  final uri = Uri.parse('https://pub.dev/api/archives/hugeicons-$version.tar.gz');
  stdout.writeln('Downloading $uri');
  final client = HttpClient();
  final request = await client.getUrl(uri);
  final response = await request.close();
  if (response.statusCode != 200) {
    throw StateError('Download failed: HTTP ${response.statusCode} for $uri');
  }
  final archive = File(p.join(cacheDir.path, 'hugeicons-$version.tar.gz'));
  final sink = archive.openWrite();
  await response.pipe(sink);
  client.close();

  final result = Process.runSync('tar', [
    '-xzf',
    archive.path,
    '-C',
    dir.path,
  ]);
  if (result.exitCode != 0) {
    throw StateError('tar failed: ${result.stderr}');
  }
  return dir;
}

// -----------------------------------------------------------------------------
// Official names
// -----------------------------------------------------------------------------

class _OfficialEntry {
  _OfficialEntry(this.name, this.styleName, this.deprecation);
  final String name;
  final String styleName;
  final String? deprecation;
}

List<_OfficialEntry> _parseOfficialEntries(String src) {
  final start = src.indexOf('GENERATED ICONS START');
  final end = src.indexOf('GENERATED ICONS END');
  if (start < 0 || end < 0) {
    throw StateError('GENERATED ICONS markers not found in hugeicons.dart');
  }
  final block = src.substring(start, end);
  final re = RegExp(
    r"(@Deprecated\(\s*'((?:[^'\\]|\\.)*)'\s*\)\s*)?"
    r'static const List<List<dynamic>> (\w+) =\s*'
    r'HugeIconsStrokeRounded\.(\w+);',
    multiLine: true,
    dotAll: true,
  );
  final entries = <_OfficialEntry>[];
  for (final m in re.allMatches(block)) {
    final deprecation = m[2] == null ? null : _unescape(m[2]!);
    final name = m[3]!;
    final styleName = m[4]!;
    if (name != styleName) {
      throw StateError('Name mismatch: $name vs $styleName');
    }
    entries.add(_OfficialEntry(name, styleName, deprecation));
  }
  if (entries.isEmpty) {
    throw StateError('No official names parsed from hugeicons.dart');
  }
  final dupes = <String>{};
  for (final e in entries) {
    if (!dupes.add(e.name)) throw StateError('Duplicate official name ${e.name}');
  }
  return entries;
}

String _escape(String s) =>
    s.replaceAll('\\', '\\\\').replaceAll("'", "\\'").replaceAll('\n', '\\n');

String _unescape(String s) => s
    .replaceAll("\\'", "'")
    .replaceAll('\\\\', '\\')
    .replaceAll('\\n', '\n');

// -----------------------------------------------------------------------------
// Style data parser (a tiny Dart const-literal reader)
// -----------------------------------------------------------------------------

class _Style {
  final Map<String, List<List<dynamic>>> data = {};
  final Map<String, String> alias = {};
}

_Style _parseStyle(String src) {
  final style = _Style();
  final marker = 'static const List<List<dynamic>> ';
  final start = src.indexOf('class HugeIconsStrokeRounded');
  if (start < 0) throw StateError('HugeIconsStrokeRounded class not found');
  var pos = start;
  while (true) {
    final i = src.indexOf(marker, pos);
    if (i < 0) break;
    var j = i + marker.length;
    final nameStart = j;
    while (j < src.length && _isIdentChar(src.codeUnitAt(j))) {
      j++;
    }
    final name = src.substring(nameStart, j);
    final eq = src.indexOf('=', j);
    final between = src.substring(j, eq).trim();
    if (between.isNotEmpty) {
      throw StateError('Unexpected text between name and "=": $between');
    }
    j = eq + 1;
    while (j < src.length && _isWs(src.codeUnitAt(j))) {
      j++;
    }
    if (src.codeUnitAt(j) == 0x5B /* [ */) {
      final parser = _LiteralParser(src, j);
      final value = parser.parseValue();
      if (value is! List) {
        throw StateError('Expected list literal for $name');
      }
      final converted = <List<dynamic>>[];
      for (final raw in value) {
        final element = raw as List;
        final attributes = element[1] as Map;
        converted.add([
          element[0] as String,
          {
            for (final entry in attributes.entries)
              entry.key as String: entry.value,
          },
        ]);
      }
      style.data[name] = converted;
      pos = parser.i;
    } else {
      final aliasStart = j;
      while (j < src.length && _isIdentChar(src.codeUnitAt(j))) {
        j++;
      }
      final target = src.substring(aliasStart, j);
      if (target.isEmpty) throw StateError('Bad alias for $name');
      style.alias[name] = target;
      pos = j;
    }
  }
  return style;
}

bool _isWs(int c) => c == 0x20 || c == 0x0A || c == 0x0D || c == 0x09;

bool _isIdentChar(int c) =>
    (c >= 0x30 && c <= 0x39) ||
    (c >= 0x41 && c <= 0x5A) ||
    (c >= 0x61 && c <= 0x7A) ||
    c == 0x5F ||
    c == 0x24;

class _LiteralParser {
  _LiteralParser(this.src, this.i);
  final String src;
  int i;

  void _skipTrivia() {
    while (i < src.length) {
      final c = src.codeUnitAt(i);
      if (_isWs(c)) {
        i++;
        continue;
      }
      if (c == 0x2F && i + 1 < src.length) {
        final n = src.codeUnitAt(i + 1);
        if (n == 0x2F) {
          final nl = src.indexOf('\n', i);
          i = nl < 0 ? src.length : nl + 1;
          continue;
        }
        if (n == 0x2A) {
          final close = src.indexOf('*/', i + 2);
          i = close < 0 ? src.length : close + 2;
          continue;
        }
      }
      break;
    }
  }

  dynamic parseValue() {
    _skipTrivia();
    final c = src.codeUnitAt(i);
    if (c == 0x5B) return _parseList();
    if (c == 0x7B) return _parseMap();
    if (c == 0x27 || c == 0x22) return _parseString();
    if (src.startsWith('true', i)) {
      i += 4;
      return true;
    }
    if (src.startsWith('false', i)) {
      i += 5;
      return false;
    }
    if (src.startsWith('null', i)) {
      i += 4;
      return null;
    }
    final start = i;
    while (i < src.length) {
      final ch = src[i];
      if (ch == ',' || ch == ']' || ch == '}' || ch == ':' || ch == ';') break;
      if (ch == ' ' || ch == '\n' || ch == '\r' || ch == '\t') break;
      i++;
    }
    final token = src.substring(start, i);
    final number = num.tryParse(token);
    if (number == null) {
      throw StateError('Unexpected token "$token" at $start');
    }
    return number;
  }

  List<dynamic> _parseList() {
    i++; // [
    final result = <dynamic>[];
    while (true) {
      _skipTrivia();
      if (src.codeUnitAt(i) == 0x5D) {
        i++;
        return result;
      }
      result.add(parseValue());
      _skipTrivia();
      final c = src.codeUnitAt(i);
      if (c == 0x2C) {
        i++;
        continue;
      }
      if (c == 0x5D) {
        i++;
        return result;
      }
      throw StateError('Expected , or ] at $i');
    }
  }

  Map<String, dynamic> _parseMap() {
    i++; // {
    final result = <String, dynamic>{};
    while (true) {
      _skipTrivia();
      if (src.codeUnitAt(i) == 0x7D) {
        i++;
        return result;
      }
      final key = parseValue();
      _skipTrivia();
      if (src.codeUnitAt(i) != 0x3A) {
        throw StateError('Expected : at $i');
      }
      i++;
      result[key.toString()] = parseValue();
      _skipTrivia();
      final c = src.codeUnitAt(i);
      if (c == 0x2C) {
        i++;
        continue;
      }
      if (c == 0x7D) {
        i++;
        return result;
      }
      throw StateError('Expected , or } at $i');
    }
  }

  String _parseString() {
    final quote = src.codeUnitAt(i);
    i++;
    final buffer = StringBuffer();
    while (i < src.length) {
      final c = src.codeUnitAt(i);
      if (c == 0x5C /* \ */) {
        final next = src[i + 1];
        switch (next) {
          case 'n':
            buffer.write('\n');
          case 't':
            buffer.write('\t');
          case 'r':
            buffer.write('\r');
          default:
            buffer.write(next);
        }
        i += 2;
        continue;
      }
      if (c == quote) {
        i++;
        return buffer.toString();
      }
      buffer.writeCharCode(c);
      i++;
    }
    throw StateError('Unterminated string');
  }
}

/// One-line IconData literal: `IconData(0xe000, fontFamily: fontFamily, ...)`.
String _compactIconData(String literal) {
  var s = literal.replaceAll(RegExp(r'\s*\n\s*'), ' ');
  s = s.replaceAll(RegExp(r'\(\s+'), '(').replaceAll(RegExp(r',\s+\)$'), ')');
  s = s.replaceAll(RegExp(r',\s+'), ', ');
  return s;
}

// -----------------------------------------------------------------------------
// fontify_plus identifier rule (lib/src/utils/string_case.dart): lowerCamelCase
// with word boundaries at separators and at camelCase humps.
// -----------------------------------------------------------------------------

String _camelCase(String source) {
  const separators = ' ./_\\-';
  final words = <String>[];
  final word = StringBuffer();
  final isAllCaps = source.toUpperCase() == source;
  for (var i = 0; i < source.length; i++) {
    final char = source[i];
    if (separators.contains(char)) continue;
    word.write(char);
    final next = i + 1 == source.length ? null : source[i + 1];
    final nextIsUpper = next != null && RegExp('[A-Z]').hasMatch(next);
    final endsWord = next == null ||
        separators.contains(next) ||
        (!isAllCaps && nextIsUpper);
    if (endsWord) {
      words.add(word.toString());
      word.clear();
    }
  }
  if (words.isEmpty) return '';
  final result = StringBuffer(words.first.toLowerCase());
  for (final w in words.skip(1)) {
    result
      ..write(w.substring(0, 1).toUpperCase())
      ..write(w.substring(1).toLowerCase());
  }
  return result.toString();
}

// -----------------------------------------------------------------------------
// SVG reconstruction (mirrors the official HugeIcon widget's JSON -> SVG)
// -----------------------------------------------------------------------------

String _buildSvg(List<List<dynamic>> iconData) {
  final buffer = StringBuffer(
    '<svg width="24" height="24" viewBox="0 0 24 24" fill="none" '
    'xmlns="http://www.w3.org/2000/svg">',
  );
  String? openGroup;
  for (final element in iconData) {
    final tagName = element[0] as String;
    final attributes = (element[1] as Map).cast<String, dynamic>();

    final group = attributes['group'] as String?;
    if (group != openGroup) {
      if (openGroup != null) buffer.write('</g>');
      if (group != null) {
        final groupOpacity = attributes['opacity'];
        buffer.write(
          groupOpacity == null ? '<g>' : '<g opacity="$groupOpacity">',
        );
      }
      openGroup = group;
    }

    buffer.write('<$tagName');
    for (final entry in attributes.entries) {
      final key = entry.key;
      final value = entry.value;
      if (key == 'key' || key == 'group') continue;
      if (key == 'opacity' && group != null) continue;
      final svgAttr = key.replaceAllMapped(
        RegExp(r'[A-Z]'),
        (m) => '-${m[0]!.toLowerCase()}',
      );
      buffer.write(' $svgAttr="$value"');
    }
    buffer.write('/>');
  }
  if (openGroup != null) buffer.write('</g>');
  buffer.write('</svg>');
  return buffer.toString();
}

// -----------------------------------------------------------------------------
// wght axis relabeling
// -----------------------------------------------------------------------------

/// Rewrites the `wght` axis user coordinates of [fontPath] in place.
///
/// Only the coordinate labels change; the masters and variation regions are
/// defined relative to the default instance, so the rendered designs for
/// min / default / max stay exactly as fontify_plus built them.
void _remapWghtAxis(
  String fontPath, {
  required double minValue,
  required double defaultValue,
  required double maxValue,
}) {
  final bytes = File(fontPath).readAsBytesSync();
  final data = ByteData.sublistView(bytes);
  final numTables = data.getUint16(4);
  int? fvarOffset;
  int? fvarEntry;
  int? headOffset;
  for (var i = 0; i < numTables; i++) {
    final entry = 12 + i * 16;
    final tag = String.fromCharCodes(bytes.sublist(entry, entry + 4));
    if (tag == 'fvar') {
      fvarEntry = entry;
      fvarOffset = data.getUint32(entry + 8);
    } else if (tag == 'head') {
      headOffset = data.getUint32(entry + 8);
    }
  }
  if (fvarOffset == null || fvarEntry == null || headOffset == null) {
    throw StateError('Missing fvar/head table in $fontPath');
  }

  final axisIndex = _findWghtAxis(data, bytes, fvarOffset);
  if (axisIndex < 0) {
    throw StateError('No wght axis in $fontPath');
  }
  final axisOffset = fvarOffset +
      data.getUint16(fvarOffset + 4) +
      axisIndex * data.getUint16(fvarOffset + 10);
  _writeFixed(data, axisOffset + 4, minValue);
  _writeFixed(data, axisOffset + 8, defaultValue);
  _writeFixed(data, axisOffset + 12, maxValue);

  // fvar changed: refresh its checksum in the table directory.
  final fvarLength = data.getUint32(fvarEntry + 12);
  data.setUint32(fvarEntry + 4, _tableChecksum(data, fvarOffset, fvarLength));

  // head.checkSumAdjustment covers the whole font.
  data.setUint32(headOffset + 8, 0);
  final total = _tableChecksum(data, 0, bytes.length);
  data.setUint32(headOffset + 8, (0xB1B0AFBA - total) & 0xFFFFFFFF);

  File(fontPath).writeAsBytesSync(bytes);

  // Verify by re-reading the written font.
  final checkBytes = File(fontPath).readAsBytesSync();
  final check = ByteData.sublistView(checkBytes);
  final checkFvar = _tableOffset(check, checkBytes, 'fvar');
  final checkIndex = _findWghtAxis(check, checkBytes, checkFvar);
  final checkAxis =
      checkFvar + check.getUint16(checkFvar + 4) + checkIndex * check.getUint16(checkFvar + 10);
  final actual = (
    _readFixed(check, checkAxis + 4),
    _readFixed(check, checkAxis + 8),
    _readFixed(check, checkAxis + 12),
  );
  if (actual != (minValue, defaultValue, maxValue)) {
    throw StateError('wght axis remap failed: got $actual');
  }
}

int _tableOffset(ByteData data, Uint8List bytes, String name) {
  final numTables = data.getUint16(4);
  for (var i = 0; i < numTables; i++) {
    final entry = 12 + i * 16;
    if (String.fromCharCodes(bytes.sublist(entry, entry + 4)) == name) {
      return data.getUint32(entry + 8);
    }
  }
  throw StateError('Table $name not found');
}

int _findWghtAxis(ByteData data, Uint8List bytes, int fvarOffset) {
  final axesArrayOffset = data.getUint16(fvarOffset + 4);
  final axisCount = data.getUint16(fvarOffset + 8);
  final axisSize = data.getUint16(fvarOffset + 10);
  for (var i = 0; i < axisCount; i++) {
    final axis = fvarOffset + axesArrayOffset + i * axisSize;
    if (String.fromCharCodes(bytes.sublist(axis, axis + 4)) == 'wght') {
      return i;
    }
  }
  return -1;
}

void _writeFixed(ByteData data, int offset, double value) {
  data.setInt32(offset, (value * 65536).round());
}

double _readFixed(ByteData data, int offset) => data.getInt32(offset) / 65536.0;

/// OpenType table checksum: sum of big-endian uint32 words, zero-padded.
int _tableChecksum(ByteData data, int offset, int length) {
  var sum = 0;
  final end = offset + length;
  for (var i = offset; i < end; i += 4) {
    var word = 0;
    for (var k = 0; k < 4; k++) {
      word = (word << 8) | (i + k < end ? data.getUint8(i + k) : 0);
    }
    sum = (sum + word) & 0xFFFFFFFF;
  }
  return sum;
}
