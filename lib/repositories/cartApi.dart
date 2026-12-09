import 'package:project/helper/utils/generalImports.dart';

Future<Map<String, dynamic>> getCartListApi({
  required BuildContext context,
  required Map<String, dynamic> params,
}) async {
  try {
    var response = await sendApiRequest(
      apiName: ApiAndParams.apiCart,
      params: params,
      isPost: false,
      context: context,
    );
    return json.decode(response);
  } catch (e) {
    rethrow;
  }
}

Future<Map<String, dynamic>> getGuestCartListApi({
  required BuildContext context,
  required Map<String, dynamic> params,
}) async {
  try {
    var response = await sendApiRequest(
      apiName: ApiAndParams.apiGuestCart,
      params: params,
      isPost: false,
      context: context,
    );
    return json.decode(response);
  } catch (e) {
    rethrow;
  }
}

Future<Map<String, dynamic>> addItemToCartApi({
  required BuildContext context,
  required Map<String, dynamic> params,
}) async {
  try {
    var response = await sendApiRequest(
      apiName: ApiAndParams.apiCartAdd,
      params: params,
      isPost: true,
      context: context,
    );
    return json.decode(response);
  } catch (e) {
    rethrow;
  }
}

Future<Map<String, dynamic>> addGuestCartBulkToCartWhileLogin({
  required BuildContext context,
  required Map<String, dynamic> params,
}) async {
  try {
    var response = await sendApiRequest(
      apiName: ApiAndParams.apiGuestCartBulkAddToCartWhileLogin,
      params: params,
      isPost: true,
      context: context,
    );
    return json.decode(response);
  } catch (e) {
    rethrow;
  }
}

/// Moves the guest cart into the account after login. Bulk add has no add-on
/// field, so lines with add-ons go through cart/add one at a time.
Future<void> mergeGuestCartIntoAccount(BuildContext context) async {
  final List<CartList> lines = List.of(
    context.read<CartListProvider>().cartList,
  );
  final List<CartList> plain = lines
      .where((CartList line) => line.selectedAddons.isEmpty)
      .toList();

  if (plain.isNotEmpty) {
    await addGuestCartBulkToCartWhileLogin(
      context: context,
      params: Constant.setGuestCartParams(cartList: plain),
    );
  }

  for (final CartList line in lines) {
    if (line.selectedAddons.isEmpty) continue;
    if (!context.mounted) return;
    await addItemToCartApi(
      context: context,
      params: {
        ApiAndParams.productId: line.productId,
        ApiAndParams.productVariantId: line.productVariantId,
        ApiAndParams.qty: line.qty,
        for (int i = 0; i < line.selectedAddons.length; i++)
          "${ApiAndParams.selectedAddonIds}[$i]": line.selectedAddons[i].id,
      },
    );
  }
}

Future<Map<String, dynamic>> removeItemFromCartApi({
  required BuildContext context,
  required Map<String, dynamic> params,
}) async {
  try {
    var response = await sendApiRequest(
      apiName: ApiAndParams.apiCartRemove,
      params: params,
      isPost: true,
      context: context,
    );

    return json.decode(response);
  } catch (e) {
    rethrow;
  }
}
