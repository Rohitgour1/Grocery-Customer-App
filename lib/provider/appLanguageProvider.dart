import 'package:project/helper/utils/generalImports.dart';
import 'package:project/models/languageJsonData.dart';

enum LanguageState { initial, loading, updating, loaded, error }

class LanguageProvider extends ChangeNotifier {
  LanguageState languageState = LanguageState.initial;
  LanguageJsonData? jsonData;
  Map<dynamic, dynamic> currentLanguage = {};
  Map<dynamic, dynamic> currentLocalOfflineLanguage = {};
  String languageDirection = "";
  List<LanguageListData> languages = [];
  LanguageList? languageList;
  String message = "";
  String selectedLanguage = "0";

  /// In-memory cache for fast language switching in the current session.
  final Map<String, LanguageJsonData> _cachedLanguageData = {};

  /// Helper to apply language data to state, update session keys, and notify listeners.
  Future<void> _applyLanguageData(
    LanguageJsonData data,
    BuildContext context,
  ) async {
    jsonData = data;
    languageDirection = data.data?.type ?? "ltr";
    currentLanguage = data.data?.jsonData ?? {};
    selectedLanguage = data.data?.id?.toString() ?? "0";

    Constant.session.setData(
      SessionManager.keySelectedLanguageId,
      data.data?.id?.toString() ?? "",
      false,
    );

    Constant.session.setData(
      SessionManager.keySelectedLanguageCode,
      data.data?.code?.toString() ?? "",
      false,
    );

    // Save admin_lang_id_for_fcm from language list
    if (languageList?.data != null) {
      for (var lang in languageList!.data!) {
        if (lang.id.toString() == data.data?.id?.toString()) {
          Constant.session.setData(
            SessionManager.keyAdminLangIdForFcm,
            lang.adminLangIdForFcm ?? "",
            false,
          );
          break;
        }
      }
    }

    try {
      final String response = await rootBundle.loadString(
        Constant.getAssetsPath(4, "en"),
      );
      setLocalLanguage(await json.decode(response));
    } catch (_) {}

    languageState = LanguageState.loaded;
    notifyListeners();
  }

  Future getLanguageDataProvider({
    required Map<String, dynamic> params,
    required BuildContext context,
    bool forceRefresh = false,
  }) async {
    final String langId = params[ApiAndParams.id]?.toString() ??
        Constant.session.getData(SessionManager.keySelectedLanguageId);

    // 1. Check in-memory cache if not force-refreshing
    if (!forceRefresh && langId.isNotEmpty && _cachedLanguageData.containsKey(langId)) {
      await _applyLanguageData(_cachedLanguageData[langId]!, context);
      return true;
    }

    // 2. Check persistent storage (SharedPreferences) if not force-refreshing
    if (!forceRefresh && langId.isNotEmpty) {
      final String cachedJsonStr = Constant.session.getData(
        "${SessionManager.keyCachedLanguageJsonPrefix}$langId",
      );
      if (cachedJsonStr.isNotEmpty) {
        try {
          final cachedData = LanguageJsonData.fromJson(json.decode(cachedJsonStr));
          if (cachedData.data?.jsonData != null && cachedData.data!.jsonData!.isNotEmpty) {
            _cachedLanguageData[langId] = cachedData;
            await _applyLanguageData(cachedData, context);
            return true;
          }
        } catch (e) {
          debugPrint("Failed to parse cached language data for $langId: $e");
        }
      }
    }

    languageState = LanguageState.updating;
    notifyListeners();

    try {
      Map<String, dynamic> getData = (await getSystemLanguageApi(
        context: context,
        params: params,
      ));

      if (getData[ApiAndParams.status].toString() == "1") {
        final parsedData = LanguageJsonData.fromJson(getData);
        final resolvedLangId = parsedData.data?.id?.toString() ?? langId;

        if (resolvedLangId.isNotEmpty) {
          _cachedLanguageData[resolvedLangId] = parsedData;
          Constant.session.setData(
            "${SessionManager.keyCachedLanguageJsonPrefix}$resolvedLangId",
            json.encode(getData),
            false,
          );
        }

        await _applyLanguageData(parsedData, context);
        return true;
      } else {
        message = Constant.somethingWentWrong;
        languageState = LanguageState.error;
        notifyListeners();
      }
    } catch (e) {
      debugPrint("API Error in getLanguageDataProvider: $e");
      message = e.toString();

      // Check cached data fallback
      if (langId.isNotEmpty) {
        final String cachedJsonStr = Constant.session.getData(
          "${SessionManager.keyCachedLanguageJsonPrefix}$langId",
        );
        if (cachedJsonStr.isNotEmpty) {
          try {
            final cachedData = LanguageJsonData.fromJson(json.decode(cachedJsonStr));
            _cachedLanguageData[langId] = cachedData;
            await _applyLanguageData(cachedData, context);
            return true;
          } catch (_) {}
        }
      }

      // Load local offline language as fallback when API fails
      try {
        debugPrint("Loading local language file from assets/en.json");
        final String response = await rootBundle.loadString(
          Constant.getAssetsPath(4, "en"),
        );
        currentLanguage = await json.decode(response);
        currentLocalOfflineLanguage = await json.decode(response);

        debugPrint(
          "Local language loaded successfully. Keys count: ${currentLanguage.length}",
        );

        // Set default language session data
        Constant.session.setData(
          SessionManager.keySelectedLanguageId,
          "1",
          false,
        );
        Constant.session.setData(
          SessionManager.keySelectedLanguageCode,
          "en",
          false,
        );

        languageState = LanguageState.loaded;
        message = "";
        debugPrint("LanguageProvider state set to LOADED (offline mode)");
      } catch (localError) {
        debugPrint("Failed to load local language file: $localError");
        languageState = LanguageState.error;
      }

      notifyListeners();
    }
  }

