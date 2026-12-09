import 'package:geolocator/geolocator.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:project/helper/utils/generalImports.dart';
import 'package:project/models/PlaceDetailsModel.dart';
import 'package:project/models/placeSuggestionsModel.dart';

import 'package:sign_in_with_apple/sign_in_with_apple.dart';

enum MessageType { success, error, warning }

Map<MessageType, Color> messageColors = {
  MessageType.success: Colors.green,
  MessageType.error: KigenColors.light().semantic.statusErrorDefault,
  MessageType.warning: Colors.orange,
};

Map<MessageType, Widget> messageIcon = {
  MessageType.success: defaultImg(
    image: AppAssets.icDoneIcon,
    iconColor: Colors.green,
  ),
  MessageType.error: defaultImg(
    image: AppAssets.icErrorIcon,
    iconColor: KigenColors.light().semantic.statusErrorDefault,
  ),
  MessageType.warning: defaultImg(
    image: AppAssets.icWarningIcon,
    iconColor: Colors.orange,
  ),
};

Future<bool> checkInternetConnection() async {
  bool check = false;

  var connectivityResult = await (Connectivity().checkConnectivity());

  if (connectivityResult[0] == ConnectivityResult.mobile ||
      connectivityResult[0] == ConnectivityResult.wifi ||
      connectivityResult[0] == ConnectivityResult.ethernet) {
    check = true;
  }
  return check;
}

showMessage(BuildContext context, String msg, MessageType type) async {
  // Caller may await past a screen change (e.g. removing the last cart item
  // unmounts the button). Bail if the context is dead — FocusScope/Overlay
  // lookups on a deactivated element throw.
  if (!context.mounted) return;
  msg = _safeUserText(context, msg);
  FocusScope.of(context).unfocus(); // Unfocused any focused text field
  SystemChannels.textInput.invokeMethod('TextInput.hide'); // Close the keyboard

  OverlayState? overlayState = Overlay.of(context);
  OverlayEntry overlayEntry;
  overlayEntry = OverlayEntry(
    builder: (context) {
      return Positioned(
        left: 5,
        right: 5,
        bottom: 15,
        child: MessageContainer(context: context, text: msg, type: type),
      );
    },
  );
  overlayState.insert(overlayEntry);
  await Future.delayed(Duration(milliseconds: Constant.messageDisplayDuration));

  overlayEntry.remove();
}

/// Text safe to show for [error]: backend copy passes, Dart internals do not.
String userMessageFor(BuildContext context, Object error) {
  if (kDebugMode) debugPrint("userMessageFor: $error");
  final BuildContext? active = context.mounted
      ? context
      : navigatorKey.currentContext;
  if (active == null) return "";
  if (error is String) return _safeUserText(active, error);
  return getTranslatedValue(active, errorLabelFor(error));
}

String _safeUserText(BuildContext context, String text) {
  final String? label = replacementLabelFor(text);
  if (label != null) {
    if (kDebugMode) debugPrint("Hidden from user: $text");
    return getTranslatedValue(context, label);
  }
  final String cleaned = cleanErrorText(text);
  if (!looksLikeLabelKey(cleaned)) return cleaned;
  final String translated = getTranslatedValue(context, cleaned);
  return translated == cleaned
      ? getTranslatedValue(context, somethingWentWrongLabel)
      : translated;
}

String setFirstLetterUppercase(String value) {
  if (value.isNotEmpty) value = value.replaceAll("_", ' ');
  return value.toTitleCase();
}

// Debug-only helper: builds an equivalent curl command for an http request so
// any API call can be copied from the console and reproduced (same idea as a
// Dio curl-logger interceptor, but works with the `http` package which has no
// interceptor system). Files are shown as @path, not binary.
String buildCurlCommand({
  required String method,
  required String url,
  required Map<String, String> headers,
  Map<String, dynamic>? formFields,
  bool isMultipart = false,
  List<String>? fileParamsNames,
  List<String>? fileParamsFilesPath,
}) {
  final StringBuffer curl = StringBuffer(
    "curl --location --request $method '$url'",
  );
  headers.forEach((k, v) {
    curl.write(" \\\n--header '$k: $v'");
  });
  if (isMultipart) {
    curl.write(" \\\n--header 'content-type: multipart/form-data'");
    formFields?.forEach((k, v) {
      curl.write(" \\\n--form '$k=$v'");
    });
    if (fileParamsNames != null && fileParamsFilesPath != null) {
      for (int i = 0; i < fileParamsNames.length; i++) {
        curl.write(
          " \\\n--form '${fileParamsNames[i]}=@${fileParamsFilesPath[i]}'",
        );
      }
    }
  } else if (formFields != null && formFields.isNotEmpty) {
    // http.post with a Map body sends application/x-www-form-urlencoded
    formFields.forEach((k, v) {
      curl.write(" \\\n--data-urlencode '$k=$v'");
    });
  }
  return curl.toString();
}

