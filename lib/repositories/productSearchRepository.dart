import 'package:dio/dio.dart';
import 'package:project/helper/utils/generalImports.dart';
import 'package:project/repositories/apiClient.dart';

/// `POST products` for the search screen, over Dio.
///
/// The rest of the app reaches the same endpoint through `getProductListApi`
/// and `sendApiRequest`. Search does not, for one reason: it fires a request
/// per typing pause, and `http` gives no way to abandon the ones the user has
/// already typed past. Every call here takes a [CancelToken].
///
/// First feature on [ApiClient]; the migration note lives there.
class ProductSearchRepository {
  const ProductSearchRepository();

  /// Products matching [query].
  ///
  /// [limit] is the caller's, not a constant, because the same endpoint serves
  /// two jobs: five rows under the suggestion list, and a full page in the
  /// results grid.
  ///
  /// Sort and filters are read from [Constant] the way every other product list
  /// in the app reads them — `Constant.selectedSortIndex`, plus whatever
  /// `setFilterParams` finds in the filter sheet's static selections.
  ///
  /// Throws [ApiException] on failure, or rethrows the [DioException] when
  /// [cancelToken] was cancelled.
  Future<ProductList> search({
    required String query,
    required int offset,
    required int limit,
    CancelToken? cancelToken,
    bool applyFilters = true,
  }) async {
    Map<String, String> params = await Constant.getProductsDefaultParams();
    params[ApiAndParams.search] = query.trim();
    params[ApiAndParams.sort] =
        ApiAndParams.productListSortTypes[Constant.selectedSortIndex];
    if (applyFilters) params = await setFilterParams(params);
    params[ApiAndParams.limit] = limit.toString();
    params[ApiAndParams.offset] = offset.toString();

    final Map<String, dynamic> response = await const ApiClient().request(
      apiName: ApiAndParams.apiProducts,
      params: params,
      isPost: true,
      cancelToken: cancelToken,
    );

    // "no products found" is a `status: 0` envelope, not an error. Callers read
    // emptiness off `total`, so hand back an empty list rather than throwing.
    if (response[ApiAndParams.status].toString() != "1") {
      return ProductList(
        status: "0",
        message: response[ApiAndParams.message]?.toString() ?? "",
        total: "0",
        totalMinPrice: "0",
        totalMaxPrice: "0",
        brands: const <Brands>[],
        sizes: const <Sizes>[],
        data: const <ProductListItem>[],
      );
    }

    return ProductList.fromJson(response);
  }
}