  Future getAvailableLanguageList({
    required Map<String, dynamic> params,
    required BuildContext context,
    bool forceRefresh = false,
  }) async {
    // 1. If in-memory languages already available and not force-refreshing, skip API
    if (!forceRefresh && languages.isNotEmpty) {
      languageState = LanguageState.loaded;
      return true;
    }

    // 2. Check persistent storage if not force-refreshing
    if (!forceRefresh) {
      final String cachedLanguagesStr = Constant.session.getData(
        SessionManager.keyCachedAvailableLanguages,
      );
      if (cachedLanguagesStr.isNotEmpty) {
        try {
          final cachedList = LanguageList.fromJson(json.decode(cachedLanguagesStr));
          if (cachedList.data != null && cachedList.data!.isNotEmpty) {
            languageList = cachedList;
            languages = cachedList.data ?? [];
            _updateFcmLanguageId();
            languageState = LanguageState.loaded;
            notifyListeners();
            return true;
          }
        } catch (e) {
          debugPrint("Failed to parse cached available languages: $e");
        }
      }
    }

    languageState = LanguageState.loading;
    notifyListeners();

    try {
      Map<String, dynamic> getData = (await getAvailableLanguagesApi(
        context: context,
        params: params,
      ));

      if (getData[ApiAndParams.status].toString() == "1") {
        languageList = LanguageList.fromJson(getData);
        languages = languageList?.data ?? [];

        // Save available languages list in persistent storage
        Constant.session.setData(
          SessionManager.keyCachedAvailableLanguages,
          json.encode(getData),
          false,
        );

        _updateFcmLanguageId();

        languageState = LanguageState.loaded;
        notifyListeners();
        return true;
      } else {
        message = Constant.somethingWentWrong;
        languageState = LanguageState.error;
        notifyListeners();
      }
    } catch (e) {
      debugPrint("API Error in getAvailableLanguageList: $e");
      message = e.toString();

      // Check cached available languages fallback
      final String cachedLanguagesStr = Constant.session.getData(
        SessionManager.keyCachedAvailableLanguages,
      );
      if (cachedLanguagesStr.isNotEmpty) {
        try {
          final cachedList = LanguageList.fromJson(json.decode(cachedLanguagesStr));
          if (cachedList.data != null && cachedList.data!.isNotEmpty) {
            languageList = cachedList;
            languages = cachedList.data ?? [];
            languageState = LanguageState.loaded;
            message = "";
            notifyListeners();
            return true;
          }
        } catch (_) {}
      }

      // Default English fallback
      try {
        debugPrint("Creating default English language entry");
        languages = [
          LanguageListData(
            id: "1",
            name: "English",
            code: "en",
            isDefault: "1",
          ),
        ];
        languageState = LanguageState.loaded;
        message = "";
        debugPrint("Default language list created. State set to LOADED");
      } catch (localError) {
        debugPrint("Failed to create default language list: $localError");
        languageState = LanguageState.error;
      }

      notifyListeners();
    }
  }

  void _updateFcmLanguageId() {
    final selectedId = Constant.session.getData(
      SessionManager.keySelectedLanguageId,
    );
    for (var lang in languages) {
      final isMatch = selectedId.isNotEmpty
          ? lang.id.toString() == selectedId
          : lang.isDefault == "1";
      if (isMatch) {
        final fcmId = lang.adminLangIdForFcm ?? "";
        if (fcmId.isNotEmpty && fcmId != "null") {
          Constant.session.setData(
            SessionManager.keyAdminLangIdForFcm,
            fcmId,
            false,
          );
        }
        break;
      }
    }
  }

  /// Clears in-memory and persistent language caches.
  void clearLanguageCache() {
    _cachedLanguageData.clear();
    Constant.session.setData(SessionManager.keyCachedAvailableLanguages, "", false);
  }

  setLocalLanguage(Map<dynamic, dynamic> currentLocalLanguage) {
    currentLocalOfflineLanguage = currentLocalLanguage;
    notifyListeners();
  }

  setSelectedLanguage(String index) {
    selectedLanguage = index;
    notifyListeners();
  }
}