Future sendApiRequest({
  required String apiName,
  required Map<String, dynamic> params,
  required bool isPost,
  // Unused: headers come from the session and the 401 path reaches for
  // `navigatorKey.currentContext` below, not this. Optional so a repository
  // called from a cubit does not have to invent a BuildContext to satisfy it;
  // the 38 repositories that still pass one keep compiling.
  BuildContext? context,
  bool? isRequestedForInvoice,
}) async {
  try {
    String token = Constant.session.getData(SessionManager.keyToken);
    String languageCode = Constant.session.getData(
      SessionManager.keySelectedLanguageCode,
    );

    Map<String, String> headersData = {"accept": "application/json"};

    if (token.trim().isNotEmpty) {
      headersData["Authorization"] = "Bearer $token";
    }

    headersData["x-access-key"] = "903361";

    // active multi-module id (1=grocery, 2=pharmacy ...) so backend scopes data.
    // Settings is module-agnostic, so it must NOT carry the module header.
    if (apiName != ApiAndParams.apiAppSettings) {
      headersData["X-Module-Id"] = Constant.session.getModuleId();
    }

    if (languageCode.trim().isNotEmpty) {
      headersData["Content-Language"] = languageCode;
    }

    // Remove email if type is phone and email is empty
    if (params["type"] == "phone" &&
        (params["email"] == null || params["email"] == "")) {
      params.remove("email");
    }

    String mainUrl = apiName.contains("http")
        ? apiName
        : "${Constant.baseUrl}$apiName";

    http.Response response;
    if (isPost) {
      response = await http.post(
        Uri.parse(mainUrl),
        body: params.isNotEmpty ? params : null,
        headers: headersData,
      );
    } else {
      mainUrl = await Constant.getGetMethodUrlWithParams(
        apiName.contains("http") ? apiName : "${Constant.baseUrl}$apiName",
        params,
      );

      response = await http.get(Uri.parse(mainUrl), headers: headersData);
    }

    if (kDebugMode) {
      debugPrint(
        "API IS ${"$mainUrl,{$params}, ${(isRequestedForInvoice == true) ? "" : response.body}"}",
      );
      debugPrint(
        "===== $apiName CURL =====\n${buildCurlCommand(method: isPost ? "POST" : "GET", url: mainUrl, headers: headersData, formFields: isPost ? params : null)}",
        wrapWidth: 1024,
      );
    }

    if (response.statusCode == 200) {
      if (isRequestedForInvoice == true) {
      } else {
        if (response.body == "null") {
          return null;
        }
      }

      if (isRequestedForInvoice == true) {
        if (kDebugMode) {
          debugPrint("PDF size: ${response.bodyBytes.length}");
        }
        return response.bodyBytes;
      } else {
        return response.body;
      }

      // return isRequestedForInvoice == true ? response.bodyBytes : response.body;
    } else {
      if (response.statusCode == 401) {
        Constant.handle401Logout(navigatorKey.currentContext!);
      }
      if (kDebugMode) {
        debugPrint(
          "ERROR IS ${"$mainUrl,{$params},Status Code - ${response.statusCode}, ${(isRequestedForInvoice == true) ? "" : response.body}"}",
        );
        /* showMessage(
          context,
          "$mainUrl,{$params},Status Code - ${response.statusCode}",
          MessageType.warning,
        ); */
      }
      return null;
    }
  } on SocketException {
    throw Constant.noInternetConnection;
  } catch (c) {
    // Debug-only toast, and the sole use of `context` here — a caller that has
    // none (a repository behind a cubit) just loses the toast, not the throw.
    if (kDebugMode && context != null) {
      showMessage(context, c.toString(), MessageType.warning);
    }
    throw Constant.somethingWentWrong;
  }
}

Future sendApiMultiPartRequest({
  required String apiName,
  required Map<String, String> params,
  required List<String> fileParamsNames,
  required List<String> fileParamsFilesPath,
  required BuildContext context,
}) async {
  try {
    Map<String, String> headersData = {};

    String token = Constant.session.getData(SessionManager.keyToken);
    String languageCode = Constant.session.getData(
      SessionManager.keySelectedLanguageCode,
    );

    String mainUrl = apiName.contains("http")
        ? apiName
        : "${Constant.baseUrl}$apiName";

    headersData["Authorization"] = "Bearer $token";
    headersData["x-access-key"] = "903361";

    // active multi-module id (1=grocery, 2=pharmacy ...) so backend scopes data
    headersData["X-Module-Id"] = Constant.session.getModuleId();

    if (languageCode.trim().isNotEmpty) {
      headersData["Content-Language"] = languageCode;
    }
    var request = http.MultipartRequest('POST', Uri.parse(mainUrl));

    request.fields.addAll(params);

    if (fileParamsNames.isNotEmpty) {
      for (int i = 0; i <= (fileParamsNames.length - 1); i++) {
        request.files.add(
          await http.MultipartFile.fromPath(
            fileParamsNames[i].toString(),
            fileParamsFilesPath[i].toString(),
          ),
        );
      }
    }
    request.headers.addAll(headersData);

    // Debug-only: print an equivalent curl (files shown as @path, not binary)
    // so the multipart request (e.g. place_order prescription upload) can be
    // reproduced/copied from the console.
    if (kDebugMode) {
      debugPrint(
        "===== $apiName CURL =====\n${buildCurlCommand(method: "POST", url: mainUrl, headers: headersData, formFields: params, isMultipart: true, fileParamsNames: fileParamsNames, fileParamsFilesPath: fileParamsFilesPath)}",
        wrapWidth: 1024,
      );
    }

    http.StreamedResponse response = await request.send();

    var data = await response.stream.bytesToString();
    return data;
  } on SocketException {
    throw Constant.noInternetConnection;
  } catch (c) {
    if (kDebugMode) {
      showMessage(context, c.toString(), MessageType.warning);
    }
    throw Constant.somethingWentWrong;
  }
}

