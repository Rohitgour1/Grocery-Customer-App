import 'package:project/helper/utils/generalImports.dart';

enum ModuleState { initial, loading, loaded, error }

class ModuleProvider extends ChangeNotifier {
  ModuleState moduleState = ModuleState.initial;
  String message = "";
  List<ModuleModel> modules = [];

  /// Active module id used for the X-Module-Id header (mirrors session value).
  String get activeModuleId => Constant.session.getModuleId();

  ModuleModel? get activeModule {
    for (final m in modules) {
      if (m.id.toString() == activeModuleId) return m;
    }
    return modules.isNotEmpty ? modules.first : null;
  }

  Future<void> getModulesProvider(BuildContext context) async {
    moduleState = ModuleState.loading;
    notifyListeners();
    try {
      Map<String, dynamic> response = await getModules(context: context);

      if (response[ApiAndParams.status].toString() == "1") {
        final parsed = ModulesResponse.fromJson(response);

        // only active modules, ordered by sort then id
        modules = parsed.data.where((m) => m.isActive).toList()
          ..sort((a, b) {
            final bySort = a.sort.compareTo(b.sort);
            return bySort != 0 ? bySort : a.id.compareTo(b.id);
          });

        // if stored active id is no longer valid, fall back to first module
        if (modules.isNotEmpty &&
            !modules.any((m) => m.id.toString() == activeModuleId)) {
          final String fallbackId = modules.first.id.toString();
          Constant.session.setModuleId(fallbackId, isRefresh: false);
          // Brand colour is per module, so a corrected id has to reach the
          // palette as well — otherwise the app fetches one module's catalogue
          // while painting another's brand.
          if (context.mounted) {
            context.read<ThemePaletteCubit>().setActiveModule(fallbackId);
          }
        }

        moduleState = ModuleState.loaded;
        notifyListeners();
      } else {
        message =
            response[ApiAndParams.message]?.toString() ??
            Constant.somethingWentWrong;
        moduleState = ModuleState.error;
        notifyListeners();
      }
    } catch (e) {
      debugPrint("API Error in getModulesProvider: $e");
      message = e.toString();
      moduleState = ModuleState.error;
      notifyListeners();
    }
  }

  /// Switch active module. Returns true if it actually changed (caller should
  /// then call [refreshForActiveModule]).
  bool switchModule(String moduleId) {
    if (int.tryParse(moduleId) == null || moduleId == activeModuleId) {
      return false;
    }
    // Cold-start notifications can arrive before modules load: trust the id;
    // getModulesProvider falls back if that module is inactive.
    if (modules.isNotEmpty &&
        !modules.any((m) => m.id.toString() == moduleId)) {
      return false;
    }
    Constant.session.setModuleId(moduleId, isRefresh: false);
    notifyListeners();
    return true;
  }

  Future<void> refreshForActiveModule(BuildContext context) async {
    // Repaint first so the 300ms theme crossfade runs alongside the refetch.
    context.read<ThemePaletteCubit>().setActiveModule(activeModuleId);

    // Cart is per module: drop the old one before new screens can show it.
    final CartListProvider cartListProvider = context.read<CartListProvider>();
    final CartProvider cartProvider = context.read<CartProvider>();
    cartListProvider.cartList.clear();
    cartProvider.resetCartList();
    context.read<PrescriptionProvider>().clear();

    final Map<String, String> params =
        await Constant.getProductsDefaultParams();
    if (!context.mounted) return;
    await context.read<HomeScreenProvider>().getHomeScreenApiProvider(
      context: context,
      params: params,
    );
    if (!context.mounted) return;

    if (Constant.session.isUserLoggedIn()) {
      await cartProvider.getCartListProvider(context: context);
      if (!context.mounted) return;
      await cartListProvider.getAllCartItems(context: context);
    } else {
      cartListProvider.setGuestCartItems();
      if (cartListProvider.cartList.isNotEmpty) {
        await cartProvider.getGuestCartListProvider(context: context);
      }
    }
  }
}
