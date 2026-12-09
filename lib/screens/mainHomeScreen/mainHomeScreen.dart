import 'package:geolocator/geolocator.dart';
import 'package:project/features/deep_link/deep_link_dispatcher.dart';
import 'package:project/helper/utils/generalImports.dart';

/// How much room the floating bottom nav card takes above the safe-area
/// bottom: the 77pt card plus the 16pt margin beneath it.
///
/// The card floats over the pages rather than sitting in a reserved strip, so
/// nothing below this line is visible. Anything a tab pins to its own bottom
/// edge has to clear it — add the safe-area inset, since the card is inside a
/// [SafeArea] and a page body usually is not.
const double kBottomNavCardInset = 77 + 16;

/// Bottom padding a bottom-nav tab must reserve so its last item scrolls clear
/// of the floating nav card.
///
/// The card is inside a [SafeArea] and the tab bodies are not, so the system
/// inset is added here. Apply it *inside* the tab's scrollable — as scroll-view
/// padding or a trailing sliver — never as padding around it, which would clip
/// the content short instead of letting it scroll past.
///
/// Only for the four screens in [HomeMainScreenProvider.setPages]. The pushed
/// copies of the cart and category screens have no nav card over them, so they
/// must not add it.
double bottomNavContentInset(BuildContext context) =>
    kBottomNavCardInset + MediaQuery.viewPaddingOf(context).bottom;

class HomeMainScreen extends StatefulWidget {
  const HomeMainScreen({Key? key}) : super(key: key);

  @override
  State<HomeMainScreen> createState() => HomeMainScreenState();
}