/* String? emailValidation(String value) {
  RegExp regex = RegExp(
      r'^(([^<>()[\]\\.,;:\s@"]+(\.[^<>()[\]\\.,;:\s@"]+)*)|(".+"))@((\[[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\])|(([a-zA-Z\-0-9]+\.)+[a-zA-Z]{2,}))$');
  if (value.trim().isEmpty || !regex.hasMatch(value)) {
    return "";
  } else {
    return null;
  }
} */
String? emailValidation(String value) {
  /* String pattern = r"^[a-zA-Z0-9.!#$%&'*+/=?^_`{|}~-]+@[a-zA-Z0-9](?:[a-zA-Z0-9-]"
      r"{0,253}[a-zA-Z0-9])?(?:\.[a-zA-Z0-9](?:[a-zA-Z0-9-]"
      r"{0,253}[a-zA-Z0-9])?)*$"; */
  String pattern =
      r"^[a-zA-Z0-9.a-zA-Z0-9.!#$%&'*+-/=?^_`{|}~]+@[a-zA-Z0-9]+\.[a-zA-Z]+";
  RegExp regex = RegExp(pattern);
  if (value.isEmpty || !regex.hasMatch(value))
    return 'Enter a valid email address';
  else
    return null;
}

String? optionalEmailValidation(String value) {
  if (value.trim().isEmpty) {
    return null;
  }
  return emailValidation(value.trim());
}

emptyValidation(String val) {
  if (val.trim().isEmpty) {
    return "";
  }
  return null;
}

String? validateConfirmPassword(String? value, String password) {
  if (value == null || value.isEmpty) {
    return enterValidConfirmPasswordLabel;
  }
  if (value != password) {
    return passwordConfirmMismatchLabel;
  }
  return null;
}

amountValidation(String val) {
  if (val.trim().isEmpty) {
    return "";
  } else if (val.trim().isNotEmpty) {
    return (val.toDouble > 0 == true) ? null : "";
  } else {
    return null;
  }
}

optionalValidation(String val) {
  return null;
}

phoneValidation(String value) {
  String pattern = r'[0-9]';
  RegExp regExp = RegExp(pattern);
  if (value.isEmpty ||
      !regExp.hasMatch(value) ||
      value.length >= 16 ||
      value.length < Constant.minimumRequiredMobileNumberLength) {
    return enterValidMobileLabel;
  }
  return null;
}

optionalPhoneValidation(String value) {
  if (value.isEmpty) {
    {
      return null;
    }
  } else {
    String pattern = r'[0-9]';
    RegExp regExp = RegExp(pattern);
    if (value.isEmpty ||
        !regExp.hasMatch(value) ||
        value.length > 15 ||
        value.length < Constant.minimumRequiredMobileNumberLength) {
      return "";
    }
    return null;
  }
}

getUserLocation() async {
  LocationPermission permission;

  permission = await Geolocator.checkPermission();

  if (permission == LocationPermission.deniedForever) {
    await Geolocator.openLocationSettings();

    getUserLocation();
  } else if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();

    if (permission != LocationPermission.whileInUse &&
        permission != LocationPermission.always) {
      await Geolocator.openLocationSettings();
      getUserLocation();
    } else {
      getUserLocation();
    }
  }
}

Future<GeoAddress?> displayPrediction(
  /* Prediction */ PlacePrediction? p,
  BuildContext context,
  PlaceDetailsModel detail,
) async {
  if (p != null) {
    // GoogleMapsPlaces places = GoogleMapsPlaces(apiKey: Constant.googleApiKey);

    // PlacesDetailsResponse details = await places.getDetailsByPlaceId(p.placeId!);
    try {
      String zipcode = "";
      GeoAddress address = GeoAddress();

      address.placeId = p.placeId;

      for (var component
          in detail. /* result. */ addressComponents ?? <AddressComponents>[]) {
        if (component.types!.contains('locality')) {
          address.city =
              component.longText ??
              component.shortText ??
              ''; //component.longName;
        }
        if (component.types!.contains('administrative_area_level_2')) {
          address.district =
              component.longText ??
              component.shortText ??
              ''; //component.longName;
        }
        if (component.types!.contains('administrative_area_level_1')) {
          address.state =
              component.longText ??
              component.shortText ??
              ''; //component.longName;
        }
        if (component.types!.contains('country')) {
          address.country =
              component.longText ??
              component.shortText ??
              ''; //component.longName;
        }
        if (component.types!.contains('postal_code')) {
          zipcode =
              component.longText ??
              component.shortText ??
              ''; //component.longName;
        }
      }

      final lat =
          detail.location!.latitude; //detail.result.geometry!.location.lat;
      final lng =
          detail.location!.longitude; //detail.result.geometry!.location.lng;

      //if zipcode not found
      if (zipcode.trim().isEmpty) {
        zipcode = await getZipCode(lat!, lng!, context);
      }
      //
      address.address = detail. /* result. */ formattedAddress;
      address.lattitud = lat.toString();
      address.longitude = lng.toString();
      address.zipcode = zipcode;
      return address;
    } catch (e, s) {
      debugPrint("Error in displayPrediction: $e");
      debugPrint(s.toString());
      return null; // in case of any error
    }
  }

  return null;
}

getZipCode(double lat, double lng, BuildContext context) async {
  String zipcode = "";
  var result = await sendApiRequest(
    // apiName: "${Constant.apiGeoCode}$lat,$lng",
    apiName: ApiAndParams.apiGoogleMapsGeocoding,
    params: {
      ApiAndParams.latitude: lat,
      ApiAndParams.longitude: lng,
      ApiAndParams.source: Constant.appKey,
    },
    isPost: false,
    context: context,
  );
  if (result != null) {
    var getData = json.decode(result);
    // Same envelope guard as getCityNameAndAddress: no `data` on an error
    // reply, and `results` is empty on ZERO_RESULTS.
    final List results =
        ((getData?['data'] as Map<String, dynamic>?)?['results'] as List?) ?? [];
    if (results.isNotEmpty) {
      Map data = results[0];
      List addressInfo = data['address_components'];
      for (var info in addressInfo) {
        List type = info['types'];
        if (type.contains('postal_code')) {
          zipcode = info['long_name'];
          break;
        }
      }
    }
  }
  return zipcode;
}

