import 'package:project/helper/utils/generalImports.dart';

Future<Map<String, dynamic>> getUpdateProfileApi({
  required String apiName,
  required Map<String, String> params,
  required List<String> fileParamsNames,
  required List<String> fileParamsFilesPath,
  required BuildContext context,
}) async {
  try {
    // Build the curl representation
    String token = Constant.session.getData(SessionManager.keyToken);
    String mainUrl = apiName.contains("http")
        ? apiName
        : "${Constant.baseUrl}$apiName";

    StringBuffer curl = StringBuffer();
    curl.write("curl -X POST '$mainUrl' \\\n");
    curl.write("  -H 'Accept: application/json' \\\n");
    curl.write("  -H 'x-access-key: 903361' \\\n");
    curl.write("  -H 'Authorization: Bearer $token' \\\n");
    curl.write("  -H 'X-Module-Id: ${Constant.session.getModuleId()}'");

    params.forEach((key, value) {
      curl.write(" \\\n  -F '$key=$value'");
    });

    for (int i = 0; i < fileParamsNames.length; i++) {
      curl.write(
        " \\\n  -F '${fileParamsNames[i]}=@${fileParamsFilesPath[i]}'",
      );
    }

    debugPrint("edit_profile request curl:\n${curl.toString()}");

    var response = await sendApiMultiPartRequest(
      apiName: apiName,
      params: params,
      fileParamsNames: fileParamsNames,
      fileParamsFilesPath: fileParamsFilesPath,
      context: context,
    );

    debugPrint("edit_profile response body: $response");

    return json.decode(response);
  } catch (e) {
    rethrow;
  }
}
