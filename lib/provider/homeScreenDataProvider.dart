import 'package:project/helper/utils/generalImports.dart';

enum HomeScreenState { initial, loading, loaded, error }

class HomeScreenProvider extends ChangeNotifier {
  HomeScreenState homeScreenState = HomeScreenState.initial;
  String message = '';
  late HomeScreenData homeScreenData;
  Map<String, List<OfferImages>> homeOfferImagesMap = {};

  Future getHomeScreenApiProvider({
    required Map<String, dynamic> params,
    required BuildContext context,
  }) async {
    homeScreenState = HomeScreenState.loading;
    notifyListeners();

    try {
      Map<String, dynamic> data = await getHomeScreenDataApi(
        context: context,
        params: params,
      );
      if (data[ApiAndParams.status].toString() == "1") {
        homeScreenData = HomeScreenData.fromJson(data[ApiAndParams.data]);
        // Capture the per-resource global icon-card bg colors for the home
        // tiles. The shop API may place them at the response root or inside
        // `data`; merge both (root wins) so either layout works.
        final Map<String, dynamic> bgSource = {
          if (data[ApiAndParams.data] is Map)
            ...Map<String, dynamic>.from(data[ApiAndParams.data]),
          ...data,
        };
        applyIconCardGlobalColors(bgSource, resource: "category");
        applyIconCardGlobalColors(bgSource, resource: "brand");
        applyIconCardGlobalColors(bgSource, resource: "country");
        homeScreenState = HomeScreenState.loaded;
        getSliderImages(homeScreenData.offers);
      } else {
        message = Constant.somethingWentWrong;
        homeScreenState = HomeScreenState.error;
        notifyListeners();
      }
    } catch (e) {
      message = e.toString();
      homeScreenState = HomeScreenState.error;
      notifyListeners();
    }
  }

  Future getSliderImages(List<OfferImages>? offerImages) async {
    homeOfferImagesMap = {};
    if (offerImages != null) {
      for (int i = 0; i < offerImages.length; i++) {
        OfferImages offerImage = offerImages[i];
        if (offerImage.position == "top") {
          if (homeOfferImagesMap.containsKey("top")) {
            homeOfferImagesMap["top"]?.add(offerImage);
          } else {
            homeOfferImagesMap["top"] = [];
            homeOfferImagesMap["top"]?.add(offerImage);
          }
        } else if (offerImage.position == "below_category") {
          if (homeOfferImagesMap.containsKey("below_category")) {
            homeOfferImagesMap["below_category"]?.add(offerImage);
          } else {
            homeOfferImagesMap["below_category"] = [];
            homeOfferImagesMap["below_category"]?.add(offerImage);
          }
        } else if (offerImage.position == "below_slider") {
          if (homeOfferImagesMap.containsKey("below_slider")) {
            homeOfferImagesMap["below_slider"]?.add(offerImage);
          } else {
            homeOfferImagesMap["below_slider"] = [];
            homeOfferImagesMap["below_slider"]?.add(offerImage);
          }
        } else if (offerImage.position == "below_section") {
          if (homeOfferImagesMap.containsKey(
            "below_section-${offerImage.sections?.id ?? ""}",
          )) {
            homeOfferImagesMap["below_section-${offerImage.sections?.id ?? ""}"]
                ?.add(offerImage);
          } else {
            homeOfferImagesMap["below_section-${offerImage.sections?.id ?? ""}"] =
                [];
            homeOfferImagesMap["below_section-${offerImage.sections?.id ?? ""}"]
                ?.add(offerImage);
          }
        }
      }
    }
    notifyListeners();
  }
}