Future<Map<String, dynamic>> getCityNameAndAddress(
  LatLng currentLocation,
  BuildContext context,
  void Function(void Function()) setState,
) async {
  try {
    if (currentLocation.latitude != 0.0 && currentLocation.longitude != 0.0) {
      Map<String, dynamic> response = json.decode(
        await sendApiRequest(
          /* apiName: "${Constant.apiGeoCode}${currentLocation.latitude},${currentLocation.longitude}",
        params: {}, */
          apiName: ApiAndParams.apiGoogleMapsGeocoding,
          params: {
            ApiAndParams.latitude: currentLocation.latitude,
            ApiAndParams.longitude: currentLocation.longitude,
            ApiAndParams.source: Constant.appKey,
          },
          isPost: false,
          context: context,
        ),
      );
      // `data` is absent whenever the endpoint answers with a bare
      // status/message envelope, and indexing that null is what threw
      // "NoSuchMethodError: ... []("results")" onto the confirm-location screen.
      final Map<String, dynamic>? geocodeData =
          response['data'] as Map<String, dynamic>?;
      final possibleLocations = (geocodeData?['results'] as List?) ?? [];
      setState(() {});

      Map location = {};
      String cityName = '';
      String stateName = '';
      String pinCode = '';
      String countryName = '';
      String landmark = '';
      String area = '';

      if (possibleLocations.isNotEmpty) {
        for (var locationFullDetails in possibleLocations) {
          Map latLng = Map.from(locationFullDetails['geometry']['location']);
          double lat = double.parse(latLng['lat'].toString());
          double lng = double.parse(latLng['lng'].toString());
          if (lat == currentLocation.latitude &&
              lng == currentLocation.longitude) {
            location = Map.from(locationFullDetails);
            break;
          }
        }
        // Geocoding snaps to the nearest place, so its coordinates rarely equal
        // the dropped pin's and the exact match above almost never hits. The
        // first result is the most specific one Google found.
        if (location.isEmpty) {
          location = Map.from(possibleLocations.first);
        }
        if (location.isNotEmpty) {
          final addressComponents = location['address_components'] as List;
          if (addressComponents.isNotEmpty) {
            for (var component in addressComponents) {
              if ((component['types'] as List).contains('locality') &&
                  cityName.isEmpty) {
                cityName = component['long_name'].toString();
              }
              if ((component['types'] as List).contains(
                    'administrative_area_level_1',
                  ) &&
                  stateName.isEmpty) {
                stateName = component['long_name'].toString();
              }
              if ((component['types'] as List).contains('country') &&
                  countryName.isEmpty) {
                countryName = component['long_name'].toString();
              }
              if ((component['types'] as List).contains('postal_code') &&
                  pinCode.isEmpty) {
                pinCode = component['long_name'].toString();
              }
              if ((component['types'] as List).contains('sublocality') &&
                  landmark.isEmpty) {
                landmark = component['long_name'].toString();
              }
              if ((component['types'] as List).contains('route') &&
                  area.isEmpty) {
                area = component['long_name'].toString();
              }
            }
          }
        } else {
          location = Map.from(possibleLocations.first);
          final addressComponents = location['address_components'] as List;
          if (addressComponents.isNotEmpty) {
            for (var component in addressComponents) {
              if ((component['types'] as List).contains('locality') &&
                  cityName.isEmpty) {
                cityName = component['long_name'].toString();
              }
              if ((component['types'] as List).contains(
                    'administrative_area_level_1',
                  ) &&
                  stateName.isEmpty) {
                stateName = component['long_name'].toString();
              }
              if ((component['types'] as List).contains('country') &&
                  countryName.isEmpty) {
                countryName = component['long_name'].toString();
              }
              if ((component['types'] as List).contains('postal_code') &&
                  pinCode.isEmpty) {
                pinCode = component['long_name'].toString();
              }
              if ((component['types'] as List).contains('sublocality') &&
                  landmark.isEmpty) {
                landmark = component['long_name'].toString();
              }
              if ((component['types'] as List).contains('route') &&
                  area.isEmpty) {
                area = component['long_name'].toString();
              }
            }
          }
        }

        return {
          'address': possibleLocations.first['formatted_address'],
          'city': cityName,
          'state': stateName,
          'pin_code': pinCode,
          'country': countryName,
          'area': area,
          'landmark': landmark,
          'latitude': currentLocation.latitude,
          'longitude': currentLocation.longitude,
        };
      }
    }
    return {};
  } catch (e) {
    // See the note in CityByLatLongProvider: raw exception text is not copy.
    showMessage(
      context,
      e is String
          ? e
          : getTranslatedValue(context, somethingWentWrongDescriptionLabel),
      MessageType.warning,
    );
    return {};
  }
}

Future<PermissionStatus> hasStoragePermissionGiven() async {
  try {
    if (Platform.isIOS) {
      bool permissionGiven = await Permission.storage.isGranted;
      if (!permissionGiven) {
        permissionGiven = (await Permission.storage.request()).isGranted;
        return await Permission.storage.status;
      }
      return await Permission.storage.status;
    }

    //if it is for android
    final deviceInfoPlugin = DeviceInfoPlugin();
    final androidDeviceInfo = await deviceInfoPlugin.androidInfo;
    if (androidDeviceInfo.version.sdkInt < 33) {
      bool permissionGiven = await Permission.storage.isGranted;
      if (!permissionGiven) {
        permissionGiven = (await Permission.storage.request()).isGranted;
        return await Permission.storage.status;
      }
      return await Permission.storage.status;
    } else {
      // For Android 13+, no permission is needed when using Photo Picker
      // Return granted status to allow photo picker to work
      return PermissionStatus.granted;
    }
  } catch (e) {
    return Permission.storage.status;
  }
}

