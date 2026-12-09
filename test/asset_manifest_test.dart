import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guards the asset manifest, because nothing else does.
///
/// An SVG is named by a string that is resolved at runtime
/// (`Constant.getAssetsPath(1, name)` -> `assets/svg/$name.svg`). The compiler
/// never sees it. So a const pointing at a file that was renamed, never cut, or
/// left out of `pubspec.yaml` is not a build error — it throws on whichever
/// screen draws it, whenever someone next opens that screen. This repo has been
/// bitten at least twice; see the note on `AppAssets.arrowLeftIcon`.
///
/// Three ways that goes wrong, one check each:
///   1. a const points at nothing,
///   2. a file is referenced by nothing (stranded by a rename or a move),
///   3. a file exists and is referenced but was never declared to Flutter.
/// `appAssets.dart` with comment lines dropped.
///
/// The const regexes below scan raw source, so a doc comment that shows what a
/// const could be set to parses as a real declaration and is then reported as a
/// const pointing at a file nobody shipped. Documentation must not be able to
/// fail the build.
String withoutComments(String source) => source
    .split('\n')
    .where((String line) => !line.trimLeft().startsWith('//'))
    .join('\n');

void main() {
  final Directory svgDir = Directory('assets/svg');

  /// Every SVG on disk, as the path Flutter would ship it under.
  final List<String> svgPaths =
      svgDir
          .listSync(recursive: true)
          .whereType<File>()
          .map((f) => f.path)
          .where((p) => p.endsWith('.svg'))
          .toList()
        ..sort();

  /// The same files as the names Dart refers to them by: the path under
  /// `assets/svg/` with the extension dropped. `logo/logo_light`, not
  /// `assets/svg/logo/logo_light.svg`.
  ///
  /// The theme-aware pairs are the exception. Dart names those by basename
  /// alone — `Constant.themedSvg('Onboarding_1')` picks `light/` or `dark/` at
  /// call time — so the folder is never part of the reference.
  Set<String> assetNames() => svgPaths.map((p) {
    final String rel = p.substring('assets/svg/'.length, p.length - 4);
    return rel.startsWith('illustrations/light/') ||
            rel.startsWith('illustrations/dark/')
        ? rel.split('/').last
        : rel;
  }).toSet();

  test('every AppAssets const points at a file that exists', () {
    final String src = withoutComments(
      File('lib/helper/utils/appAssets.dart').readAsStringSync(),
    );
    // Both quote styles. Matching only `'...'` is exactly how
    // `productRequestIcon` — the file's one double-quoted const — slipped past
    // the folder migration *and* past this check, so the suite stayed green
    // while the app threw on the profile menu.
    final Iterable<RegExpMatch> consts = RegExp(
      '''static const String (\\w+)\\s*=\\s*(?:'([^']*)'|"([^"]*)")''',
    ).allMatches(src);

    expect(
      consts,
      isNotEmpty,
      reason: 'parsed no consts — the regex stopped matching appAssets.dart',
    );

    final List<String> dangling = <String>[];
    for (final RegExpMatch m in consts) {
      final String name = m.group(1)!;
      // group 2 is the single-quoted value, group 3 the double-quoted one.
      final String value = (m.group(2) ?? m.group(3))!;
      final bool found =
          File('assets/svg/$value.svg').existsSync() ||
          // Theme-aware illustrations are named once and resolved into
          // light/ or dark/ by Constant.themedSvg.
          File('assets/svg/illustrations/light/$value.svg').existsSync();
      if (!found) dangling.add("AppAssets.$name -> '$value'");
    }

    expect(
      dangling,
      isEmpty,
      reason:
          'these consts resolve to no file, so every widget drawing them '
          'throws at load:\n  ${dangling.join('\n  ')}',
    );
  });

  test('every SVG on disk is actually drawn by something', () {
    // "Is the name mentioned anywhere" is too weak a question, and answering
    // that one is how the four entries below first passed: `illustrations/order`
    // looked alive because `orderType = "order"` exists, `illustrations/location`
    // because of `json['location']`. The name has to be reached through a const
    // that some call site actually references.
    final String assets = withoutComments(
      File('lib/helper/utils/appAssets.dart').readAsStringSync(),
    );

    final Map<String, String> literal = <String, String>{};
    for (final RegExpMatch m in RegExp(
      '''static const String (\\w+)\\s*=\\s*(?:'([^']*)'|"([^"]*)")''',
    ).allMatches(assets)) {
      literal[m.group(1)!] = (m.group(2) ?? m.group(3))!;
    }
    // `closeIcon = addSmallIcon` — one file, two names, and a reference to
    // either one keeps the file alive.
    final Map<String, String> alias = <String, String>{
      for (final RegExpMatch m in RegExp(
        r'static const String (\w+)\s*=\s*(\w+)\s*;',
      ).allMatches(assets))
        m.group(1)!: m.group(2)!,
    };

    String? valueOf(String name, [int depth = 0]) {
      if (literal.containsKey(name)) return literal[name];
      if (depth > 8) return null; // a cycle, not a chain
      final String? next = alias[name];
      return next == null ? null : valueOf(next, depth + 1);
    }

    // Everything outside the declarations themselves — a const is only in use
    // if somewhere other than appAssets.dart names it.
    final StringBuffer callSites = StringBuffer();
    for (final FileSystemEntity e in Directory('lib').listSync(recursive: true)) {
      if (e is! File || !e.path.endsWith('.dart')) continue;
      if (e.path.endsWith('appAssets.dart')) continue;
      callSites.write(e.readAsStringSync());
    }
    final String src = callSites.toString();

    final Set<String> drawn = <String>{};
    for (final String name in <String>{...literal.keys, ...alias.keys}) {
      final String? value = valueOf(name);
      if (value == null) continue;
      if (RegExp('AppAssets\\.$name\\b').hasMatch(src)) drawn.add(value);
    }

    // Ships in the bundle, drawn by nothing. The other five that sat here were
    // deleted; this one stays because the cart icons are still borrowed
    // stand-ins and it is expected back as soon as the set is re-cut.
    const Set<String> unusedByDesign = <String>{'icons/cart_delete'};

    final Set<String> all = assetNames();
    final List<String> undrawn =
        all.where((n) => !drawn.contains(n) && !unusedByDesign.contains(n)).toList()
          ..sort();

    // The allowlist has to rot the moment a file is picked up, or it turns into
    // a drawer where dead entries accumulate unnoticed.
    final List<String> stale =
        unusedByDesign.where((n) => !all.contains(n) || drawn.contains(n)).toList()
          ..sort();
    expect(
      stale,
      isEmpty,
      reason:
          'these are drawn now (or gone) — drop them from unusedByDesign:\n'
          '  ${stale.join('\n  ')}',
    );

    expect(
      undrawn,
      isEmpty,
      reason:
          'these ship in the bundle but no call site draws them — either dead '
          'weight, or a rename that missed its reference:\n  ${undrawn.join('\n  ')}',
    );
  });

  test('every SVG is covered by a pubspec assets: entry', () {
    // Flutter does not recurse into asset subfolders: a directory entry ships
    // that directory's own files and nothing below it. So a new subfolder that
    // nobody added here is missing at runtime only — the file is on disk, the
    // const is right, and the screen still fails.
    final List<String> lines = File('pubspec.yaml').readAsLinesSync();
    final int start = lines.indexWhere((l) => l.trimRight().endsWith('assets:'));
    expect(start, isNot(-1), reason: 'no assets: block in pubspec.yaml');

    final Set<String> declared = <String>{};
    for (final String line in lines.skip(start + 1)) {
      // Comments and blank lines sit inside the list without ending it.
      if (line.trim().isEmpty || line.trimLeft().startsWith('#')) continue;
      final RegExpMatch? m = RegExp(r'^\s+-\s+(\S+)\s*$').firstMatch(line);
      if (m == null) break; // dedent — end of the list
      declared.add(m.group(1)!);
    }

    final List<String> undeclared = svgPaths
        .where((p) => !declared.contains('${File(p).parent.path}/'))
        .toList()
      ..sort();

    expect(
      undeclared,
      isEmpty,
      reason:
          'add the containing folder to pubspec.yaml assets: — these are on '
          'disk but not in the bundle:\n  ${undeclared.join('\n  ')}',
    );
  });
}
