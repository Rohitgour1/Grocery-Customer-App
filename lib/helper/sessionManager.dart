import 'package:google_sign_in/google_sign_in.dart';
import 'package:project/helper/utils/generalImports.dart';
import 'package:project/models/PlaceDetailsModel.dart';

class SessionManager extends ChangeNotifier {
  static String isUserLogin = "isUserLogin";
  static String introSlider = "introSlider";
  static String appThemeName = "appThemeName";
  // Cached /api/theme `data` payload (admin-driven Kigen palette) as JSON.
  //
  // Suffixed `V2` because the payload shape changed: it used to hold one ramp
  // set at the top level, and now holds one block per module id. An old-shape
  // cache still parses far enough to look valid, so it has to be ignored by key
  // rather than detected — an upgrading user would otherwise sit on a palette
  // that no refresh can replace.
  static String keyThemePalette = "keyThemePaletteV2";
  static String keySelectedLanguageId = "selectedLanguageId";
  static String keySelectedLanguageCode = "selectedLanguageCode";
  static String keyAdminLangIdForFcm = "adminLangIdForFcm";
  static String keyCachedAvailableLanguages = "keyCachedAvailableLanguages";
  static String keyCachedLanguageJsonPrefix = "keyCachedLanguageJson_";
  static String keyRecentAddressSearch = "recentAddress";
  static String keySkipLogin = "keySkipLogin";
  static String keyUserName = "username";
  static String keyUserImage = "image";
  static String keyPhone = "phone";
  static String keyEmail = "email";
  static String keyCountryCode = "countryCode";
  static String keyReferralCode = "referral_code";
  static String keyUserStatus = "userStatus";
  static String keyToken = "keyToken";
  static String keyFCMToken = "keyFCMToken";
  static String keyIsGrid = "isGrid";
  static String keyLatitude = "keyLatitude";
  static String keyLongitude = "keyLongitude";
  static String keyAddress = "keyAddress";
  static String keyWalletBalance = "keyWalletBalance";
  static String keyGuestCartItems = "keyGuestCartItems";
  static String keyLoginType = "keyLoginType";
  static String keyIsSubscriptionPlans = "keyIsSubscriptionPlans";
  static String keyHasActiveSubscription = "keyHasActiveSubscription";
  static String keySubscriptionName = "keySubscriptionName";
  static String keySubscriptionExpiryDate = "keySubscriptionExpiryDate";

  /// The signed-in user's `custom_field_values` as a JSON string, so the edit
  /// profile form can prefill without waiting on `user_details`. Cleared with
  /// the rest of the session on logout.
  static String keyCustomFieldValues = "keyCustomFieldValues";

  // active multi-module id, sent as X-Module-Id header. Empty until the user
  // picks a module; see [getModuleId] for what stands in until then.
  static String keyModuleId = "keyModuleId";

  // The module the admin flagged `module_is_default` in /api/theme, written by
  // ThemePaletteCubit as it parses. Held separately from [keyModuleId] so the
  // user's own choice always outranks it.
  static String keyDefaultModuleId = "keyDefaultModuleId";

  static String keyPermissionGalleryHidePromptPermanently =
      "keyPermissionGalleryHidePromptPermanently";
  static String keyPermissionNotificationHidePromptPermanently =
      "keyPermissionNotificationHidePromptPermanently";
  static String keyPermissionLocationHidePromptPermanently =
      "keyPermissionLocationHidePromptPermanently";
  static String keyPermissionCameraHidePromptPermanently =
      "keyPermissionCameraHidePromptPermanently";
  static String keyPermissionMicrophoneHidePromptPermanently =
      "keyPermissionMicrophoneHidePromptPermanently";

  //search address
  static String keySuggestionsCache = "input";
  static String keyPlaceDetails = "place_id";

  /// Queries the user has run in product search, newest first, as a JSON list.
  /// Suffixed per module by [RecentSearchStore] — "paracetamol" belongs to
  /// pharmacy, not to grocery.
  static String keyRecentProductSearches = "keyRecentProductSearches";

  /// The on-device category + brand index product search matches against
  /// before the network answers, as a JSON list of [CatalogEntry]. Suffixed
  /// per module by [SearchCatalogRepository].
  static String keySearchCatalog = "keySearchCatalog";

  late SharedPreferences prefs;

  SessionManager({required this.prefs});

  String getData(String id) {
    return prefs.getString(id) ?? "";
  }

