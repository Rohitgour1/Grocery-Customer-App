import 'package:project/helper/utils/generalImports.dart';

Future getProductRequestList({
  required BuildContext context,
  required Map<String, String> params,
}) async {
  try {
    var response = await sendApiRequest(
      apiName: ApiAndParams.apiUserProductRequestsList,
      params: params,
      isPost: false,
      context: context,
    );

    // `sendApiRequest` answers every non-200 with null, and this endpoint needs
    // a token — opened logged out it 401s, which also fires the silent logout.
    // Decoding null threw `type 'Null' is not a subtype of type 'String'`,
    // reported to Crashlytics and surfaced as an error screen instead of the
    // empty state. A status "0" body reads as "nothing to show", matching what
    // `notificationSettingsApi` already does with the same null.
    if (response == null || (response is String && response.trim().isEmpty)) {
      return {ApiAndParams.status: "0", ApiAndParams.message: ""};
    }
    return json.decode(response);
  } catch (e) {
    rethrow;
  }
}

Future<Map<String, dynamic>> addProductRequestApi({
  required BuildContext context,
  required Map<String, String> params,
  required List<String> fileParamsNames,
  required List<String> fileParamsFilesPath,
}) async {
  try {
    var response = await sendApiMultiPartRequest(
      apiName: ApiAndParams.apiUserProductRequestAdd,
      params: params,
      fileParamsNames: fileParamsNames,
      fileParamsFilesPath: fileParamsFilesPath,
      context: context,
    );
    return json.decode(response);
  } catch (e) {
    rethrow;
  }
}
