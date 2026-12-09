import 'package:project/helper/utils/generalImports.dart';
import 'package:project/models/placeSuggestionsModel.dart';
import 'package:project/repositories/getPlaceSuggestionsApi.dart';

enum PlaceSuggestionsState { initial, loading, loaded, empty, error }

class PlaceSuggestionsProvider extends ChangeNotifier {
  PlaceSuggestionsState placeSuggestionsState = PlaceSuggestionsState.initial;
  List<Suggestions> suggestions = [];
  String message = '';

  Future<void> fetchSuggestions({
    required BuildContext context,
    required String input,
  }) async {
    placeSuggestionsState = PlaceSuggestionsState.loading;
    suggestions = [];
    message = '';
    notifyListeners();

    try {
      final sessionManager = context.read<SessionManager>();

      // 1. Try from cache first. A hit only counts when it has entries: the key
      // can exist with an empty list (restored from a previous session), and
      // that used to satisfy the `containsKey` branch without setting a state,
      // leaving the screen spinning on `loading` for good.
      final List<dynamic> cached =
          Constant.autocompleteSuggestionsCache[input] ?? [];
      if (cached.isNotEmpty) {
        suggestions = cached.map((e) => Suggestions.fromJson(e)).toList();
        placeSuggestionsState = PlaceSuggestionsState.loaded;
        notifyListeners();
        return;
      }

      // 2. Not cached (or cached empty), call API
      final response = await getPlaceSuggestionsApi(
        context: context,
        input: input,
      );

      if (response[ApiAndParams.error] == true) {
        message = response[ApiAndParams.message] ?? Constant.somethingWentWrong;
        placeSuggestionsState = PlaceSuggestionsState.error;
      } else {
        final dataList =
            response[ApiAndParams.data][ApiAndParams.suggestions] as List;
        suggestions = dataList
            .map((item) => Suggestions.fromJson(item))
            .toList();

        if (suggestions.isEmpty) {
          placeSuggestionsState = PlaceSuggestionsState.empty;
        } else {
          placeSuggestionsState = PlaceSuggestionsState.loaded;
          // Save in Constant & session
          Constant.autocompleteSuggestionsCache[input] = suggestions
              .map((e) => e.toJson())
              .toList();
          await sessionManager.saveAutocompleteSuggestions();
        }
      }
    } catch (e) {
      message = e.toString();
      placeSuggestionsState = PlaceSuggestionsState.error;
    }

    notifyListeners();
  }

  void clearSuggestions() {
    suggestions = [];
    message = '';
    placeSuggestionsState = PlaceSuggestionsState.initial;
    notifyListeners();
  }
}
