import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:project/helper/utils/apiAndParams.dart';
import 'package:project/helper/utils/constant.dart';
import 'package:project/models/addon.dart';
import 'package:project/repositories/productApi.dart';
enum ProductAddonGroupsStatus { initial, loading, loaded, failed }
class ProductAddonGroupsState {
  final ProductAddonGroupsStatus status;
  final List<AddonGroup> groups;
  const ProductAddonGroupsState({
    this.status = ProductAddonGroupsStatus.initial,
    this.groups = const <AddonGroup>[],
  });
  bool get hasGroups => groups.isNotEmpty;
  String get signature => groups.map((AddonGroup g) => g.id).join(",");
}
class ProductAddonGroupsCubit extends Cubit<ProductAddonGroupsState> {
  ProductAddonGroupsCubit() : super(const ProductAddonGroupsState());
  static final Map<String, List<AddonGroup>> _cache =
      <String, List<AddonGroup>>{};
  static List<AddonGroup>? cachedGroups(String productId) => _cache[productId];
  static void remember(String productId, List<AddonGroup> groups) {
    _cache[productId] = groups;
  }
  static void clearCache() => _cache.clear();
  void _emit(ProductAddonGroupsState next) {
    if (isClosed) return;
    emit(next);
  }
  Future<void> load({required String productId}) async {
    final List<AddonGroup>? known = _cache[productId];
    if (known != null) {
      _emit(
        ProductAddonGroupsState(
          status: ProductAddonGroupsStatus.loaded,
          groups: known,
        ),
      );
      return;
    }
    _emit(
      const ProductAddonGroupsState(status: ProductAddonGroupsStatus.loading),
    );
    try {
      final Map<String, dynamic> params =
          await Constant.getProductsDefaultParams();
      params[ApiAndParams.id] = productId;
      final Map<String, dynamic> data = await getProductDetailApi(
        params: params,
      );
      if (data[ApiAndParams.status].toString() != "1") {
        _emit(
          const ProductAddonGroupsState(
            status: ProductAddonGroupsStatus.failed,
          ),
        );
        return;
      }
      final dynamic product = data[ApiAndParams.data];
      final List<AddonGroup> groups = product is Map<String, dynamic>
          ? parseAddonGroupList(product['addon_groups'])
          : const <AddonGroup>[];
      remember(productId, groups);
      _emit(
        ProductAddonGroupsState(
          status: ProductAddonGroupsStatus.loaded,
          groups: groups,
        ),
      );
    } catch (_) {
      _emit(
        const ProductAddonGroupsState(status: ProductAddonGroupsStatus.failed),
      );
    }
  }
}