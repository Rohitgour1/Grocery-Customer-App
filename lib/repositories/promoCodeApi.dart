import 'package:project/helper/utils/generalImports.dart';

Future<Map<String, dynamic>> getPromoCodeApi({
  required BuildContext context,
  required Map<String, dynamic> params,
}) async {
  try {
    var response = await sendApiRequest(
      apiName: ApiAndParams.apiPromoCode,
      params: params,
      isPost: false,
      context: context,
    );

    return json.decode(response);
  } catch (e) {
    rethrow;
  }
}

Future<Map<String, dynamic>> validatePromoCodeApi({
  required BuildContext context,
  required Map<String, dynamic> params,
}) async {
  try {
    var response = await sendApiRequest(
      apiName: ApiAndParams.apiPromoCodeValidate,
      params: params,
      isPost: true,
      context: context,
    );

    return json.decode(response);
  } catch (e) {
    rethrow;
  }
}
