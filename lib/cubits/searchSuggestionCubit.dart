import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart' show Cubit;
import 'package:project/helper/utils/generalImports.dart';
sealed class SearchSuggestionState {
  const SearchSuggestionState();
}
final class SearchSuggestionRecents extends SearchSuggestionState {
  const SearchSuggestionRecents(this.recents);
  final List<String> recents;
}
final class SearchSuggestionResults extends SearchSuggestionState {
  const SearchSuggestionResults({
    required this.query,
    required this.recents,
    required this.local,
    required this.products,
    required this.isLoadingProducts,
  });
  final String query;
  final List<SearchSuggestion> recents;
  final List<SearchSuggestion> local;
  final List<SearchSuggestion> products;
  final bool isLoadingProducts;
  bool get isEmpty =>
      recents.isEmpty && local.isEmpty && products.isEmpty && !isLoadingProducts;
  SearchSuggestionResults copyWith({
    List<SearchSuggestion>? products,
    bool? isLoadingProducts,
  }) => SearchSuggestionResults(
    query: query,
    recents: recents,
    local: local,
    products: products ?? this.products,
    isLoadingProducts: isLoadingProducts ?? this.isLoadingProducts,
  );
}
class SearchSuggestionCubit extends Cubit<SearchSuggestionState> {
  SearchSuggestionCubit({
    required ProductSearchRepository searchRepository,
    SearchCatalogRepository catalog = const SearchCatalogRepository(),
    RecentSearchStore recents = const RecentSearchStore(),
  }) : _searchRepository = searchRepository,
       _catalog = catalog,
       _recents = recents,
       super(const SearchSuggestionRecents(<String>[])) {
    emit(SearchSuggestionRecents(_recents.load()));
  }
  final ProductSearchRepository _searchRepository;
  final SearchCatalogRepository _catalog;
  final RecentSearchStore _recents;
  static const int productLimit = 5;
  static const Duration debounce = Duration(milliseconds: 300);
  static const int recentMatchLimit = 3;
  Timer? _debounce;
  CancelToken? _inFlight;
  int _sequence = 0;
  Future<void> warmUpCatalog() async {
    await _catalog.warmUp();
    final SearchSuggestionState current = state;
    if (isClosed || current is! SearchSuggestionResults) return;
    queryChanged(current.query);
  }
  void queryChanged(String rawQuery) {
    _debounce?.cancel();
    _cancelInFlight();
    final int sequence = ++_sequence;
    final String query = rawQuery.trim();
    if (query.isEmpty) {
      emit(SearchSuggestionRecents(_recents.load()));
      return;
    }
    emit(
      SearchSuggestionResults(
        query: query,
        recents: _matchingRecents(query),
        local: _catalog.match(query),
        products: const <SearchSuggestion>[],
        isLoadingProducts: true,
      ),
    );
    _debounce = Timer(debounce, () => _fetchProducts(query, sequence));
  }
  void remember(String query) {
    _recents.add(query);
    if (isClosed) return;
    final SearchSuggestionState current = state;
    if (current is SearchSuggestionRecents) {
      emit(SearchSuggestionRecents(_recents.load()));
    }
  }
  void removeRecent(String query) {
    _recents.remove(query);
    _refreshRecents();
  }
  void clearRecents() {
    _recents.clear();
    _refreshRecents();
  }
  void _refreshRecents() {
    if (isClosed) return;
    final SearchSuggestionState current = state;
    if (current is SearchSuggestionRecents) {
      emit(SearchSuggestionRecents(_recents.load()));
      return;
    }
    if (current is SearchSuggestionResults) {
      queryChanged(current.query);
    }
  }
  List<SearchSuggestion> _matchingRecents(String query) {
    final String needle = query.toLowerCase();
    return _recents
        .load()
        .where(
          (String e) =>
              e.toLowerCase().contains(needle) &&
              e.toLowerCase() != needle,
        )
        .take(recentMatchLimit)
        .map<SearchSuggestion>(RecentSearchSuggestion.new)
        .toList(growable: false);
  }
  Future<void> _fetchProducts(String query, int sequence) async {
    final CancelToken token = CancelToken();
    _inFlight = token;
    try {
      final ProductList page = await _searchRepository.search(
        query: query,
        offset: 0,
        limit: productLimit,
        cancelToken: token,
        applyFilters: false,
      );
      if (isClosed || sequence != _sequence) return;
      final SearchSuggestionState current = state;
      if (current is! SearchSuggestionResults || current.query != query) return;
      emit(
        current.copyWith(
          products: page.data
              .take(productLimit)
              .map<SearchSuggestion>(ProductSuggestion.new)
              .toList(growable: false),
          isLoadingProducts: false,
        ),
      );
    } catch (e) {
      if (e is DioException && CancelToken.isCancel(e)) return;
      if (isClosed || sequence != _sequence) return;
      final SearchSuggestionState current = state;
      if (current is SearchSuggestionResults && current.query == query) {
        emit(current.copyWith(isLoadingProducts: false));
      }
    } finally {
      if (identical(_inFlight, token)) _inFlight = null;
    }
  }
  void _cancelInFlight() {
    _inFlight?.cancel("superseded");
    _inFlight = null;
  }
  @override
  Future<void> close() {
    _debounce?.cancel();
    _cancelInFlight();
    return super.close();
  }
}