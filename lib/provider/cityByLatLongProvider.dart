import 'package:project/helper/utils/generalImports.dart';

export 'package:geocoding/geocoding.dart';

enum CityByLatLongState { initial, loading, loaded, error }

class CityByLatLongProvider extends ChangeNotifier {
  CityByLatLongState cityByLatLongState = CityByLatLongState.initial;
  String message = '';
  late Map<String, dynamic> cityByLatLong;
  String address = "";
  late List<Placemark> addresses;
  bool isDeliverable = false;

  getCityByLatLongApiProvider({
    required Map<String, dynamic> params,
    required BuildContext context,
  }) async {
    cityByLatLongState = CityByLatLongState.loading;
    message = '';
    notifyListeners();

    try {
      cityByLatLong = await getCityByLatLongApi(
        context: context,
        params: params,
      );

      if (cityByLatLong[ApiAndParams.status].toString() == "1") {
        Constant.session.setData(
          SessionManager.keyLatitude,
          params[ApiAndParams.latitude],
          false,
        );
        Constant.session.setData(
          SessionManager.keyLongitude,
          params[ApiAndParams.longitude],
          false,
        );

        cityByLatLongState = CityByLatLongState.loaded;
        notifyListeners();
        isDeliverable = true;
      } else {
        // The server's own wording — "We doesn't delivery at selected city" —
        // which the screen prefers over its generic label. Without this the
        // reason for a blocked Confirm button was thrown away.
        message = cityByLatLong[ApiAndParams.message]?.toString() ?? '';
        cityByLatLongState = CityByLatLongState.error;
        notifyListeners();
        isDeliverable = false;
      }
    } catch (e) {
      // Only the app's own thrown strings (the no-internet marker) are fit to
      // read. Anything else is a parse or transport failure, and putting its
      // toString on screen is how "NoSuchMethodError: ..." reached the user.
      message = e is String
          ? e
          : getTranslatedValue(context, somethingWentWrongDescriptionLabel);
      cityByLatLongState = CityByLatLongState.error;
      showMessage(context, message, MessageType.warning);
      notifyListeners();
      isDeliverable = false;
    }
  }
}
