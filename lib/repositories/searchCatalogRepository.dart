import 'package:project/helper/utils/generalImports.dart';
import 'package:project/repositories/apiClient.dart';

/// The on-device category + brand index the suggestion list matches against
/// before the network answers.
///
/// Why an index at all: every suggestion this app can offer today costs a round
/// trip, so the list is empty for as long as the request takes and the first
/// thing the user sees after typing is nothing. Categories and brands change
/// about as often as an admin edits them, so they can be held locally and
/// matched in microseconds — the sheet has content on the keystroke, and the
/// server's product matches fill in underneath when they arrive.
///
/// **Scope, deliberately:** top-level categories and brands only. Subcategories
/// are reachable only by asking for one parent at a time, and warming the index
/// would then cost one request per category. Whether that is worth doing is a
/// question for when the suggestion list has been in front of users.
class SearchCatalogRepository {
  const SearchCatalogRepository();

  /// How many of each kind to pull. Above these the local index stops being
  /// something to scan on every keystroke, and the server's own results are the
  /// better answer anyway.
  static const int _categoryLimit = 100;
  static const int _brandLimit = 200;

  /// Suggestions returned from one [match] call, per kind.
  static const int matchLimit = 3;

  /// Loaded index, per module id. Static so it survives the short-lived cubits
  /// that read it: reopening search must not refetch.
  static final Map<String, List<CatalogEntry>> _memory =
      <String, List<CatalogEntry>>{};

  /// Modules already refreshed this run, so a second visit to search reuses
  /// what the first one fetched.
  static final Set<String> _refreshed = <String>{};

  static String _cacheKey() =>
      "${SessionManager.keySearchCatalog}_${Constant.session.getModuleId()}";

  /// Forgets the loaded index for every module, so the next [entries] call
  /// re-reads the cache and the next [warmUp] refetches.
  ///
  /// Nothing calls this in the app yet — the same position
  /// `CustomFieldsRepository.invalidate` is in. It exists because the brand
  /// half of the index is filtered by delivery location, so a location change
  /// is the one event that can leave it holding brands that no longer serve
  /// the user. Wiring that up is a change to the location flow, not to search.
  static void reset() {
    _memory.clear();
    _refreshed.clear();
  }

  /// The index for the active module, warm-started from disk on first call.
  ///
  /// Synchronous on purpose — see [RecentSearchStore.load]. An index that has
  /// never been warmed comes back empty and the sheet simply has no local rows
  /// until [warmUp] finishes.
  List<CatalogEntry> entries() {
    final String moduleId = Constant.session.getModuleId();
    final List<CatalogEntry>? held = _memory[moduleId];
    if (held != null) return held;

    final List<CatalogEntry> cached = _readCache();
    _memory[moduleId] = cached;
    return cached;
  }

  List<CatalogEntry> _readCache() {
    final String raw = Constant.session.getData(_cacheKey());
    if (raw.isEmpty) return const <CatalogEntry>[];
    try {
      final Object? decoded = json.decode(raw);
      if (decoded is! List) return const <CatalogEntry>[];
      return decoded
          .whereType<Map>()
          .map(
            (Map e) => CatalogEntry.fromJson(Map<String, dynamic>.from(e)),
          )
          .where((CatalogEntry e) => e.name.isNotEmpty)
          .toList(growable: false);
    } catch (_) {
      return const <CatalogEntry>[];
    }
  }

  /// Fetches categories and brands and replaces the index, once per module per
  /// app run.
  ///
  /// Never throws: a failed warm-up leaves whatever was cached from last launch
  /// in place, and the suggestion list degrades to the server's product matches
  /// alone. It is an accelerator, not a dependency.
  Future<void> warmUp({bool force = false}) async {
    final String moduleId = Constant.session.getModuleId();
    if (!force && _refreshed.contains(moduleId)) return;
    _refreshed.add(moduleId);

    final List<CatalogEntry> fetched = <CatalogEntry>[
      ...await _fetchCategories(),
      ...await _fetchBrands(),
    ];

    // A partial answer would silently shrink the index — a request that failed
    // must not look like "this module has no brands".
    if (fetched.isEmpty) return;

    _memory[moduleId] = fetched;
    Constant.session.setData(
      _cacheKey(),
      json.encode(
        fetched.map((CatalogEntry e) => e.toJson()).toList(growable: false),
      ),
      false,
    );
  }