Future<dynamic> hasMicrophonePermissionGiven() async {
  try {
    bool permissionGiven = await Permission.microphone.isGranted;
    if (!permissionGiven) {
      permissionGiven = (await Permission.microphone.request()).isGranted;
      return await Permission.microphone.status;
    }
    return await Permission.microphone.status;
  } catch (e) {
    return false;
  }
}

Future<PermissionStatus> hasCameraPermissionGiven(BuildContext context) async {
  try {
    var status = await Permission.camera.status;

    if (status.isGranted) {
      return status; // Permission granted, no need to ask.
    }

    if (status.isDenied || status.isRestricted || status.isLimited) {
      // Request permission if it's denied or restricted
      status = await Permission.camera.request();
      return status;
    }

    if (status.isPermanentlyDenied) {
      showMessage(
        context,
        "Camera permission is permanently denied. Please enable it from settings.",
        MessageType.error,
      );
      openAppSettings(); // Open settings to allow the user to change permissions
      return status;
    }

    return PermissionStatus.denied;
  } catch (e) {
    showMessage(context, e.toString(), MessageType.error);
    return PermissionStatus.denied;
  }
}

Future<dynamic> hasLocationPermissionGiven() async {
  try {
    bool permissionGiven = await Permission.location.isGranted;
    if (!permissionGiven) {
      permissionGiven = (await Permission.location.request()).isGranted;
      return await Permission.location.status;
    }
    return await Permission.location.status;
  } catch (e) {
    return false;
  }
}

String getTranslatedValue(BuildContext context, String jsonKey) {
  return context.read<LanguageProvider>().currentLanguage[jsonKey] ??
      context.read<LanguageProvider>().currentLocalOfflineLanguage[jsonKey] ??
      jsonKey;
}

