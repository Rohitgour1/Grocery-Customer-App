import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:project/helper/sessionManager.dart';
import 'package:project/helper/utils/constant.dart';
import 'package:project/models/searchSuggestion.dart';
import 'package:project/repositories/searchCatalogRepository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Ranking of the on-device index. No network here — the index is seeded
/// through the same cache the warm-up writes, which is also how it behaves on
/// a cold launch.
void main() {
  const SearchCatalogRepository catalog = SearchCatalogRepository();

  Future<void> seed(List<CatalogEntry> entries) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    Constant.session = SessionManager(
      prefs: await SharedPreferences.getInstance(),
    );
    Constant.session.setData(
      "${SessionManager.keySearchCatalog}_${Constant.session.getModuleId()}",
      json.encode(entries.map((CatalogEntry e) => e.toJson()).toList()),
      false,
    );
  }

  CatalogEntry category(String name) =>
      CatalogEntry(id: name, name: name, imageUrl: "", isBrand: false);
  CatalogEntry brand(String name) =>
      CatalogEntry(id: name, name: name, imageUrl: "", isBrand: true);

  List<String> labels(List<SearchSuggestion> items) =>
      items.map((SearchSuggestion e) => e.label).toList();

  setUp(() async {
    // Every test seeds its own index; this clears the static memo between them.
    await seed(const <CatalogEntry>[]);
    SearchCatalogRepository.reset();
  });

  test('an empty query matches nothing', () async {
    await seed(<CatalogEntry>[category('Milk')]);
    SearchCatalogRepository.reset();
    expect(catalog.match('   '), isEmpty);
  });

  test('an unwarmed index matches nothing rather than throwing', () {
    expect(catalog.match('milk'), isEmpty);
  });

  test('matching is case-insensitive', () async {
    await seed(<CatalogEntry>[category('Dairy')]);
    SearchCatalogRepository.reset();
    expect(labels(catalog.match('DAI')), <String>['Dairy']);
  });

  test('a name starting with the query outranks one merely containing it',
      () async {
    await seed(<CatalogEntry>[category('Buttermilk'), category('Milk')]);
    SearchCatalogRepository.reset();
    // The whole reason this is ranked and not filtered: "mil" means Milk.
    expect(labels(catalog.match('mil')), <String>['Milk', 'Buttermilk']);
  });

  test('a later word starting with the query outranks a mid-word hit',
      () async {
    await seed(<CatalogEntry>[category('Buttermilk'), category('Fresh Milk')]);
    SearchCatalogRepository.reset();
    expect(labels(catalog.match('mil')), <String>['Fresh Milk', 'Buttermilk']);
  });

  test('ties go to the shorter name', () async {
    await seed(<CatalogEntry>[
      category('Milkshake Powder'),
      category('Milk'),
    ]);
    SearchCatalogRepository.reset();
    expect(labels(catalog.match('milk')).first, 'Milk');
  });

  test('categories and brands are capped separately', () async {
    await seed(<CatalogEntry>[
      for (int i = 0; i < 6; i++) brand('Brand milk $i'),
      category('Milk'),
    ]);
    SearchCatalogRepository.reset();

    final List<SearchSuggestion> hits = catalog.match('milk');
    // Without a per-kind cap the six brands would fill the list and the one
    // category the user almost certainly meant would not appear at all.
    expect(hits.whereType<CategorySuggestion>(), hasLength(1));
    expect(
      hits.whereType<BrandSuggestion>(),
      hasLength(SearchCatalogRepository.matchLimit),
    );
    // Categories are listed before brands.
    expect(hits.first, isA<CategorySuggestion>());
  });

  test('non-matching entries are left out', () async {
    await seed(<CatalogEntry>[category('Milk'), category('Bread')]);
    SearchCatalogRepository.reset();
    expect(labels(catalog.match('milk')), <String>['Milk']);
  });

  test('a corrupt cache reads as an empty index', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    Constant.session = SessionManager(
      prefs: await SharedPreferences.getInstance(),
    );
    Constant.session.setData(
      "${SessionManager.keySearchCatalog}_${Constant.session.getModuleId()}",
      'not json',
      false,
    );
    SearchCatalogRepository.reset();
    expect(catalog.match('milk'), isEmpty);
  });

  test('the index is scoped per module', () async {
    await seed(<CatalogEntry>[category('Dairy')]);
    SearchCatalogRepository.reset();
    expect(catalog.match('dai'), hasLength(1));

    Constant.session.setModuleId("2", isRefresh: false);
    // Pharmacy has its own catalogue; grocery's must not leak into it.
    expect(catalog.match('dai'), isEmpty);
  });
}