  /// The current theme mode, parsed from the persisted choice.
  AppThemeMode get themeMode => AppThemeMode.fromStorage(getData(appThemeName));

  /// Whether the app renders dark right now. Replaces the old persisted
  /// `isDarkTheme` flag — resolved on demand, so it can never drift from the
  /// user's choice.
  bool get isDark => themeMode.isDark;

  /// Rebuild listeners when needed.
  void notifyBrightnessChanged() => notifyListeners();

  void setData(String id, String val, bool isRefresh) {
    prefs.setString(id, val);
    if (isRefresh) {
      notifyListeners();
    }
  }

  // Guest cart is local-only, so scope it per module (grocery/pharmacy/...)
  // by suffixing the active module id. Switching modules then swaps which
  // local cart is visible, mirroring the server-side per-module cart.
  String _guestCartKey() => "${keyGuestCartItems}_${getModuleId()}";

  List<CartList> getGuestCartItems() {
    if (getData(_guestCartKey()).isNotEmpty) {
      return CartList.JsonToCartItems(getData(_guestCartKey()));
    } else {
      return [];
    }
  }

  void saveGuestCartItems(String jsonData) {
    setData(_guestCartKey(), jsonData, false);
  }

  void addItemIntoList(String id, String item) {
    if (!Constant.searchedItemsHistoryList.contains(item)) {
      Constant.searchedItemsHistoryList.add(item);
      prefs.setStringList(id, Constant.searchedItemsHistoryList);
    }
  }

  void clearItemList(String id) {
    Constant.searchedItemsHistoryList = [];
    prefs.setStringList(id, []);
  }

  Future setUserData({
    required BuildContext context,
    required String name,
    required String email,
    required String profile,
    required String countryCode,
    required String mobile,
    required String referralCode,
    required int status,
    required String token,
    required String balance,
    required String type,
  }) async {
    prefs.setString(keyToken, token);

    setData(keyUserName, name, true);
    setData(keyUserImage, profile, true);
    setData(keyEmail, email, true);
    prefs.setString(keyCountryCode, countryCode);
    prefs.setString(keyPhone, mobile);
    prefs.setString(keyReferralCode, referralCode);
    prefs.setInt(keyUserStatus, status);
    setBoolData(isUserLogin, true, true);
    prefs.setString(keyWalletBalance, balance.toString());
    prefs.setString(keyLoginType, type.toString());

    notifyListeners();
  }

  /// The signed-in user's custom field values, as stored by
  /// `UserProfileProvider`. Empty when the user has none or the API build
  /// predates the feature.
  CustomFieldValues getCustomFieldValues() =>
      CustomFieldValues.fromJson(getData(keyCustomFieldValues));

  void setDoubleData(String key, double value) {
    prefs.setDouble(key, value);
    notifyListeners();
  }

  double getDoubleData(String key) {
    return prefs.getDouble(key) ?? 0.0;
  }

  bool getBoolData(String key) {
    return prefs.getBool(key) ?? false;
  }

  void setBoolData(String key, bool value, bool isRefresh) {
    prefs.setBool(key, value);
    if (isRefresh) notifyListeners();
  }

  int getIntData(String key) {
    return prefs.getInt(key) ?? 0;
  }

  void setIntData(String key, int value) {
    prefs.setInt(key, value);
    notifyListeners();
  }

  bool isUserLoggedIn() {
    return getBoolData(isUserLogin);
  }

  /// Active module id for the X-Module-Id header, in precedence order:
  /// the user's own choice, then the admin's default module, then "1".
  ///
  /// The middle step is what makes the default module real. It feeds every
  /// request's X-Module-Id as well as the palette, so a store that defaults to
  /// eCommerce must not fetch Grocery's catalogue while painting eCommerce's
  /// brand — one value drives both, or they drift silently.
  String getModuleId() {
    final id = getData(keyModuleId);
    if (id.trim().isNotEmpty) return id;
    final fallback = getData(keyDefaultModuleId);
    return fallback.trim().isEmpty ? "1" : fallback;
  }

  void setModuleId(String moduleId, {bool isRefresh = true}) {
    setData(keyModuleId, moduleId, isRefresh);
  }

  /// Records the admin's default module. Never notifies: it is written while
  /// the palette is parsed, which can happen inside a cubit constructor during
  /// the first build.
  void setDefaultModuleId(String moduleId) {
    if (moduleId.trim().isEmpty) return;
    setData(keyDefaultModuleId, moduleId, false);
  }