Future openRatingDialog({
  required Order order,
  required int index,
  required BuildContext context,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    constraints: BoxConstraints(maxHeight: context.height * 0.7),
    shape: DesignConfig.setRoundedBorderSpecific(20, istop: true),
    backgroundColor: Theme.of(context).cardColor,
    builder: (BuildContext context) {
      return Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Container(
          constraints: BoxConstraints(minHeight: context.height * 0.5),
          padding: EdgeInsetsDirectional.only(
            start: Constant.size15,
            end: Constant.size15,
            top: Constant.size15,
            bottom: Constant.size15,
          ),
          child: Column(
            mainAxisSize: .min,
            children: [
              Container(
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Padding(
                        padding: EdgeInsets.all(10),
                        child: defaultImg(
                          image: AppAssets.icArrowBackIcon,
                          iconColor: context.colors.foregroundPrimary,
                          height: 15,
                          width: 15,
                        ),
                      ),
                    ),
                    CustomTextLabel(
                      jsonKey: ratingsLabel,
                      softWrap: true,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium!.merge(
                        AppTypography.bodyLarge.copyWith(
                          color: context.colors.foregroundPrimary,
                        ),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.all(10),
                      child: getSizedBox(height: 15, width: 15),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: MultiProvider(
                  providers: [
                    ChangeNotifierProvider<RatingListProvider>(
                      create: (BuildContext context) {
                        return RatingListProvider();
                      },
                    ),
                  ],
                  child: SubmitRatingWidget(
                    size: 100,
                    order: order,
                    itemIndex: index,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

int getColorFromHex(
  String darkHexColor,
  String lightHexColor,
  BuildContext context,
) {
  darkHexColor = darkHexColor.toUpperCase().replaceAll("#", "");
  if (darkHexColor.length == 6) {
    darkHexColor = "FF" + darkHexColor;
  }
  lightHexColor = lightHexColor.toUpperCase().replaceAll("#", "");
  if (lightHexColor.length == 6) {
    lightHexColor = "FF" + lightHexColor;
  }

  return int.parse(
    context.isDarkMode ? darkHexColor : lightHexColor,
    radix: 16,
  );
}

/// Resolves the icon-card background color for category / brand / country tiles.
///
/// The background-color "mode" (admin toggle: Global / Item Wise) is implicit in
/// the API response shape:
///   • Global mode   -> the list/shop API sends a top-level
///     `{resource}_background_color_{light,dark}_theme` and OMITS the per-item
///     `background_color_for_{light,dark}_theme`. The global overrides every tile.
///   • Item Wise mode-> no top-level global; each item carries its own color.
///
/// Priority:
///   1. global color (Global mode) — overrides all items
///   2. per-item color (Item Wise mode)
///   3. [fallback] (the existing hardcoded tile tint)
/// An EXPLICIT transparent value (`#00000000` / "transparent") from the API is a
/// real admin choice and is honored (the tile renders transparent) — it does NOT
/// fall through to [fallback]. Only a missing / empty / "null" value falls
/// through. Theme-aware: picks the dark or light variant for the active theme.
Color resolveIconCardBgColor(
  BuildContext context, {
  String? itemLightHex,
  String? itemDarkHex,
  String? globalLightHex,
  String? globalDarkHex,
  required Color fallback,
}) {
  final bool isDark = context.isDarkMode;

  // 1. Global mode wins: a set global color overrides every item color.
  final Color? globalColor = parseHexColor(
    isDark ? globalDarkHex : globalLightHex,
  );
  if (globalColor != null) return globalColor;

  // 2. Item Wise mode: the item's own per-item color.
  final Color? itemColor = parseHexColor(isDark ? itemDarkHex : itemLightHex);
  if (itemColor != null) return itemColor;

  // 3. Existing hardcoded default.
  return fallback;
}

/// Parses a hex string (`#RRGGBB`, `RRGGBB`, or `#AARRGGBB`) to a [Color].
/// Returns null for null / empty / "null" / "transparent" / fully-transparent
/// (`#00000000`) / malformed input so callers can fall back to a default.
Color? parseHexColor(String? hex) {
  if (hex == null) return null;
  String h = hex.trim().toUpperCase().replaceAll("#", "");
  // Only a missing / empty / "null" value counts as "no color" (-> fall back to
  // the default tile tint). An EXPLICIT transparent from the API is a real
  // choice and is honored (the tile renders transparent), not overridden.
  if (h.isEmpty || h == "NULL") return null;
  if (h == "TRANSPARENT") return const Color(0x00000000);
  if (h.length == 6) h = "FF$h";
  if (h.length != 8) return null;
  final int? value = int.tryParse(h, radix: 16);
  if (value == null) return null;
  return Color(value); // honor explicit transparent (alpha 0) from the API too
}

/// Captures the per-resource global icon-card background colors from a
/// list/shop API response into [Constant]. The admin "Global" mode sends the
/// top-level `{resource}_background_color_{light,dark}_theme` keys; "Item Wise"
/// mode omits them, so absence clears the global (per-item colors then win).
/// [resource] is one of "category" | "brand" | "country".
void applyIconCardGlobalColors(
  Map<String, dynamic> response, {
  required String resource,
}) {
  final String light =
      response['${resource}_background_color_light_theme']?.toString() ?? "";
  final String dark =
      response['${resource}_background_color_dark_theme']?.toString() ?? "";
  switch (resource) {
    case "category":
      Constant.categoryBgColorLightTheme = light;
      Constant.categoryBgColorDarkTheme = dark;
      break;
    case "brand":
      Constant.brandBgColorLightTheme = light;
      Constant.brandBgColorDarkTheme = dark;
      break;
    case "country":
      Constant.countryBgColorLightTheme = light;
      Constant.countryBgColorDarkTheme = dark;
      break;
  }
}

double calculateDiscountPercentage({
  required double discount,
  required double originalPrice,
}) {
  return ((originalPrice - discount / originalPrice) * 100).toPrecision(2);
}

Future<Map<String, String>> setFilterParams(Map<String, String> params) async {
  try {
    /* params[ApiAndParams.totalMaxPrice] =
        Constant.currentRangeValues.end.toString();
    params[ApiAndParams.totalMinPrice] =
        Constant.currentRangeValues.start.toString(); */
    final double rangeEnd = Constant.currentRangeValues.end;
    final double rangeStart = Constant.currentRangeValues.start;
    if (rangeEnd > 0) {
      params[ApiAndParams.totalMaxPrice] = rangeEnd.toString();
    }
    if (rangeStart > 0) {
      params[ApiAndParams.totalMinPrice] = rangeStart.toString();
    }
    params[ApiAndParams.brandIds] = getFiltersItemsList(
      Constant.selectedBrands.toSet().toList(),
    );

    // Never overwrite a seller the screen itself is locked to (the seller
    // product list sets seller_id before calling this) — that screen hides the
    // Seller tab, but a selection made elsewhere would otherwise leak into it.
    if (Constant.selectedSellerId.isNotEmpty &&
        !params.containsKey(ApiAndParams.sellerId)) {
      params[ApiAndParams.sellerId] = Constant.selectedSellerId;
    }

    final List<List<String>> sizeParts = getSizeListSizesAndIds(
      Constant.selectedSizes,
    );
    final List<String> sizes = sizeParts[0];
    final List<String> unitIds = sizeParts[1];

    List<String> categories = Constant.selectedCategories;

    params[ApiAndParams.sizes] = getFiltersItemsList(sizes);
    params[ApiAndParams.unitIds] = getFiltersItemsList(unitIds);
    if (categories.isNotEmpty) {
      params[ApiAndParams.categoryIds] = getFiltersItemsList(categories);
    }

    return params;
  } catch (e) {
    return params;
  }
}

/// Splits the `"<size>-<unitId>"` keys [sizeWidget] stores in
/// [Constant.selectedSizes] into the parallel `sizes` / `unit_ids` lists the
/// product API takes. Returns `[sizes, unitIds]`.
///
/// Each key carries both halves, so both come off the same entry. The previous
/// version read even indexes as sizes and odd ones as unit ids, which only
/// lined up because the filter sheet was appending every key twice — see the
/// copy in `_ProductFilterSheetState.setTempValues`. On a correctly built list
/// that parity split dropped every second size and paired the rest with the
/// wrong unit.
List<List<String>> getSizeListSizesAndIds(List sizeList) {
  final List<String> sizes = [];
  final List<String> unitIds = [];

  for (final Object? entry in sizeList) {
    final List<String> parts = entry.toString().split("-");
    if (parts.length < 2) continue;
    sizes.add(parts[0]);
    unitIds.add(parts[1]);
  }
  return [sizes, unitIds];
}

String getFiltersItemsList(List<String> param) {
  String ids = "";
  for (int i = 0; i < param.length; i++) {
    ids += "${param[i]}${i == (param.length - 1) ? "" : ","}";
  }
  return ids;
}

void loginUserAccount(BuildContext buildContext, String messageKey) {
  showDialog<String>(
    context: buildContext,
    builder: (BuildContext context) => AlertDialog(
      content: CustomTextLabel(jsonKey: messageKey, softWrap: true),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: CustomTextLabel(jsonKey: cancelLabel, softWrap: true),
        ),
        TextButton(
          onPressed: () async {
            Navigator.pop(context);
            Navigator.pushNamed(
              context,
              loginAccountScreen,
              arguments: "add_to_cart",
            );
          },
          child: CustomTextLabel(jsonKey: okLabel, softWrap: true),
        ),
      ],
      backgroundColor: Theme.of(buildContext).cardColor,
      surfaceTintColor: Colors.transparent,
    ),
  );
}

///Social Media Authentication Starts Here

//signIn using google account - Compatible with google_sign_in: ^7.2.0
Future signInWithGoogle({
  required BuildContext context,
  required FirebaseAuth firebaseAuth,
  required GoogleSignIn googleSignIn,
}) async {
  try {
    // Disconnect to ensure fresh login
    await googleSignIn.disconnect();
  } catch (e) {
    debugPrint('Disconnect error (can be ignored): $e');
  }

  try {
    // Trigger the authentication flow using v7.x authenticate() method
    final GoogleSignInAccount? googleUser = await googleSignIn.authenticate();

    // User cancelled the sign-in
    if (googleUser == null) {
      throw getTranslatedValue(context, somethingWentWrongLabel);
    }

    // Obtain the auth details from the request
    final GoogleSignInAuthentication googleAuth =
        await googleUser.authentication;

    // In v7.x, GoogleSignInAuthentication provides idToken
    // For Firebase, we primarily need idToken, accessToken is optional
    final String? idToken = googleAuth.idToken;

    if (idToken == null) {
      throw getTranslatedValue(context, somethingWentWrongLabel);
    }

    // Create a new credential
    // Note: In v7.x, accessToken may not be directly available,
    // but Firebase auth works with just idToken
    final credential = GoogleAuthProvider.credential(idToken: idToken);

    // Sign in to Firebase with the credential
    return await firebaseAuth.signInWithCredential(credential);
  } catch (e) {
    debugPrint('Error signing in with Google: $e');
    throw e.toString();
  }
}

Future signInWithApple({
  required BuildContext context,
  required FirebaseAuth firebaseAuth,
  required GoogleSignIn googleSignIn,
}) async {
  try {
    final credential = await SignInWithApple.getAppleIDCredential(
      scopes: [
        AppleIDAuthorizationScopes.email,
        AppleIDAuthorizationScopes.fullName,
      ],
    );

    final oAuthCredential = OAuthProvider('apple.com').credential(
      idToken: credential.identityToken,
      accessToken: credential.authorizationCode,
    );
    final userCredential = await firebaseAuth.signInWithCredential(
      oAuthCredential,
    );

    if (userCredential.additionalUserInfo!.isNewUser ||
        userCredential.user!.displayName == null) {
      final user = userCredential.user!;
      final givenName = credential.givenName ?? '';
      final familyName = credential.familyName ?? '';

      await user.updateDisplayName('$givenName $familyName');
      await user.reload();
    }

    return userCredential;
  } catch (error) {
    throw error.toString();
  }
}

Future<void> signOut({
  required AuthProviders authProvider,
  required FirebaseAuth firebaseAuth,
  required GoogleSignIn googleSignIn,
}) async {
  await firebaseAuth.signOut();
  if (authProvider == AuthProviders.google) {
    try {
      // v7.2.0 compatible: use disconnect instead of signOut
      await googleSignIn.disconnect();
    } catch (e) {
      debugPrint('Google sign out error: $e');
    }
  }
}

///Social Media Authentication Ends Here

class MyHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context)
      ..badCertificateCallback =
          (X509Certificate cert, String host, int port) => true;
  }
}

String decodeBase64(String base64String) {
  try {
    return utf8.decode(base64Decode(base64String));
  } catch (e) {
    return "Error decoding string: $e";
  }
}

///EXTENSIONS STARTS FROM HERE

extension CurrencyConverter on String {
  String get currency => NumberFormat.currency(
    locale: Platform.localeName,
    symbol: Constant.currency,
    decimalDigits: int.parse(Constant.decimalPoints.toString()),
    name: Constant.currencyCode,
  ).format(this.toDouble);

  double get toDouble =>
      double.tryParse(double.tryParse(this)?.toStringAsFixed(2) ?? "0.00") ??
      0.0;

  int get toInt => int.tryParse(this) ?? 0;
}

extension StringToDateTimeFormatting on String {
  DateTime toDate({String format = 'd MMM y, hh:mm a'}) {
    final trimmed = trim();
    if (trimmed.isEmpty) return DateTime.now();

    final DateTime? iso = DateTime.tryParse(trimmed);
    if (iso != null) return iso.toLocal();

    for (final pattern in const [
      'dd/MM/yyyy hh:mm a',
      'dd/MM/yyyy HH:mm:ss',
      'dd/MM/yyyy HH:mm',
      'dd/MM/yyyy',
      'yyyy-MM-dd HH:mm:ss',
      'yyyy-MM-dd',
      'dd-MM-yyyy',
    ]) {
      try {
        return DateFormat(pattern).parse(trimmed, true).toLocal();
      } catch (_) {}
    }

    try {
      return DateFormat(format).parse(trimmed, true).toLocal();
    } catch (_) {
      return DateTime.now();
    }
  }

  String formatDate({
    String inputFormat = 'yyyy-MM-dd',
    String outputFormat = 'd MMM y, hh:mm a',
  }) {
    try {
      DateTime dateTime = toDate(format: inputFormat);
      return DateFormat(outputFormat).format(dateTime);
    } catch (e) {
      return this; // Return the original string if there's an error
    }
  }

  String formatEstimateDate({
    String inputFormat = 'yyyy-MM-dd',
    String outputFormat = 'd MMM y',
  }) {
    try {
      DateTime dateTime = toDate(format: inputFormat);
      return DateFormat(outputFormat).format(dateTime);
    } catch (e) {
      return this; // Return the original string if there's an error
    }
  }

  String formatEstimateDateForBlogs({
    String inputFormat = 'yyyy-MM-dd',
    String outputFormat = 'd, MMM y',
  }) {
    try {
      DateTime dateTime = toDate(format: inputFormat);
      return DateFormat(outputFormat).format(dateTime);
    } catch (e) {
      return this; // Return the original string if there's an error
    }
  }

  /// Age of this timestamp in words — "Just Now", "32 Days Ago", "3 Months
  /// Ago". Review cards show when a review was left, not the calendar date.
  ///
  /// Months are approximated at 30 days and years at 365: the unit only picks
  /// the wording, and nobody reads "11 Months Ago" as a date calculation.
  /// Falls back to the raw string when the timestamp will not parse, which is
  /// what the rest of these extensions do.
  String timeAgo(BuildContext context) {
    final trimmed = trim();
    if (trimmed.isEmpty) return this;

    DateTime? parsed = DateTime.tryParse(trimmed)?.toLocal();
    if (parsed == null) {
      for (final pattern in const [
        'dd/MM/yyyy hh:mm a',
        'dd/MM/yyyy HH:mm:ss',
        'dd/MM/yyyy HH:mm',
        'dd/MM/yyyy',
        'yyyy-MM-dd HH:mm:ss',
        'yyyy-MM-dd',
        'dd-MM-yyyy',
      ]) {
        try {
          parsed = DateFormat(pattern).parse(trimmed, true).toLocal();
          break;
        } catch (_) {}
      }
    }

    if (parsed == null) {
      return this;
    }

    final int days = DateTime.now().difference(parsed).inDays;
    final Duration elapsed = DateTime.now().difference(parsed);

    if (days >= 365) {
      return "${days ~/ 365} ${getTranslatedValue(context, yearsAgoLabel)}";
    }
    if (days >= 30) {
      return "${days ~/ 30} ${getTranslatedValue(context, monthsAgoLabel)}";
    }
    if (days >= 1) {
      return "$days ${getTranslatedValue(context, daysAgoLabel)}";
    }
    if (elapsed.inHours >= 1) {
      return "${elapsed.inHours} ${getTranslatedValue(context, hoursAgoLabel)}";
    }
    if (elapsed.inMinutes >= 1) {
      return "${elapsed.inMinutes} ${getTranslatedValue(context, minutesAgoLabel)}";
    }
    return getTranslatedValue(context, justNowLabel);
  }

  String formatDateForSubscription({
    String inputFormat = 'yyyy-MM-dd',
    String outputFormat = 'MMM d, y',
  }) {
    try {
      DateTime dateTime = toDate(format: inputFormat);
      return DateFormat(outputFormat).format(dateTime);
    } catch (e) {
      debugPrint('Error formatting date: $e');
      return this; // Return the original string if there's an error
    }
  }
}

extension Precision on double {
  double toPrecision(int fractionDigits) {
    num mod = pow(10, fractionDigits.toDouble());
    return ((this * mod).round().toDouble() / mod);
  }
}

extension StringCasingExtension on String {
  String toCapitalized() =>
      length > 0 ? '${this[0].toUpperCase()}${substring(1).toLowerCase()}' : '';

  String toTitleCase() => replaceAll(
    RegExp(' +'),
    ' ',
  ).split(' ').map((str) => str.toCapitalized()).join(' ');
}

extension ContextExtension on BuildContext {
  double get width => MediaQuery.sizeOf(this).width;

  double get height => MediaQuery.sizeOf(this).height;
}

extension DiscountCalculator on num {
  /// Calculates the discount percentage based on the original and discounted price.
  double calculateDiscountPercentage(double discountedPrice) {
    if (this == 0) {
      throw ArgumentError('Original price cannot be zero.');
    }
    return ((this - discountedPrice) / this) * 100;
  }
}

/* // < 600 px mobile phone
// >=600 px tablet
extension DeviceTypeExtension on BuildContext {
  bool isDevicePhone() => MediaQuery.of(this).size.width < 600;
} */

/// Product-grid column count for a given available width, mapped to the
/// Material 3 window size classes
/// (https://m3.material.io/foundations/layout/breakpoints/overview):
/// Compact <600 / Medium 600-839 / Expanded 840-1199 / Large+ >=1200.
/// An extra narrow band (<360) drops to 2 columns for constrained panes such as
/// the category split-view, whose grid only gets ~80% of the screen.
/// Single source for every product grid so columns scale with the space.
int productGridColumnsForWidth(double width) {
  if (width < 360) return 2; // narrow pane (e.g. split-view right panel)
  if (width < 600) return 3; // compact (phone full width)
  if (width < 840) return 4; // medium
  if (width < 1200) return 5; // expanded
  return 6; // large / extra-large
}

/// Category-grid column count for a given available width, on the same Material
/// 3 window size classes as [productGridColumnsForWidth]. Tuned separately
/// because a category cell is an icon tile plus a short label, so it is much
/// narrower than a product card and more fit per row: compact stays at the
/// 4-up the design calls for rather than dropping to 3.
int categoryGridColumnsForWidth(double width) {
  if (width < 600) return 4; // compact (phone full width)
  if (width < 840) return 5; // medium
  if (width < 1200) return 7; // expanded
  return 8; // large / extra-large
}

extension ResponsiveGrid on BuildContext {
  /// Columns for a full-width product grid (uses the whole screen width).
  int get productGridColumns =>
      productGridColumnsForWidth(MediaQuery.sizeOf(this).width);
}

///EXTENSIONS ENDS HERE
