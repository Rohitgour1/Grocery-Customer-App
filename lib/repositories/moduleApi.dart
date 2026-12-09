import 'package:project/helper/utils/generalImports.dart';

Future getModules({required BuildContext context}) async {
  try {
    var response = await sendApiRequest(
      apiName: ApiAndParams.apiModules,
      params: {},
      isPost: false,
      context: context,
    );
    return json.decode(response);
  } catch (e) {
    rethrow;
  }
}
