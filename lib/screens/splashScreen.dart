import 'package:project/helper/utils/generalImports.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({Key? key}) : super(key: key);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  late PackageInfo packageInfo;
  String currentAppVersion = "1.0.0";

  @override
  void initState() {
    super.initState();

    Future.delayed(Duration.zero).then((value) async {
      callAllApis();
    });
  }

  Future callAllApis() async {
    try {
      // First launch: /api/theme sets the default module (brand, X-Module-Id).
      // Capped at 3s; on timeout main.dart's post-frame refresh corrects it.
      if (Constant.session.getData(SessionManager.keyThemePalette).isEmpty) {
        await context.read<ThemePaletteCubit>().refresh().timeout(
          const Duration(seconds: 3),
          onTimeout: () {},
        );
        if (!mounted) return;
      }

      context.read<AppSettingsProvider>().getAppSettingsProvider(context).then((
        value,
      ) async {
        packageInfo = await PackageInfo.fromPlatform();
        currentAppVersion = packageInfo.version;

        Map<String, String> params = {ApiAndParams.system_type: "1"};
        if (Constant.session
            .getData(SessionManager.keySelectedLanguageId)
            .isEmpty) {
          params[ApiAndParams.is_default] = "1";
        } else {
          params[ApiAndParams.id] = Constant.session.getData(
            SessionManager.keySelectedLanguageId,
          );
        }

        await context
            .read<LanguageProvider>()
            .getAvailableLanguageList(
              params: {ApiAndParams.system_type: "1"},
              context: context,
            )
            .then((value) {
              context
                  .read<LanguageProvider>()
                  .getLanguageDataProvider(params: params, context: context)
                  .then((value) {
                    debugPrint(
                      "Checking states: LanguageProvider=${context.read<LanguageProvider>().languageState}, AppSettings=${context.read<AppSettingsProvider>().settingsState}",
                    );
                    if (context.read<LanguageProvider>().languageState ==
                            LanguageState.loaded &&
                        context.read<AppSettingsProvider>().settingsState ==
                            SettingsState.loaded) {
                      debugPrint("Both providers loaded. Starting app...");
                      startTime();
                    } else {
                      debugPrint("Waiting for providers to load...");
                    }
                  });
            });
      });
    } on SocketException {
      context.read<AppSettingsProvider>().changeState();
    } catch (e) {
      context.read<AppSettingsProvider>().changeState();
    }
  }

  startTime() async {
    {
      if (Constant.appMaintenanceMode == "1") {
        Navigator.pushReplacementNamed(context, underMaintenanceScreen);
      } else if (Platform.isAndroid) {
        if (!Constant.session.getBoolData(SessionManager.introSlider)) {
          if ((Constant.isVersionSystemOn == "1" ||
                  Constant.currentRequiredAppVersion.isNotEmpty) &&
              (Version.parse(Constant.currentRequiredAppVersion) >
                  Version.parse(currentAppVersion))) {
            if (Constant.requiredForceUpdate == "1") {
              Navigator.pushReplacementNamed(context, introSliderScreen);
              Navigator.pushReplacementNamed(
                context,
                appUpdateScreen,
                arguments: true,
              );
            } else {
              Navigator.pushReplacementNamed(context, introSliderScreen);
              Navigator.pushNamed(context, appUpdateScreen, arguments: false);
            }
          } else {
            Navigator.pushReplacementNamed(context, introSliderScreen);
          }
        } else if (Constant.session.getBoolData(SessionManager.isUserLogin) &&
            Constant.session.getIntData(SessionManager.keyUserStatus) == 2) {
          if (Constant.isVersionSystemOn == "1" &&
              (Version.parse(Constant.currentRequiredAppVersion) >
                  Version.parse(currentAppVersion))) {
            if (Constant.requiredForceUpdate == "1") {
              Navigator.pushReplacementNamed(
                context,
                editProfileScreen,
                arguments: ["register", null],
              );
              Navigator.pushReplacementNamed(
                context,
                appUpdateScreen,
                arguments: true,
              );
            } else {
              Navigator.pushReplacementNamed(
                context,
                editProfileScreen,
                arguments: ["register", null],
              );
              Navigator.pushNamed(context, appUpdateScreen, arguments: false);
            }
          } else {
            Navigator.pushReplacementNamed(
              context,
              editProfileScreen,
              arguments: ["register", null],
            );
          }
        } else {
          if (Constant.session.getBoolData(SessionManager.keySkipLogin) ||
              Constant.session.getBoolData(SessionManager.isUserLogin)) {
            if ((Constant.session.getData(SessionManager.keyLatitude) == "" &&
                    Constant.session.getData(SessionManager.keyLongitude) ==
                        "") ||
                (Constant.session.getData(SessionManager.keyLatitude) == "0" &&
                    Constant.session.getData(SessionManager.keyLongitude) ==
                        "0")) {
              if (Constant.isVersionSystemOn == "1" &&
                  (Version.parse(Constant.currentRequiredAppVersion) >
                      Version.parse(currentAppVersion))) {
                if (Constant.requiredForceUpdate == "1") {
                  Navigator.pushReplacementNamed(context, mainHomeScreen);
                  Navigator.pushReplacementNamed(
                    context,
                    appUpdateScreen,
                    arguments: true,
                  );
                } else {
                  Navigator.pushReplacementNamed(context, mainHomeScreen);
                  Navigator.pushNamed(
                    context,
                    appUpdateScreen,
                    arguments: false,
                  );
                }
              } else {
                Navigator.pushReplacementNamed(context, mainHomeScreen);
              }
            } else {
              if (Constant.isVersionSystemOn == "1" &&
                  (Version.parse(Constant.currentRequiredAppVersion) >
                      Version.parse(currentAppVersion))) {
                if (Constant.requiredForceUpdate == "1") {
                  Navigator.pushReplacementNamed(context, mainHomeScreen);
                  Navigator.pushReplacementNamed(
                    context,
                    appUpdateScreen,
                    arguments: true,
                  );
                } else {
                  Navigator.pushReplacementNamed(context, mainHomeScreen);
                  Navigator.pushNamed(
                    context,
                    appUpdateScreen,
                    arguments: false,
                  );
                }
              } else {
                Navigator.pushReplacementNamed(context, mainHomeScreen);
              }
            }
          } else {
            Constant.session.setBoolData(
              SessionManager.keySkipLogin,
              true,
              false,
            );
            if (Constant.isVersionSystemOn == "1" &&
                (Version.parse(Constant.currentRequiredAppVersion) >
                    Version.parse(currentAppVersion))) {
              if (Constant.requiredForceUpdate == "1") {
                Navigator.pushReplacementNamed(context, mainHomeScreen);
                Navigator.pushReplacementNamed(
                  context,
                  appUpdateScreen,
                  arguments: true,
                );
              } else {
                Navigator.pushReplacementNamed(context, mainHomeScreen);
                Navigator.pushNamed(context, appUpdateScreen, arguments: false);
              }
            } else {
              Navigator.pushReplacementNamed(context, mainHomeScreen);
            }
          }
        }
      } else if (Platform.isIOS) {
        if (!Constant.session.getBoolData(SessionManager.introSlider)) {
          if ((Constant.isIosVersionSystemOn == "1" ||
                  Constant.currentRequiredIosAppVersion.isNotEmpty) &&
              (Version.parse(Constant.currentRequiredIosAppVersion) >
                  Version.parse(currentAppVersion))) {
            if (Constant.requiredIosForceUpdate == "1") {
              Navigator.pushReplacementNamed(context, introSliderScreen);
              Navigator.pushReplacementNamed(
                context,
                appUpdateScreen,
                arguments: true,
              );
            } else {
              Navigator.pushReplacementNamed(context, introSliderScreen);
              Navigator.pushNamed(context, appUpdateScreen, arguments: false);
            }
          } else {
            Navigator.pushReplacementNamed(context, introSliderScreen);
          }
        } else if (Constant.session.getBoolData(SessionManager.isUserLogin) &&
            Constant.session.getIntData(SessionManager.keyUserStatus) == 2) {
          if (await versionInformationAvailable()) {
            if (Constant.requiredIosForceUpdate == "1") {
              Navigator.pushReplacementNamed(
                context,
                editProfileScreen,
                arguments: ["register", null],
              );
              Navigator.pushReplacementNamed(
                context,
                appUpdateScreen,
                arguments: true,
              );
            } else {
              Navigator.pushReplacementNamed(
                context,
                editProfileScreen,
                arguments: ["register", null],
              );
              Navigator.pushNamed(context, appUpdateScreen, arguments: false);
            }
          } else {
            Navigator.pushReplacementNamed(
              context,
              editProfileScreen,
              arguments: ["register", null],
            );
          }
        } else {
          if (Constant.session.getBoolData(SessionManager.keySkipLogin) ||
              Constant.session.getBoolData(SessionManager.isUserLogin)) {
            if ((Constant.session.getData(SessionManager.keyLatitude) == "" &&
                    Constant.session.getData(SessionManager.keyLongitude) ==
                        "") ||
                (Constant.session.getData(SessionManager.keyLatitude) == "0" &&
                    Constant.session.getData(SessionManager.keyLongitude) ==
                        "0")) {
              if (await versionInformationAvailable()) {
                if (Constant.requiredIosForceUpdate == "1") {
                  Navigator.pushReplacementNamed(context, mainHomeScreen);
                  Navigator.pushReplacementNamed(
                    context,
                    appUpdateScreen,
                    arguments: true,
                  );
                } else {
                  Navigator.pushReplacementNamed(context, mainHomeScreen);
                  Navigator.pushNamed(
                    context,
                    appUpdateScreen,
                    arguments: false,
                  );
                }
              } else {
                Navigator.pushReplacementNamed(context, mainHomeScreen);
              }
            } else {
              if (await versionInformationAvailable()) {
                if (Constant.requiredIosForceUpdate == "1") {
                  Navigator.pushReplacementNamed(context, mainHomeScreen);
                  Navigator.pushReplacementNamed(
                    context,
                    appUpdateScreen,
                    arguments: true,
                  );
                } else {
                  Navigator.pushReplacementNamed(context, mainHomeScreen);
                  Navigator.pushNamed(
                    context,
                    appUpdateScreen,
                    arguments: false,
                  );
                }
              } else {
                Navigator.pushReplacementNamed(context, mainHomeScreen);
              }
            }
          } else {
            Constant.session.setBoolData(
              SessionManager.keySkipLogin,
              true,
              false,
            );
            if (await versionInformationAvailable()) {
              if (Constant.requiredIosForceUpdate == "1") {
                Navigator.pushReplacementNamed(context, mainHomeScreen);
                Navigator.pushReplacementNamed(
                  context,
                  appUpdateScreen,
                  arguments: true,
                );
              } else {
                Navigator.pushReplacementNamed(context, mainHomeScreen);
                Navigator.pushNamed(context, appUpdateScreen, arguments: false);
              }
            } else {
              Navigator.pushReplacementNamed(context, mainHomeScreen);
            }
          }
        }
      }
    }
  }

  Future<bool> versionInformationAvailable() async {
    return Constant.isIosVersionSystemOn == "1" &&
        (Version.parse(Constant.currentRequiredIosAppVersion) >
            Version.parse(currentAppVersion));
  }

  bool networkCheck() {
    checkInternetConnection()
        .then((checkInternet) {
          if (checkInternet) {
            debugPrint('Internet is available!');
            return true;
          } else {
            debugPrint('No internet connection!');
            return false;
          }
        })
        .catchError((e) {
          debugPrint('Error: $e');
          return e;
        });

    return false;
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<LanguageProvider>(
      builder: (contextLanguageProvider, languageProvider, child) {
        return Consumer<AppSettingsProvider>(
          builder: (context, appSettingsProvider, child) {
            if (languageProvider.languageState == LanguageState.error ||
                appSettingsProvider.settingsState == SettingsState.error) {
              bool hasTranslations =
                  languageProvider.currentLanguage.isNotEmpty ||
                  languageProvider.currentLocalOfflineLanguage.isNotEmpty;

              debugPrint(
                "Error state detected. Has translations: $hasTranslations",
              );

              return Scaffold(
                backgroundColor: Theme.of(context).cardColor,
                body: DefaultBlankItemMessageScreen(
                  height: context.height,
                  image: languageProvider.message.isNotEmpty
                      ? languageProvider.message
                      : appSettingsProvider.message ==
                            Constant.noInternetConnection
                      ? AppAssets.noInternetIcon
                      : AppAssets.somethingWentWrongIcon,
                  title: languageProvider.message.isNotEmpty
                      ? languageProvider.message
                      : appSettingsProvider.message ==
                            Constant.noInternetConnection
                      ? noInternetTitleLabel
                      : somethingWentWrongTitleLabel,
                  description: languageProvider.message.isNotEmpty
                      ? languageProvider.message
                      : appSettingsProvider.message ==
                            Constant.noInternetConnection
                      ? noInternetDescriptionLabel
                      : somethingWentWrongDescriptionLabel,
                  buttonTitle: tryAgainLabel,
                  isTranslationKey: hasTranslations,
                  callback: () async {
                    await callAllApis();
                  },
                ),
              );
            } else {
              final bool isDark = context.isDarkMode;
              return AnnotatedRegion<SystemUiOverlayStyle>(
                value: SystemUiOverlayStyle(
                  statusBarColor: Colors.transparent,
                  statusBarIconBrightness: isDark
                      ? Brightness.light
                      : Brightness.dark,
                  statusBarBrightness: isDark
                      ? Brightness.dark
                      : Brightness.light,
                  systemNavigationBarColor: Colors.transparent,
                  systemNavigationBarContrastEnforced: false,
                  systemStatusBarContrastEnforced: false,
                ),
                child: Scaffold(
                  backgroundColor: context.colors.surfaceDefault,
                  body: SafeArea(
                    child: Stack(
                      children: [
                        Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            spacing: 14,
                            children: [
                              SizedBox(
                                height: 120,
                                width: 120,
                                child: defaultImg(
                                  image: Constant.themedLogo,
                                  requiredRTL: false,
                                  useThemeColors: false,
                                ),
                              ),
                              // Not a translation key: languages
                              // aren't loaded yet on a cold start.
                              Text(
                                Constant.appName,
                                textAlign: TextAlign.center,
                                style: AppTypography.headlineMedium.copyWith(
                                  color: context.colors.foregroundPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        PositionedDirectional(
                          start: 0,
                          end: 0,
                          bottom: 0,
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: CustomTextLabel(
                              jsonKey: madeByLabel,
                              textAlign: TextAlign.center,
                              style: AppTypography.labelLarge.copyWith(
                                color: context.colors.foregroundPrimary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }
          },
        );
      },
    );
  }

  @override
  void dispose() {
    super.dispose();
  }
}
