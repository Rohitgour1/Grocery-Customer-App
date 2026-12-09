import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:project/provider/appLanguageProvider.dart';
import 'package:project/theme/kigen/kigen_theme.dart';

/// Pumps [widget] inside the same ambient setup `main.dart` builds, which is
/// the minimum most widgets in this app need to render at all.
///
/// Three things a bare `MaterialApp(home: widget)` is missing here:
///
/// 1. **`context.colors`** — `KigenColors` is a `ThemeExtension`, and
///    `kigen_colors.dart` force-unwraps it (`extension<KigenColors>()!`) on
///    purpose, so a default `ThemeData()` throws on the first read. The theme
///    is built through [buildKigenTheme], the same call `main.dart` makes; its
///    `KigenPrimitives.fallback` default means no `/api/theme` fetch is needed.
/// 2. **`LanguageProvider`** — `getTranslatedValue` and `CustomTextLabel` both
///    do `context.read<LanguageProvider>()`, which throws
///    `ProviderNotFoundException` without an ancestor. A provider holding an
///    empty map is enough: lookups fall through to the raw key, which keeps
///    assertions readable. Pass [translations] to control what a key resolves
///    to when the rendered copy is the point of the test.
/// 3. **Feature providers/cubits** — pass them through [providers]. Anything
///    under `lib/features/checkout/` needs its own `MultiBlocProvider`,
///    because those three cubits are route-scoped in `routeGenerator.dart`
///    rather than registered app-wide in `main.dart`.
///
/// [providers] accepts `ChangeNotifierProvider` and `BlocProvider` alike —
/// both are `SingleChildWidget`.
Future<void> pumpApp(
  WidgetTester tester,
  Widget widget, {
  Brightness brightness = Brightness.light,
  List<SingleChildWidget> providers = const <SingleChildWidget>[],
  Map<dynamic, dynamic> translations = const <dynamic, dynamic>{},
}) async {
  // AppTypography resolves Outfit through GoogleFonts.getFont at runtime.
  // flutter_test blocks real HTTP, so leaving this on makes every text-bearing
  // test print a fetch failure; off, the scale silently falls back to the
  // default font. Metrics shift slightly — assert on widgets and values, not
  // on pixel geometry.
  GoogleFonts.config.allowRuntimeFetching = false;

  final LanguageProvider language = LanguageProvider()
    ..currentLanguage = translations;

  await tester.pumpWidget(
    MultiProvider(
      providers: <SingleChildWidget>[
        ChangeNotifierProvider<LanguageProvider>.value(value: language),
        ...providers,
      ],
      child: MaterialApp(
        theme: buildKigenTheme(brightness),
        home: Scaffold(body: widget),
      ),
    ),
  );
}
