import 'package:flutter_bloc/flutter_bloc.dart' show BlocBuilder, BlocProvider;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:project/features/deep_link/deep_link_listener.dart';
import 'package:project/helper/utils/generalImports.dart';
import 'package:project/helper/utils/analyticsHelper.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
late final SharedPreferences prefs;
GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
Brightness resolveAppBrightness() => AppThemeMode.fromStorage(
  Constant.session.getData(SessionManager.appThemeName),
).brightness;
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(
    SystemUiMode.edgeToEdge,
    overlays: SystemUiOverlay.values,
  );
  prefs = await SharedPreferences.getInstance();
  navigatorKey = GlobalKey<NavigatorState>();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    await FirebaseMessaging.instance.setAutoInitEnabled(true);
    FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };
  } catch (_) {}
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarContrastEnforced: false,
      systemStatusBarContrastEnforced: false,
    ),
  );
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  Map<dynamic, dynamic> offlineLanguage = {};
  try {
    offlineLanguage = json.decode(
      await rootBundle.loadString(Constant.getAssetsPath(4, "en")),
    );
  } catch (_) {}
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<CartProvider>(
          create: (context) => CartProvider(),
        ),
        ChangeNotifierProvider<PrescriptionProvider>(
          create: (context) => PrescriptionProvider(),
        ),
        ChangeNotifierProvider<ModuleProvider>(
          create: (context) => ModuleProvider(),
        ),
        ChangeNotifierProvider<HomeMainScreenProvider>(
          create: (context) => HomeMainScreenProvider(),
        ),
        ChangeNotifierProvider<CategoryListProvider>(
          create: (context) => CategoryListProvider(),
        ),
        ChangeNotifierProvider<CityByLatLongProvider>(
          create: (context) => CityByLatLongProvider(),
        ),
        ChangeNotifierProvider<HomeScreenProvider>(
          create: (context) => HomeScreenProvider(),
        ),
        ChangeNotifierProvider<ProductChangeListingTypeProvider>(
          create: (context) => ProductChangeListingTypeProvider(),
        ),
        ChangeNotifierProvider<FaqProvider>(create: (context) => FaqProvider()),
        ChangeNotifierProvider<ProductWishListProvider>(
          create: (context) => ProductWishListProvider(),
        ),
        ChangeNotifierProvider<ProductAddOrRemoveFavoriteProvider>(
          create: (context) => ProductAddOrRemoveFavoriteProvider(),
        ),
        ChangeNotifierProvider<UserProfileProvider>(
          create: (context) => UserProfileProvider(),
        ),
        ChangeNotifierProvider<CartListProvider>(
          create: (context) => CartListProvider(),
        ),
        ChangeNotifierProvider<LanguageProvider>(
          create: (context) =>
              LanguageProvider()..currentLocalOfflineLanguage = offlineLanguage,
        ),
        BlocProvider<ThemeModeCubit>(create: (context) => ThemeModeCubit()),
        BlocProvider<ThemePaletteCubit>(
          create: (context) => ThemePaletteCubit(),
        ),
        ChangeNotifierProvider<AppSettingsProvider>(
          create: (context) => AppSettingsProvider(),
        ),
        ChangeNotifierProvider<RecentlyVisitedProvider>(
          create: (context) => RecentlyVisitedProvider(),
        ),
        ChangeNotifierProvider<AddRecentlyVisitedProvider>(
          create: (context) => AddRecentlyVisitedProvider(),
        ),
        ChangeNotifierProvider<SubscriptionPaymentProvider>(
          create: (context) => SubscriptionPaymentProvider(),
        ),
        ChangeNotifierProvider<SubscriptionPlansProvider>(
          create: (context) => SubscriptionPlansProvider(),
        ),
        ChangeNotifierProvider<SubscriptionFaqsProvider>(
          create: (context) => SubscriptionFaqsProvider(),
        ),
        ChangeNotifierProvider<InAppPurchaseProvider>(
          create: (context) => InAppPurchaseProvider(),
        ),
        ChangeNotifierProvider<ActiveSubscriptionProvider>(
          create: (context) => ActiveSubscriptionProvider(),
        ),
        ChangeNotifierProvider<PromoCodeValidateProvider>(
          create: (context) => PromoCodeValidateProvider(),
        ),
      ],
      child: MyApp(),
    ),
  );
}
class MyApp extends StatefulWidget {
  const MyApp({Key? key}) : super(key: key);
  @override
  MyAppState createState() => MyAppState();
}
class _ThemedSystemUi extends StatelessWidget {
  const _ThemedSystemUi({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final bool isDark = context.isDarkMode;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarContrastEnforced: false,
        systemStatusBarContrastEnforced: false,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarIconBrightness: isDark
            ? Brightness.light
            : Brightness.dark,
      ),
      child: child,
    );
  }
}
class GlobalScrollBehavior extends ScrollBehavior {
  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics());
  }
}
class MyAppState extends State<MyApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ThemePaletteCubit>().refresh();
    });
  }
  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<SessionManager>(
      create: (_) => SessionManager(prefs: prefs),
      child: Consumer<SessionManager>(
        builder: (context, SessionManager sessionNotifier, child) {
          Constant.session = Provider.of<SessionManager>(
            context,
            listen: false,
          );
          if (Constant.session
              .getData(SessionManager.appThemeName)
              .toString()
              .isEmpty) {
            Constant.session.setData(
              SessionManager.appThemeName,
              AppThemeMode.light.storageValue,
              false,
            );
            Constant.session.loadAutocompleteSuggestions();
          }
          return BlocBuilder<ThemeModeCubit, AppThemeMode>(
            builder: (context, themeMode) {
              return Consumer<LanguageProvider>(
                builder: (context, languageProvider, child) {
                  final palette = context.watch<ThemePaletteCubit>();
                  final bool isDark = themeMode.isDark;
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      FocusManager.instance.primaryFocus?.unfocus();
                    },
                    child: MaterialApp(
                      navigatorKey: navigatorKey,
                      navigatorObservers: [
                        AnalyticsHelper.observer,
                        AppNavigationObserver.observer,
                      ],
                      builder: (context, child) {
                        return _ThemedSystemUi(
                          child: ScrollConfiguration(
                            behavior: GlobalScrollBehavior(),
                            child: Center(
                              child: Directionality(
                                textDirection:
                                    languageProvider.languageDirection
                                            .toLowerCase() ==
                                        "rtl"
                                    ? TextDirection.rtl
                                    : TextDirection.ltr,
                                child: DeepLinkListener(
                                  child: Overlay(
                                    initialEntries: [
                                      OverlayEntry(
                                        builder: (context) => SafeArea(
                                          bottom: Platform.isAndroid
                                              ? true
                                              : false,
                                          top: false,
                                          child: child!,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                      onGenerateRoute: RouteGenerator.generateRoute,
                      initialRoute: "/",
                      scrollBehavior: ScrollGlowBehavior(),
                      debugShowCheckedModeBanner: false,
                      title: Constant.appName,
                      theme:
                          buildKigenTheme(
                            Brightness.light,
                            primitives: palette.primitives,
                          ).copyWith(
                            textTheme: Theme.of(
                              context,
                            ).textTheme.merge(AppTypography.textTheme),
                          ),
                      darkTheme:
                          buildKigenTheme(
                            Brightness.dark,
                            primitives: palette.primitives,
                          ).copyWith(
                            textTheme: Theme.of(
                              context,
                            ).textTheme.merge(AppTypography.textTheme),
                          ),
                      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
                      themeAnimationDuration: const Duration(milliseconds: 300),
                      themeAnimationCurve: Curves.easeInOut,
                      localizationsDelegates: const [
                        CountryLocalizations.delegate,
                        GlobalMaterialLocalizations.delegate,
                        GlobalWidgetsLocalizations.delegate,
                        GlobalCupertinoLocalizations.delegate,
                      ],
                      home: SplashScreen(),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}