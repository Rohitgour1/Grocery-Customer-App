import 'package:flutter_test/flutter_test.dart';
import 'package:project/helper/utils/generalImports.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Theme Switching Logic', () {
    late SessionManager session;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      session = SessionManager(prefs: prefs);
      Constant.session = session;
    });

    test('defaults to light theme mode when no theme is stored', () {
      expect(session.themeMode, AppThemeMode.light);
      expect(session.isDark, isFalse);
    });

    test('toggling theme from light to dark updates session and mode', () {
      expect(session.isDark, isFalse);

      session.setData(
        SessionManager.appThemeName,
        AppThemeMode.dark.storageValue,
        true,
      );

      expect(session.themeMode, AppThemeMode.dark);
      expect(session.isDark, isTrue);
    });

    test(
      'ThemeModeCubit toggleTheme and setThemeMode emit and persist',
      () async {
        final cubit = ThemeModeCubit();

        // Subscribed before the first change: the cubit's stream is async, so a
        // list collected by a listener would still be empty at the end of this
        // body. The `emitsDone` is what makes the no-op assertion below real —
        // it fails if a third mode slips out before close.
        final Future<void> emissions = expectLater(
          cubit.stream,
          emitsInOrder(<Object>[
            AppThemeMode.dark,
            AppThemeMode.light,
            emitsDone,
          ]),
        );

        expect(cubit.state, AppThemeMode.light);
        expect(cubit.isDark, isFalse);

        cubit.toggleTheme();
        expect(cubit.state, AppThemeMode.dark);
        expect(Constant.session.getData(SessionManager.appThemeName), 'Dark');

        cubit.setThemeMode(AppThemeMode.light);
        expect(cubit.state, AppThemeMode.light);
        expect(Constant.session.getData(SessionManager.appThemeName), 'Light');

        // Setting the mode already in effect must not emit — MaterialApp would
        // otherwise restart the crossfade from the theme it is already showing.
        cubit.setThemeMode(AppThemeMode.light);

        await cubit.close();
        await emissions;
      },
    );

    test('ThemeModeCubit starts from the persisted choice', () {
      Constant.session.setData(
        SessionManager.appThemeName,
        AppThemeMode.dark.storageValue,
        false,
      );

      final cubit = ThemeModeCubit();
      addTearDown(cubit.close);

      expect(cubit.state, AppThemeMode.dark);
      expect(cubit.isDark, isTrue);
    });
  });

  group('context.isDarkMode rides the theme crossfade', () {
    const Duration animation = Duration(milliseconds: 300);

    late bool observed;

    Widget app(ThemeMode mode) => MaterialApp(
      theme: buildKigenTheme(Brightness.light),
      darkTheme: buildKigenTheme(Brightness.dark),
      themeMode: mode,
      themeAnimationDuration: animation,
      themeAnimationCurve: Curves.easeInOut,
      home: Builder(
        builder: (BuildContext context) {
          observed = context.isDarkMode;
          return const SizedBox.shrink();
        },
      ),
    );

    testWidgets('reads the ambient theme, not the stored flag', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      Constant.session = SessionManager(
        prefs: await SharedPreferences.getInstance(),
      );
      // Stored choice says dark; the rendered theme says light. The rendered
      // one is what the app draws, so it is what must be reported.
      Constant.session.setData(
        SessionManager.appThemeName,
        AppThemeMode.dark.storageValue,
        false,
      );

      await tester.pumpWidget(app(ThemeMode.light));

      expect(Constant.session.isDark, isTrue);
      expect(observed, isFalse);
    });

    testWidgets('stays light until the crossfade passes its midpoint', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(app(ThemeMode.light));
      expect(observed, isFalse);

      await tester.pumpWidget(app(ThemeMode.dark));

      // A third of the way in, eased to ~0.2 — ThemeData.lerp still reports the
      // light brightness. This is the whole point: an asset path or a hex that
      // flipped on the tap frame would already be dark here, on top of a
      // still-light screen.
      await tester.pump(const Duration(milliseconds: 100));
      expect(observed, isFalse);

      await tester.pump(const Duration(milliseconds: 150));
      expect(observed, isTrue);

      await tester.pumpAndSettle();
      expect(observed, isTrue);
    });
  });
}
