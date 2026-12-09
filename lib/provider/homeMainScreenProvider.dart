import 'package:project/helper/utils/generalImports.dart';

class HomeMainScreenProvider extends ChangeNotifier {
  int currentPage = 0;

  List<ScrollController> scrollController = [
    ScrollController(),
    ScrollController(),
    ScrollController(),
    ScrollController(),
  ];

  //total pageListing
  List<Widget> pages = [];

  // Keys to force rebuild widgets on language change
  Key homeKey = UniqueKey();
  Key categoryKey = UniqueKey();
  Key cartKey = UniqueKey();
  Key profileKey = UniqueKey();

  setPages() {
    pages = [
      ChangeNotifierProvider<ProductListProvider>(
        key: homeKey,
        create: (context) {
          return ProductListProvider();
        },
        child: HomeScreen(scrollController: scrollController[0]),
      ),
      CategoryListScreen(
        key: categoryKey,
        scrollController: scrollController[1],
        isEmbedded: true,
      ),
      // Same providers the pushed cartScreen route supplies, so the tab copy
      // behaves identically. isEmbedded drops the app bar's back arrow, which
      // here would pop the whole app rather than leave the cart.
      ChangeNotifierProvider<PromoCodeProvider>(
        key: cartKey,
        create: (context) => PromoCodeProvider(),
        child: const CartListScreen(isEmbedded: true),
      ),
      ProfileScreen(key: profileKey, scrollController: scrollController[3]),
    ];
  }

  //change current screen based on bottom menu selection
  Future selectBottomMenu(int index) async {
    try {
      final bool isReTap = index == currentPage;

      // hasClients guards the cart tab, whose screen takes no controller, so
      // slot 2 is never attached. Reading .offset on it throws, and since the
      // refresh below sits in the same try that would swallow a re-tap.
      if (isReTap &&
          scrollController[currentPage].hasClients &&
          scrollController[currentPage].offset > 0) {
        scrollController[currentPage].animateTo(
          0,
          duration: const Duration(milliseconds: 400),
          curve: Curves.linear,
        );
      }

      currentPage = index;
      // Only the cart reloads on entry. Home, Category and Profile keep the
      // state they had — that is the whole point of the IndexedStack, and
      // rebuilding them threw away scroll position and category drill-down on
      // every tap while re-fetching data that had not changed. All four tabs
      // have pull-to-refresh for the manual case, and Profile rebuilds off
      // UserProfileProvider, so login/logout still lands without a reload.
      //
      // `!isReTap`: on entry only. Tapping Cart while already on Cart used to
      // regenerate cartKey too, which disposes the screen's State and runs
      // initState again — so a burst of taps tore the screen down mid-fetch
      // over and over and left the blank "Cart is Empty" state on screen.
      // Re-tapping a tab you are already on is a scroll-to-top gesture, not a
      // reload; pull-to-refresh is the reload.
      if (index == cartTabIndex && !isReTap) refreshPage(index);
    } catch (_) {}
    notifyListeners();
  }

  /// Index of the cart tab, the one tab whose data is worth re-fetching on
  /// every visit: price, stock and promo validity all decide money.
  static const int cartTabIndex = 2;

  // Reload a single tab by regenerating its key: the screen's State is
  // recreated, so its initState re-fetches. Other tabs keep their state
  // (keys unchanged -> IndexedStack preserves them).
  void refreshPage(int index) {
    switch (index) {
      case 0:
        homeKey = UniqueKey();
        break;
      case 1:
        categoryKey = UniqueKey();
        break;
      case cartTabIndex:
        cartKey = UniqueKey();
        break;
      case 3:
        profileKey = UniqueKey();
        break;
    }
    setPages();
  }

  getCurrentPage() {
    return currentPage;
  }

  getPages() {
    return pages;
  }

  // Refresh all pages after language change
  refreshAllPages() {
    // Generate new keys to force rebuild all pages
    homeKey = UniqueKey();
    categoryKey = UniqueKey();
    cartKey = UniqueKey();
    profileKey = UniqueKey();
    setPages();
  }
}
