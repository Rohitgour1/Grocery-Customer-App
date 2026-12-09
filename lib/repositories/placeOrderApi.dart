import 'package:project/helper/utils/generalImports.dart';

/// Places an order.
///
/// Prescriptions are sent as groups: the text keys
/// `prescriptions[i][product_variant_ids]` live in [params], and each group's
/// image files are passed as parallel [prescriptionFileFieldNames]
/// (e.g. `prescriptions[i][images][]`) + [prescriptionFilePaths]. When any file
/// is present a multipart request is used; otherwise a plain POST.
Future<Map<String, dynamic>> getPlaceOrderApi({
  required BuildContext context,
  required Map<String, dynamic> params,
  List<String> prescriptionFileFieldNames = const [],
  List<String> prescriptionFilePaths = const [],
}) async {
  try {
    if (prescriptionFilePaths.isNotEmpty) {
      Map<String, String> textParams = params.map(
        (key, value) => MapEntry(key, value.toString()),
      );

      var response = await sendApiMultiPartRequest(
        apiName: ApiAndParams.apiPlaceOrder,
        params: textParams,
        fileParamsNames: prescriptionFileFieldNames,
        fileParamsFilesPath: prescriptionFilePaths,
        context: context,
      );
      return json.decode(response);
    }

    var response = await sendApiRequest(
      apiName: ApiAndParams.apiPlaceOrder,
      params: params,
      isPost: true,
      context: context,
    );
    return json.decode(response);
  } catch (e) {
    rethrow;
  }
}