  Future<List<CatalogEntry>> _fetchCategories() async {
    try {
      final Map<String, dynamic> response = await const ApiClient().request(
        apiName: ApiAndParams.apiCategories,
        params: <String, dynamic>{
          // "0" is the top of the tree; children need a request per parent.
          ApiAndParams.categoryId: "0",
          ApiAndParams.limit: "$_categoryLimit",
          ApiAndParams.offset: "0",
        },
      );
      return _entriesFrom(response, isBrand: false);
    } catch (_) {
      return const <CatalogEntry>[];
    }
  }

  Future<List<CatalogEntry>> _fetchBrands() async {
    try {
      final Map<String, dynamic> response = await const ApiClient().request(
        apiName: ApiAndParams.apiBrands,
        params: <String, dynamic>{
          // Brands are filtered by servable area, same as the brand list screen.
          ApiAndParams.latitude: Constant.session.getData(
            SessionManager.keyLatitude,
          ),
          ApiAndParams.longitude: Constant.session.getData(
            SessionManager.keyLongitude,
          ),
          ApiAndParams.limit: "$_brandLimit",
          ApiAndParams.offset: "0",
        },
      );
      return _entriesFrom(response, isBrand: true);
    } catch (_) {
      return const <CatalogEntry>[];
    }
  }

  /// Both endpoints answer with the same envelope, and both put the display
  /// name under `translations.name` with the admin's own `name` as fallback.
  List<CatalogEntry> _entriesFrom(
    Map<String, dynamic> response, {
    required bool isBrand,
  }) {
    if (response[ApiAndParams.status].toString() != "1") {
      return const <CatalogEntry>[];
    }
    final Object? rows = response[ApiAndParams.data];
    if (rows is! List) return const <CatalogEntry>[];

    return rows
        .whereType<Map>()
        .map((Map row) {
          final Object? translations = row['translations'];
          final String translated = translations is Map
              ? (translations['name']?.toString() ?? "")
              : "";
          return CatalogEntry(
            id: row['id']?.toString() ?? "",
            name: translated.isNotEmpty
                ? translated
                : (row['name']?.toString() ?? ""),
            imageUrl: row['image_url']?.toString() ?? "",
            isBrand: isBrand,
          );
        })
        .where((CatalogEntry e) => e.id.isNotEmpty && e.name.isNotEmpty)
        .toList(growable: false);
  }

  /// Index entries matching [query], best first, capped at [matchLimit] per
  /// kind.
  ///
  /// Ranking, in order: a name that starts with the query, then one where a
  /// later word starts with it ("fresh **mil**k"), then a bare substring. Ties
  /// go to the shorter name, which is almost always the more general category.
  /// Matching "mil" against "Milk" before "Buttermilk" is the whole reason this
  /// is ranked rather than filtered.
  List<SearchSuggestion> match(String query) {
    final String needle = query.trim().toLowerCase();
    if (needle.isEmpty) return const <SearchSuggestion>[];

    final List<({CatalogEntry entry, int rank})> scored =
        <({CatalogEntry entry, int rank})>[];
    for (final CatalogEntry entry in entries()) {
      final int rank = _rank(entry.name.toLowerCase(), needle);
      if (rank >= 0) scored.add((entry: entry, rank: rank));
    }

    scored.sort((a, b) {
      final int byRank = a.rank.compareTo(b.rank);
      if (byRank != 0) return byRank;
      final int byLength = a.entry.name.length.compareTo(b.entry.name.length);
      if (byLength != 0) return byLength;
      return a.entry.name.compareTo(b.entry.name);
    });

    // Capped per kind rather than overall, so a query matching thirty brands
    // cannot push the one matching category off the list.
    final List<SearchSuggestion> categories = <SearchSuggestion>[];
    final List<SearchSuggestion> brands = <SearchSuggestion>[];
    for (final ({CatalogEntry entry, int rank}) hit in scored) {
      final List<SearchSuggestion> bucket = hit.entry.isBrand
          ? brands
          : categories;
      if (bucket.length < matchLimit) bucket.add(hit.entry.toSuggestion());
      if (categories.length >= matchLimit && brands.length >= matchLimit) break;
    }
    return <SearchSuggestion>[...categories, ...brands];
  }

  /// 0 best, 2 worst, -1 for no match.
  static int _rank(String name, String needle) {
    if (name.startsWith(needle)) return 0;
    final int at = name.indexOf(needle);
    if (at < 0) return -1;
    // A match that begins a later word reads as intentional; one that begins
    // mid-word ("il" in "milk") is usually noise, so it ranks below.
    return name[at - 1] == ' ' ? 1 : 2;
  }
}
