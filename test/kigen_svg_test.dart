import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project/theme/kigen/kigen_primitives.dart';
import 'package:project/theme/kigen/kigen_svg.dart';

/// Guards [KigenSvgColorMapper] and the assets it repaints.
///
/// The mapper only recognises exact hexes from the Figma default ramp, which is
/// what makes it safe — it leaves skin tones, greys and every other colour in an
/// illustration alone. The flip side is that a near-miss fails silently: a
/// re-exported file carrying `#FFEACA` instead of `#FFEBCC` still looks right on
/// the default palette and then stays stale the moment an admin changes the
/// brand colour. Nothing at runtime can tell the two apart, so it is caught
/// here instead.
void main() {
  /// The primary ramp as the exported assets contain it.
  const Map<int, Color> ramp = <int, Color>{
    0xFFF5E5: Color(0xFFFFF5E5),
    0xFFEBCC: Color(0xFFFFEBCC),
    0xFFD699: Color(0xFFFFD699),
    0xFFC266: Color(0xFFFFC266),
    0xFFAD33: Color(0xFFFFAD33),
    0xFF9900: Color(0xFFFF9900),
    0xCC7A00: Color(0xFFCC7A00),
    0x995C00: Color(0xFF995C00),
    0x663D00: Color(0xFF663D00),
    0x331F00: Color(0xFF331F00),
    0x190F00: Color(0xFF190F00),
  };

  /// A palette nothing could match by accident, so a stop the mapper forgot
  /// shows up as "unchanged" rather than as a plausible colour.
  const KigenPrimitives other = KigenPrimitives(
    primary50: Color(0xFF010001),
    primary100: Color(0xFF020002),
    primary200: Color(0xFF030003),
    primary300: Color(0xFF040004),
    primary400: Color(0xFF050005),
    primary500: Color(0xFF060006),
    primary600: Color(0xFF070007),
    primary700: Color(0xFF080008),
    primary800: Color(0xFF090009),
    primary900: Color(0xFF0A000A),
    primary950: Color(0xFF0B000B),
    neutral50: Color(0xFFFFFFFF),
    neutral100: Color(0xFFF7F7F7),
    neutral200: Color(0xFFEBEBEB),
    neutral300: Color(0xFFD7D7D7),
    neutral400: Color(0xFFBBBBBB),
    neutral500: Color(0xFF9E9E9E),
    neutral600: Color(0xFF6F6F6F),
    neutral700: Color(0xFF414141),
    neutral800: Color(0xFF212121),
    neutral900: Color(0xFF0D0D0D),
    neutral950: Color(0xFF000000),
    success50: Color(0xFFE9FBF2),
    success100: Color(0xFFD4F7E4),
    success200: Color(0xFFA8F0C9),
    success300: Color(0xFF7DE8AE),
    success400: Color(0xFF51E193),
    success500: Color(0xFF26D978),
    success600: Color(0xFF1EAE60),
    success700: Color(0xFF178248),
    success800: Color(0xFF0F5730),
    success900: Color(0xFF082B18),
    success950: Color(0xFF04160C),
    error50: Color(0xFFFDECEC),
    error100: Color(0xFFFAD9D9),
    error200: Color(0xFFF5B3B3),
    error300: Color(0xFFF08D8D),
    error400: Color(0xFFEB6767),
    error500: Color(0xFFE64141),
    error600: Color(0xFFB83434),
    error700: Color(0xFF8A2727),
    error800: Color(0xFF5C1A1A),
    error900: Color(0xFF2E0D0D),
    error950: Color(0xFF170707),
    warning50: Color(0xFFFFF8E6),
    warning100: Color(0xFFFFF1CC),
    warning200: Color(0xFFFFE399),
    warning300: Color(0xFFFFD466),
    warning400: Color(0xFFFFC633),
    warning500: Color(0xFFFFB800),
    warning600: Color(0xFFCC9300),
    warning700: Color(0xFF996E00),
    warning800: Color(0xFF664A00),
    warning900: Color(0xFF332500),
    warning950: Color(0xFF191200),
    information50: Color(0xFFE6F2FB),
    information100: Color(0xFFCCE5F7),
    information200: Color(0xFF99CBEF),
    information300: Color(0xFF66B1E7),
    information400: Color(0xFF3397DF),
    information500: Color(0xFF007DD7),
    information600: Color(0xFF0064AC),
    information700: Color(0xFF004B81),
    information800: Color(0xFF003256),
    information900: Color(0xFF00192B),
    information950: Color(0xFF000D15),
  );

  Color substitute(KigenSvgColorMapper m, Color c) =>
      m.substitute(null, 'path', 'fill', c);

  group('KigenSvgColorMapper', () {
    const KigenSvgColorMapper mapper = KigenSvgColorMapper(other);

    test('every ramp stop in the assets resolves to the live palette', () {
      final List<Color> live = <Color>[
        other.primary50,
        other.primary100,
        other.primary200,
        other.primary300,
        other.primary400,
        other.primary500,
        other.primary600,
        other.primary700,
        other.primary800,
        other.primary900,
        other.primary950,
      ];
      int i = 0;
      for (final MapEntry<int, Color> stop in ramp.entries) {
        expect(
          substitute(mapper, stop.value),
          live[i],
          reason:
              '#${stop.key.toRadixString(16).toUpperCase()} is not mapped — '
              'add it to KigenSvgColorMapper._stopForRgb',
        );
        i++;
      }
    });

    test('non-brand colours pass through untouched', () {
      // The greys, skin tones and accents that make an illustration an
      // illustration. Repainting these is the failure mode a blanket srcIn
      // filter has, and the reason this class exists.
      for (final Color c in const <Color>[
        Color(0xFF263238),
        Color(0xFFA6A6A6),
        Color(0xFFFFB573),
        Color(0xFF407BFF),
        Color(0xFF0D0D0D),
        Color(0xFFFFFFFF),
      ]) {
        expect(substitute(mapper, c), c);
      }
    });

    test('artwork alpha survives the swap', () {
      final Color half = const Color(0xFFFF9900).withValues(alpha: 0.5);
      final Color out = substitute(mapper, half);
      expect(out.a, closeTo(0.5, 0.001));
      expect(out.toARGB32() & 0x00FFFFFF, other.primary500.toARGB32() & 0x00FFFFFF);
    });

    test('equality tracks the palette, so the picture cache still hits', () {
      // SvgAssetLoader puts the mapper in its cache key and its own ==. Identity
      // equality here would re-parse every SVG on every rebuild.
      const KigenSvgColorMapper a = KigenSvgColorMapper(
        KigenPrimitives.fallback,
      );
      const KigenSvgColorMapper b = KigenSvgColorMapper(
        KigenPrimitives.fallback,
      );
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a == mapper, isFalse);
    });
  });

  group('brand SVG assets', () {
    /// Files that already use at least one exact ramp stop. Scoping the checks
    /// to these keeps unrelated art out of it — `refer_step_4.svg` has a gold
    /// gradient two units off `#FF9900` that has nothing to do with the brand.
    final List<File> brandFiles = <File>[];
    final Map<File, Set<int>> strays = <File, Set<int>>{};

    setUpAll(() {
      final RegExp hex = RegExp(r'#([0-9A-Fa-f]{6})');
      for (final FileSystemEntity e
          in Directory('assets/svg').listSync(recursive: true)) {
        if (e is! File || !e.path.endsWith('.svg')) continue;
        final Set<int> used = hex
            .allMatches(e.readAsStringSync())
            .map((m) => int.parse(m.group(1)!, radix: 16))
            .toSet();
        if (used.intersection(ramp.keys.toSet()).isEmpty) continue;
        brandFiles.add(e);
        strays[e] = used.difference(ramp.keys.toSet());
      }
    });

    test('the asset set is non-empty', () {
      // A rename or a moved folder would otherwise turn every check below into
      // a vacuous pass.
      expect(brandFiles, isNotEmpty);
    });

    test('no near-miss hexes in a file that uses the ramp', () {
      // 8 is wide enough to catch a re-export (`#FFEACA` sits 2 off
      // `#FFEBCC`, `#FFB531` 8 off `#FFAD33`) and narrow enough to clear the
      // warm tones the illustrations legitimately use — the closest, `#FFB573`,
      // is 13 away.
      const int nearMiss = 8;
      int distance(int a, int b) => <int>[16, 8, 0]
          .map((s) => (((a >> s) & 0xFF) - ((b >> s) & 0xFF)).abs())
          .reduce((x, y) => x > y ? x : y);

      final List<String> found = <String>[];
      for (final File f in brandFiles) {
        for (final int c in strays[f]!) {
          final int d = ramp.keys
              .map((s) => distance(c, s))
              .reduce((x, y) => x < y ? x : y);
          if (d <= nearMiss) {
            found.add(
              '${f.path}: #${c.toRadixString(16).toUpperCase().padLeft(6, '0')} '
              '($d off a ramp stop)',
            );
          }
        }
      }
      expect(
        found,
        isEmpty,
        reason:
            'these are almost-but-not-quite ramp stops, so the mapper will '
            'skip them and they will not follow /api/theme:\n${found.join('\n')}',
      );
    });

    test('the pre-rebrand green is gone', () {
      // #55AE7B was the old brand. It is not on the ramp, so a file that still
      // carries it renders green under any palette.
      for (final FileSystemEntity e
          in Directory('assets/svg').listSync(recursive: true)) {
        if (e is! File || !e.path.endsWith('.svg')) continue;
        expect(
          e.readAsStringSync().toUpperCase(),
          isNot(contains('#55AE7B')),
          reason: '${e.path} still uses the pre-rebrand green',
        );
      }
    });
  });
}
