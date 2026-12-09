import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:project/cubits/searchSuggestionCubit.dart';
import 'package:project/models/productList.dart';
import 'package:project/models/productListItem.dart';
import 'package:project/models/searchSuggestion.dart';
import 'package:project/repositories/productSearchRepository.dart';
import 'package:project/repositories/recentSearchStore.dart';
import 'package:project/repositories/searchCatalogRepository.dart';

class MockProductSearchRepository extends Mock
    implements ProductSearchRepository {}

class MockSearchCatalogRepository extends Mock
    implements SearchCatalogRepository {}

class MockRecentSearchStore extends Mock implements RecentSearchStore {}

ProductList _page(int count) => ProductList(
  status: "1",
  message: "",
  total: "$count",
  totalMinPrice: "0",
  totalMaxPrice: "0",
  brands: const <Brands>[],
  sizes: const <Sizes>[],
  data: <ProductListItem>[
    for (int i = 0; i < count; i++) ProductListItem(id: "$i", name: "product $i"),
  ],
);

/// Long enough for the debounce to elapse and the stubbed future to resolve.
Future<void> settle() =>
    Future<void>.delayed(SearchSuggestionCubit.debounce + const Duration(milliseconds: 60));

void main() {
  late MockProductSearchRepository repository;
  late MockSearchCatalogRepository catalog;
  late MockRecentSearchStore recents;

  setUpAll(() => registerFallbackValue(CancelToken()));

  setUp(() {
    repository = MockProductSearchRepository();
    catalog = MockSearchCatalogRepository();
    recents = MockRecentSearchStore();

    when(() => recents.load()).thenReturn(const <String>[]);
    when(() => catalog.match(any())).thenReturn(const <SearchSuggestion>[]);
    when(
      () => repository.search(
        query: any(named: 'query'),
        offset: any(named: 'offset'),
        limit: any(named: 'limit'),
        cancelToken: any(named: 'cancelToken'),
        applyFilters: any(named: 'applyFilters'),
      ),
    ).thenAnswer((_) async => _page(2));
  });

  SearchSuggestionCubit build() => SearchSuggestionCubit(
    searchRepository: repository,
    catalog: catalog,
    recents: recents,
  );

  List<String> queriesAskedFor() =>
      verify(
        () => repository.search(
          query: captureAny(named: 'query'),
          offset: any(named: 'offset'),
          limit: any(named: 'limit'),
          cancelToken: any(named: 'cancelToken'),
          applyFilters: any(named: 'applyFilters'),
        ),
      ).captured.cast<String>();

  group('SearchSuggestionCubit', () {
    test('starts on the stored recents', () {
      when(() => recents.load()).thenReturn(const <String>['milk']);
      final SearchSuggestionCubit cubit = build();
      expect(cubit.state, isA<SearchSuggestionRecents>());
      expect(
        (cubit.state as SearchSuggestionRecents).recents,
        <String>['milk'],
      );
      cubit.close();
    });

    // The bug this rewrite exists for. The old screen guarded its debounce with
    // `edtSearch.text.length != searchedTextLength`, so replacing a query with
    // a different one of the same length fired nothing at all: type "milk",
    // clear it, type "corn", and the milk results just sat there.
    test('a same-length replacement query is still searched', () async {
      final SearchSuggestionCubit cubit = build();

      cubit.queryChanged('milk');
      await settle();
      cubit.queryChanged('corn');
      await settle();

      expect(queriesAskedFor(), <String>['milk', 'corn']);
      await cubit.close();
    });

    test('local matches are on the state before the network is asked',
        () async {
      when(() => catalog.match('mil')).thenReturn(<SearchSuggestion>[
        const CategorySuggestion(id: '1', name: 'Milk'),
      ]);
      final SearchSuggestionCubit cubit = build();

      cubit.queryChanged('mil');
      // No await: this is the same turn the keystroke arrived in.
      final SearchSuggestionState immediate = cubit.state;
      expect(immediate, isA<SearchSuggestionResults>());
      final SearchSuggestionResults results =
          immediate as SearchSuggestionResults;
      expect(results.local, hasLength(1));
      expect(results.local.single.label, 'Milk');
      expect(results.products, isEmpty);
      expect(results.isLoadingProducts, isTrue);
      verifyNever(
        () => repository.search(
          query: any(named: 'query'),
          offset: any(named: 'offset'),
          limit: any(named: 'limit'),
          cancelToken: any(named: 'cancelToken'),
          applyFilters: any(named: 'applyFilters'),
        ),
      );

      await settle();
      expect(
        (cubit.state as SearchSuggestionResults).products,
        hasLength(2),
      );
      await cubit.close();
    });

    test('typing quickly collapses to a single request', () async {
      final SearchSuggestionCubit cubit = build();

      cubit.queryChanged('m');
      cubit.queryChanged('mi');
      cubit.queryChanged('mil');
      cubit.queryChanged('milk');
      await settle();

      // Four keystrokes, one request, for the finished word.
      expect(queriesAskedFor(), <String>['milk']);
      await cubit.close();
    });

    test('clearing the field returns to recents', () async {
      when(() => recents.load()).thenReturn(const <String>['bread']);
      final SearchSuggestionCubit cubit = build();

      cubit.queryChanged('milk');
      expect(cubit.state, isA<SearchSuggestionResults>());
      cubit.queryChanged('');
      expect(cubit.state, isA<SearchSuggestionRecents>());
      expect(
        (cubit.state as SearchSuggestionRecents).recents,
        <String>['bread'],
      );
      await cubit.close();
    });

    test('recents matching the typed text are offered, exact one excluded',
        () async {
      when(
        () => recents.load(),
      ).thenReturn(const <String>['milkshake', 'milk', 'bread']);
      final SearchSuggestionCubit cubit = build();

      cubit.queryChanged('milk');
      final SearchSuggestionResults results =
          cubit.state as SearchSuggestionResults;
      // "milk" itself is not a hint when it is already fully typed.
      expect(
        results.recents.map((SearchSuggestion e) => e.label),
        <String>['milkshake'],
      );
      await cubit.close();
    });

    test('a failed product fetch keeps the local rows and stops the spinner',
        () async {
      when(() => catalog.match('mil')).thenReturn(<SearchSuggestion>[
        const CategorySuggestion(id: '1', name: 'Milk'),
      ]);
      when(
        () => repository.search(
          query: any(named: 'query'),
          offset: any(named: 'offset'),
          limit: any(named: 'limit'),
          cancelToken: any(named: 'cancelToken'),
          applyFilters: any(named: 'applyFilters'),
        ),
      ).thenThrow(Exception('offline'));

      final SearchSuggestionCubit cubit = build();
      cubit.queryChanged('mil');
      await settle();

      final SearchSuggestionResults results =
          cubit.state as SearchSuggestionResults;
      expect(results.isLoadingProducts, isFalse);
      expect(results.local, hasLength(1));
      await cubit.close();
    });

    test('suggestions ignore the results grid filters', () async {
      final SearchSuggestionCubit cubit = build();
      cubit.queryChanged('milk');
      await settle();

      verify(
        () => repository.search(
          query: any(named: 'query'),
          offset: 0,
          limit: SearchSuggestionCubit.productLimit,
          cancelToken: any(named: 'cancelToken'),
          applyFilters: false,
        ),
      ).called(1);
      await cubit.close();
    });

    test('remember stores the query and refreshes the recents row', () {
      final SearchSuggestionCubit cubit = build();
      when(() => recents.load()).thenReturn(const <String>['milk']);

      cubit.remember('milk');

      verify(() => recents.add('milk')).called(1);
      expect(
        (cubit.state as SearchSuggestionRecents).recents,
        <String>['milk'],
      );
      cubit.close();
    });

    test('clearRecents empties the row', () {
      when(() => recents.load()).thenReturn(const <String>['milk']);
      final SearchSuggestionCubit cubit = build();
      when(() => recents.load()).thenReturn(const <String>[]);

      cubit.clearRecents();

      verify(() => recents.clear()).called(1);
      expect((cubit.state as SearchSuggestionRecents).recents, isEmpty);
      cubit.close();
    });
  });
}