  String hasActiveSubscription() {
    return getData(keyHasActiveSubscription);
  }

  bool isSubscriptionPlansAvailable() {
    return getBoolData(keyIsSubscriptionPlans);
  }

  String getSubscriptionName() {
    return getData(keySubscriptionName);
  }

  String getSubscriptionExpiryDate() {
    return getData(keySubscriptionExpiryDate);
  }

  void logoutUser(BuildContext buildContext) {
    showDialog<String>(
      context: buildContext,
      builder: (BuildContext context) => AlertDialog(
        backgroundColor: Theme.of(buildContext).cardColor,
        surfaceTintColor: Colors.transparent,
        title: CustomTextLabel(jsonKey: logoutTitleLabel, softWrap: true),
        content: CustomTextLabel(jsonKey: logoutMessageLabel, softWrap: true),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: CustomTextLabel(
              jsonKey: cancelLabel,
              softWrap: true,
              style: TextStyle(color: context.colors.foregroundPrimary),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _performLogout(buildContext);
            },
            child: CustomTextLabel(
              jsonKey: okLabel,
              softWrap: true,
              style: TextStyle(color: context.colors.brandBackgroundDefault),
            ),
          ),
        ],
      ),
    );
  }

  void silentLogout(BuildContext buildContext) {
    _performLogout(buildContext);
  }

  void _performLogout(BuildContext buildContext) {
    AuthProviders _authProvider;
    if (getData(keyLoginType) == "phone") {
      _authProvider = AuthProviders.phone;
    } else if (getData(keyLoginType) == "google") {
      _authProvider = AuthProviders.google;
    } else {
      _authProvider = AuthProviders.apple;
    }

    buildContext.read<CartProvider>().resetCartList();
    final fcmToken = getData(keyFCMToken);
    logoutApi(
      context: navigatorKey.currentContext ?? buildContext,
      fcmToken: fcmToken,
    ).catchError((_) {});
    // Survive prefs.clear(): the mode choice itself is kept; dark-or-not is
    // resolved on demand from AppThemeMode, so no derived flag to restore.
    String themeName = getData(appThemeName);
    String languageId = getData(keySelectedLanguageId);
    String latitude = getData(keyLatitude);
    String longitude = getData(keyLongitude);
    String address = getData(keyAddress);

    signOut(
      authProvider: _authProvider,
      firebaseAuth: FirebaseAuth.instance,
      googleSignIn: GoogleSignIn.instance,
    );
    prefs.clear();
    setBoolData(introSlider, true, false);
    setBoolData(isUserLogin, false, false);
    setData(appThemeName, themeName, false);
    setData(keySelectedLanguageId, languageId, false);
    setData(keyLatitude, latitude, false);
    setData(keyLongitude, longitude, false);
    setData(keyAddress, address, false);
    buildContext.read<CartListProvider>().cartList.clear();
    Navigator.of(buildContext).pushNamedAndRemoveUntil(
      loginAccountScreen,
      (Route<dynamic> route) => false,
    );
  }

  void deleteUserAccount(BuildContext buildContext) {
    // Check if wallet balance is greater than 0
    double walletBalance = double.tryParse(getData(keyWalletBalance)) ?? 0.0;

    if (walletBalance > 0) {
      // Show warning dialog if wallet has balance
      showDialog<String>(
        context: buildContext,
        builder: (BuildContext context) => AlertDialog(
          surfaceTintColor: Colors.transparent,
          backgroundColor: Theme.of(buildContext).cardColor,
          title: CustomTextLabel(
            jsonKey: walletBalanceNotZeroTitleLabel,
            softWrap: true,
          ),
          content: CustomTextLabel(
            jsonKey: walletBalanceNotZeroMessageLabel,
            softWrap: true,
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: CustomTextLabel(
                jsonKey: okLabel,
                softWrap: true,
                style: TextStyle(color: context.colors.brandBackgroundDefault),
              ),
            ),
          ],
        ),
      );
      return;
    }

    AuthProviders authProvider;
    if (getData(keyLoginType) == "phone") {
      authProvider = AuthProviders.phone;
    } else if (getData(keyLoginType) == "google") {
      authProvider = AuthProviders.google;
    } else {
      authProvider = AuthProviders.apple;
    }
    showDialog<String>(
      context: buildContext,
      builder: (BuildContext context) => AlertDialog(
        surfaceTintColor: Colors.transparent,
        backgroundColor: Theme.of(buildContext).cardColor,
        title: CustomTextLabel(jsonKey: deleteUserTitleLabel, softWrap: true),
        content: CustomTextLabel(
          jsonKey: deleteUserMessageLabel,
          softWrap: true,
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: CustomTextLabel(
              jsonKey: cancelLabel,
              softWrap: true,
              style: TextStyle(color: context.colors.foregroundPrimary),
            ),
          ),
          TextButton(
            onPressed: () async {
              buildContext.read<CartProvider>().resetCartList();
              await getDeleteAccountApi(context: context).then((
                response,
              ) async {
                if (response["status"].toString() == "1") {
                  // Survive prefs.clear(): keep the mode choice; dark-or-not
                  // resolves on demand from AppThemeMode.
                  String themeName = getData(appThemeName);
                  String languageId = getData(keySelectedLanguageId);
                  String latitude = getData(keyLatitude);
                  String longitude = getData(keyLongitude);
                  String address = getData(keyAddress);

                  signOut(
                    authProvider: authProvider,
                    firebaseAuth: FirebaseAuth.instance,
                    googleSignIn: GoogleSignIn.instance,
                  );
                  prefs.clear();
                  setBoolData(introSlider, true, false);
                  setBoolData(isUserLogin, false, false);
                  setData(appThemeName, themeName, false);
                  setData(keyLatitude, latitude, false);
                  setData(keyLongitude, longitude, false);
                  setData(keyAddress, address, false);
                  setData(keySelectedLanguageId, languageId, false);
                  context.read<CartListProvider>().cartList.clear();
                  Navigator.of(buildContext).pushNamedAndRemoveUntil(
                    loginAccountScreen,
                    (Route<dynamic> route) => false,
                  );
                  showMessage(
                    context,
                    response["message"],
                    MessageType.success,
                  );
                } else {
                  Navigator.pop(context);
                  showMessage(context, response["message"], MessageType.error);
                }
              });
            },
            child: CustomTextLabel(
              jsonKey: okLabel,
              softWrap: true,
              style: TextStyle(color: context.colors.brandBackgroundDefault),
            ),
          ),
        ],
      ),
    );
  }

  // map catch data store already search
  Future<void> saveAutocompleteSuggestions() async {
    // Keep only the last 20 entries
    final entries = Constant.autocompleteSuggestionsCache.entries.toList();
    if (entries.length > 20) {
      entries.removeRange(0, entries.length - 20); // Remove oldest
    }

    // Convert to a Map<String, List> for storage
    final limitedCache = Map.fromEntries(entries);
    await prefs.setString(
      SessionManager.keySuggestionsCache,
      jsonEncode(limitedCache),
    );
  }

  Future<void> savePlaceDetails() async {
    final entries = Constant.placeSelectionMap.entries.toList();
    if (entries.length > 20) {
      entries.removeRange(0, entries.length - 20); // Remove oldest
    }

    // Convert to Map<String, PlaceSelection> for storage
    final limitedCache = Map.fromEntries(
      entries.map((e) => MapEntry(e.key, e.value.toJson())),
    );

    await prefs.setString(
      SessionManager.keyPlaceDetails,
      jsonEncode(limitedCache),
    );
  }

  Future<void> loadAutocompleteSuggestions() async {
    final cacheJson = prefs.getString(SessionManager.keySuggestionsCache);

    if (cacheJson != null && cacheJson.trim().isNotEmpty) {
      final Map<String, dynamic> decoded = jsonDecode(cacheJson);
      Constant.autocompleteSuggestionsCache = decoded.map(
        (key, value) => MapEntry(key, List<dynamic>.from(value)),
      );
    } else {
      Constant.autocompleteSuggestionsCache = {};
    }
  }

  Future<void> loadPlaceDetails() async {
    final cacheJson = prefs.getString(SessionManager.keyPlaceDetails);

    if (cacheJson != null && cacheJson.trim().isNotEmpty) {
      final Map<String, dynamic> decoded = jsonDecode(cacheJson);
      Constant.placeSelectionMap = decoded.map(
        (key, value) => MapEntry(key, PlaceDetailsModel.fromJson(value)),
      );
    } else {
      Constant.placeSelectionMap = {};
    }
  }
}