class HomeMainScreenState extends State<HomeMainScreen> {
  NetworkStatus networkStatus = NetworkStatus.online;
  late HomeMainScreenProvider _homeMainScreenProvider;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _homeMainScreenProvider = context.read<HomeMainScreenProvider>();
  }

  @override
  void dispose() {
    _homeMainScreenProvider.scrollController[0].removeListener(() {});
    _homeMainScreenProvider.scrollController[1].removeListener(() {});
    _homeMainScreenProvider.scrollController[2].removeListener(() {});
    _homeMainScreenProvider.scrollController[3].removeListener(() {});
    super.dispose();
  }

  String _getAdminLangId(BuildContext context) {
    final fromSession = Constant.session.getData(
      SessionManager.keyAdminLangIdForFcm,
    );
    if (fromSession.isNotEmpty) return fromSession;
    final selectedId = Constant.session.getData(
      SessionManager.keySelectedLanguageId,
    );
    final languages = context.read<LanguageProvider>().languages;
    for (var lang in languages) {
      final isMatch = selectedId.isNotEmpty
          ? lang.id.toString() == selectedId
          : lang.isDefault == "1";
      if (isMatch) return lang.adminLangIdForFcm ?? "";
    }
    return "";
  }

  @override
  void initState() {
    if (mounted) {
      context.read<HomeMainScreenProvider>().setPages();
    }
    Future.delayed(Duration.zero, () async {
      await LocalAwesomeNotification().requestNotificationPermission(context);
      context.read<AppSettingsProvider>().getAppSettingsProvider(context);

      await LocalAwesomeNotification().init(context);

      if (Constant.session.getData(SessionManager.keyFCMToken).trim().isEmpty) {
        await FirebaseMessaging.instance
            .getToken()
            .then((token) {
              Constant.session.setData(
                SessionManager.keyFCMToken,
                token!,
                false,
              );

              Map<String, String> params = {
                ApiAndParams.fcmToken:
                    /* Constant.session.getData(SessionManager.keyFCMToken) */ token,
                ApiAndParams.platform: Platform.isAndroid ? "android" : "ios",
                ApiAndParams.languageId: _getAdminLangId(context),
              };

              registerFcmKey(context: context, params: params);
            })
            .onError((e, _) {
              return;
            });
      }

      LocationPermission permission;
      permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      } else if (permission == LocationPermission.deniedForever) {
        return Future.error('Location Not Available');
      }

      if ((Constant.session.getData(SessionManager.keyLatitude) == "" &&
              Constant.session.getData(SessionManager.keyLongitude) == "") ||
          (Constant.session.getData(SessionManager.keyLatitude) == "0" &&
              Constant.session.getData(SessionManager.keyLongitude) == "0")) {
        Navigator.pushNamed(
          context,
          confirmLocationScreen,
          arguments: [null, "location"],
        );
      } else {
        if (context.read<HomeMainScreenProvider>().getCurrentPage() == 0) {
          if (Constant.popupBannerEnabled) {
            showDialog(
              context: context,
              builder: (BuildContext context) {
                return CustomDialog();
              },
            );
          }
        }

        if (Constant.session.isUserLoggedIn()) {
          await getAppNotificationSettingsRepository(
            params: {},
            context: context,
          ).catchError((_) => <String, dynamic>{ApiAndParams.status: "0"}).then(
            (value) async {
              if (value[ApiAndParams.status].toString() == "1") {
                /* late AppNotificationSettings notificationSettings =
                      AppNotificationSettings.fromJson(value);
                  if (notificationSettings.data != null && ((notificationSettings.data?.length ?? 0) >= 1 && (notificationSettings.data?.length ?? 0) <= 11)) {
                    await updateAppNotificationSettingsRepository(params: {
                      ApiAndParams.statusIds: "1,2,3,4,5,6,7,8,9,10,11",
                      ApiAndParams.mobileStatuses: "0,1,1,1,1,1,1,1,1,1,1",
                      ApiAndParams.mailStatuses: "0,1,1,1,1,1,1,1,1,1,1"
                    }, context: context);
                  } */
              }
            },
          );
        }
      }
    });

    // The app is now somewhere a link can safely land: settings, session and
    // the delivery location are all resolved by the time this screen is
    // reached, and every splash branch ends here or at a screen that cannot
    // host a link anyway. A link that arrived during startup has been held by
    // the dispatcher until this call, because opening a product before the
    // location is set shows an empty catalogue rather than the product.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      DeepLinkDispatcher.instance.markAppReady();
    });

    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<HomeMainScreenProvider, LanguageProvider>(
      builder: (context, homeMainScreenProvider, _, child) {
        return Scaffold(
          // The nav card lives in the body, not the bottomNavigationBar slot:
          // that slot reserves a strip underneath the body, and the strip
          // painted a band of scaffold background around the card. In a Stack
          // the pages run full height and the card floats over them, which is
          // what the Figma design shows.
          body: Stack(
            children: [
              networkStatus == NetworkStatus.online
                  ? PopScope(
                      canPop: false,
                      onPopInvokedWithResult: (didPop, _) {
                        if (didPop) {
                          return;
                        } else {
                          if (homeMainScreenProvider.currentPage == 0) {
                            if (Platform.isAndroid) {
                              SystemNavigator.pop();
                            } else if (Platform.isIOS) {
                              exit(0);
                            }
                          } else {
                            setState(() {});
                            homeMainScreenProvider.currentPage = 0;
                          }
                        }
                      },
                      child: IndexedStack(
                        index: homeMainScreenProvider.currentPage,
                        children: homeMainScreenProvider.getPages(),
                      ),
                    )
                  : Center(child: CustomTextLabel(jsonKey: checkInternetLabel)),
              PositionedDirectional(
                start: 0,
                end: 0,
                bottom: 0,
                child: homeBottomNavigation(
                  homeMainScreenProvider.getCurrentPage(),
                  homeMainScreenProvider.selectBottomMenu,
                  homeMainScreenProvider.getPages().length,
                  context,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Figma node 93:2435 — a floating rounded card, not a full-width bar.
  ///
  /// Hand-built rather than a [BottomNavigationBar]: that widget paints edge to
  /// edge, owns its own label/icon colour states, and clips nothing, so it can
  /// express neither the inset card nor the indicator that bleeds off the
  /// active tab's bottom edge.
  Widget homeBottomNavigation(
    int selectedIndex,
    Function selectBottomMenu,
    int totalPage,
    BuildContext context,
  ) {
    final List<String> labels = [
      getTranslatedValue(context, homeBottomMenuHomeLabel),
      getTranslatedValue(context, homeBottomMenuCategoryLabel),
      getTranslatedValue(context, homeBottomMenuCartLabel),
      getTranslatedValue(context, homeBottomMenuProfileLabel),
    ];
    final List<String> icons = [
      AppAssets.navHomeIcon,
      AppAssets.navCategoryIcon,
      AppAssets.navCartIcon,
      AppAssets.navProfileIcon,
    ];
    // Filled counterparts, one per tab (Figma 1641:5323). The list stays
    // nullable because _navTab falls back to the outline glyph in the brand
    // colour, which is what a tab added later gets until its filled glyph is
    // cut.
    final List<String?> activeIcons = [
      AppAssets.navHomeActiveIcon,
      AppAssets.navCategoryActiveIcon,
      AppAssets.navCartActiveIcon,
      AppAssets.navProfileActiveIcon,
    ];

    return SafeArea(
      top: false,
      child: Padding(
        // Keep in step with [kBottomNavCardInset].
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Container(
          height: 77,
          decoration: BoxDecoration(
            color: context.colors.surfaceDefault,
            border: Border.all(color: context.colors.borderSubtle),
            borderRadius: BorderRadius.circular(16),
            // Figma casts the shadow both ways so the card reads as floating
            // over content that scrolls beneath it, not resting on the edge.
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                offset: const Offset(0, 12),
                blurRadius: 16,
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                offset: const Offset(0, -12),
                blurRadius: 16,
              ),
            ],
          ),
          // The bump hangs past the card's bottom edge; without this it would
          // paint over the rounded corners on the first and last tab.
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final double tabWidth = constraints.maxWidth / totalPage;
                return Stack(
                  children: [
                    // Positioned across the whole bar rather than inside the
                    // active tab, which is what lets it slide between tabs — a
                    // per-tab child can only appear and disappear.
                    AnimatedPositionedDirectional(
                      duration: const Duration(milliseconds: 380),
                      curve: Curves.easeOutCubic,
                      start: tabWidth * (selectedIndex + 0.5) - _bumpWidth / 2,
                      // Sunk so only its crown clears the bar's edge.
                      bottom: _bumpReveal - _bumpHeight,
                      width: _bumpWidth,
                      height: _bumpHeight,
                      child: IgnorePointer(
                        child: CustomPaint(
                          size: Size.infinite,
                          painter: _BumpPainter(
                            context.colors.brandBackgroundDefault,
                          ),
                        ),
                      ),
                    ),
                    Row(
                      children: List.generate(
                        totalPage,
                        (index) => Expanded(
                          child: _navTab(
                            context,
                            label: labels[index],
                            icon: icons[index],
                            activeIcon: activeIcons[index],
                            isActive: selectedIndex == index,
                            onTap: () => selectBottomMenu(index),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _navTab(
    BuildContext context, {
    required String label,
    required String icon,
    required String? activeIcon,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    // Tabs without a filled counterpart reuse their outline glyph in the brand
    // colour, which still reads as active alongside the bump and the darker
    // label.
    final String glyph = isActive ? (activeIcon ?? icon) : icon;

    return GestureDetector(
      onTap: onTap,
      // Tabs are taller than their contents, so without this only the glyph and
      // label would respond rather than the full column.
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 6,
        children: [
          defaultImg(
            image: glyph,
            height: 24,
            width: 24,
            iconColor: isActive
                ? context.colors.brandBackgroundDefault
                : context.colors.foregroundPrimary,
          ),
          CustomTextLabel(
            text: label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.labelMedium.copyWith(
              color: isActive
                  ? context.colors.foregroundPrimary
                  : context.colors.foregroundSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

// Figma exports the indicator at 42 x 23.9241, but only a sliver of it was ever
// meant to show. Drawn at this reduced size with a 5pt reveal it reads as the
// soft bump in the design rather than a wide orange slab.
const double _bumpWidth = 22;
const double _bumpHeight = 14;
const double _bumpReveal = 5;

/// The Figma indicator path, painted rather than loaded as an SVG so it takes
/// the theme's brand colour and scales to any bump size without a second asset.
class _BumpPainter extends CustomPainter {
  const _BumpPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // Source viewBox, so the path below stays the exported numbers.
    final double sx = size.width / 42.0;
    final double sy = size.height / 23.9241;
    final Path path = Path()
      ..moveTo(0, 14.7295 * sy)
      ..cubicTo(
        0,
        11.1831 * sy,
        2.03959 * sx,
        7.95286 * sy,
        5.24151 * sx,
        6.42814 * sy,
      )
      ..lineTo(16.7007 * sx, 0.971395 * sy)
      ..cubicTo(
        19.4206 * sx,
        -0.323798 * sy,
        22.5794 * sx,
        -0.323798 * sy,
        25.2993 * sx,
        0.971395 * sy,
      )
      ..lineTo(36.7585 * sx, 6.42814 * sy)
      ..cubicTo(
        39.9604 * sx,
        7.95286 * sy,
        42 * sx,
        11.1831 * sy,
        42 * sx,
        14.7295 * sy,
      )
      ..cubicTo(
        42 * sx,
        19.8075 * sy,
        37.8835 * sx,
        23.9241 * sy,
        32.8054 * sx,
        23.9241 * sy,
      )
      ..lineTo(9.19456 * sx, 23.9241 * sy)
      ..cubicTo(4.11654 * sx, 23.9241 * sy, 0, 19.8075 * sy, 0, 14.7295 * sy)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_BumpPainter old) => old.color != color;
}
