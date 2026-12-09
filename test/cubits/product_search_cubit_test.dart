import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:project/cubits/productSearchCubit.dart';
import 'package:project/helper/utils/constant.dart';
import 'package:project/models/productList.dart';
import 'package:project/models/productListItem.dart';
import 'package:project/repositories/apiClient.dart';
import 'package:project/repositories/productSearchRepository.dart';

class MockProductSearchRepository extends Mock
    implements ProductSearchRepository {}

ProductListItem _item(String id) => ProductListItem(id: id, name: 'product $id');

ProductList _page({
  required int total,
  required int count,
  int from = 0,
  String minPrice = "0",
  String maxPrice = "0",
}) => ProductList(
  status: "1",
  message: "",
  total: "$total",
  totalMinPrice: minPrice,
  totalMaxPrice: maxPrice,
  brands: const <Brands>[],
  sizes: const <Sizes>[],
  data: <ProductListItem>[
    for (int i = from; i < from + count; i++) _item("$i"),
  ],
);

void main() {
  late MockProductSearchRepository repository;

  setUpAll(() => registerFallbackValue(CancelToken()));

  setUp(() => repository = MockProductSearchRepository());

  void stub(Future<ProductList> Function(Invocation) answer) {
    when(
      () => repository.search(
        query: any(named: 'query'),
        offset: any(named: 'offset'),
        limit: any(named: 'limit'),
        cancelToken: any(named: 'cancelToken'),
        applyFilters: any(named: 'applyFilters'),
      ),
    ).thenAnswer(answer);
  }

  ProductSearchCubit build() => ProductSearchCubit(repository);

  group('ProductSearchCubit', () {
    blocTest<ProductSearchCubit, ProductSearchState>(
      'a query goes loading then success',
      setUp: () => stub((_) async => _page(total: 2, count: 2)),
      build: build,
      act: (ProductSearchCubit cubit) => cubit.search('milk'),
      expect: () => <Matcher>[
        isA<ProductSearchLoading>().having((s) => s.query, 'query', 'milk'),
        isA<ProductSearchSuccess>()
            .having((s) => s.products, 'products', hasLength(2))
            .having((s) => s.hasMore, 'hasMore', isFalse)
            .having((s) => s.total, 'total', 2),
      ],
    );

    blocTest<ProductSearchCubit, ProductSearchState>(
      'a query the server has nothing for is empty, not a failure',
      setUp: () => stub((_) async => _page(total: 0, count: 0)),
      build: build,
      act: (ProductSearchCubit cubit) => cubit.search('asdfgh'),
      expect: () => <Matcher>[
        isA<ProductSearchLoading>(),
        isA<ProductSearchEmpty>().having((s) => s.query, 'query', 'asdfgh'),
      ],
    );

    blocTest<ProductSearchCubit, ProductSearchState>(
      'a whitespace query goes back to idle without asking the server',
      build: build,
      act: (ProductSearchCubit cubit) => cubit.search('   '),
      expect: () => <Matcher>[isA<ProductSearchIdle>()],
      verify: (_) => verifyNever(
        () => repository.search(
          query: any(named: 'query'),
          offset: any(named: 'offset'),
          limit: any(named: 'limit'),
          cancelToken: any(named: 'cancelToken'),
          applyFilters: any(named: 'applyFilters'),
        ),
      ),
    );

    blocTest<ProductSearchCubit, ProductSearchState>(
      'hasMore is set while the server holds more than was returned',
      setUp: () => stub((_) async => _page(total: 25, count: 10)),
      build: build,
      act: (ProductSearchCubit cubit) => cubit.search('milk'),
      expect: () => <Matcher>[
        isA<ProductSearchLoading>(),
        isA<ProductSearchSuccess>().having((s) => s.hasMore, 'hasMore', isTrue),
      ],
    );

    blocTest<ProductSearchCubit, ProductSearchState>(
      'loadMore appends the next page instead of replacing the first',
      setUp: () => stub((Invocation call) async {
        final int offset = call.namedArguments[#offset] as int;
        return _page(total: 25, count: 10, from: offset);
      }),
      build: build,
      act: (ProductSearchCubit cubit) async {
        await cubit.search('milk');
        await cubit.loadMore();
      },
      expect: () => <Matcher>[
        isA<ProductSearchLoading>(),
        isA<ProductSearchSuccess>().having(
          (s) => s.products,
          'products',
          hasLength(10),
        ),
        // The grid stays on screen while the page loads — that is what
        // isLoadingMore on the success state is for.
        isA<ProductSearchSuccess>()
            .having((s) => s.products, 'products', hasLength(10))
            .having((s) => s.isLoadingMore, 'isLoadingMore', isTrue),
        isA<ProductSearchSuccess>()
            .having((s) => s.products, 'products', hasLength(20))
            .having((s) => s.isLoadingMore, 'isLoadingMore', isFalse),
      ],
    );

    blocTest<ProductSearchCubit, ProductSearchState>(
      'loadMore is ignored once everything has been loaded',
      setUp: () => stub((_) async => _page(total: 2, count: 2)),
      build: build,
      act: (ProductSearchCubit cubit) async {
        await cubit.search('milk');
        await cubit.loadMore();
      },
      expect: () => <Matcher>[
        isA<ProductSearchLoading>(),
        isA<ProductSearchSuccess>(),
      ],
    );

    blocTest<ProductSearchCubit, ProductSearchState>(
      'a transport failure surfaces its message',
      setUp: () =>
          stub((_) async => throw const ApiException("boom", statusCode: 500)),
      build: build,
      act: (ProductSearchCubit cubit) => cubit.search('milk'),
      expect: () => <Matcher>[
        isA<ProductSearchLoading>(),
        isA<ProductSearchFailure>().having((s) => s.message, 'message', 'boom'),
      ],
    );

    blocTest<ProductSearchCubit, ProductSearchState>(
      'a page that fails to append leaves the pages already shown alone',
      setUp: () {
        bool first = true;
        stub((_) async {
          if (first) {
            first = false;
            return _page(total: 25, count: 10);
          }
          throw const ApiException("boom");
        });
      },
      build: build,
      act: (ProductSearchCubit cubit) async {
        await cubit.search('milk');
        await cubit.loadMore();
      },
      expect: () => <Matcher>[
        isA<ProductSearchLoading>(),
        isA<ProductSearchSuccess>(),
        isA<ProductSearchSuccess>().having(
          (s) => s.isLoadingMore,
          'isLoadingMore',
          isTrue,
        ),
        // Not a failure state: twenty results do not vanish because the
        // twenty-first page timed out.
        isA<ProductSearchSuccess>()
            .having((s) => s.products, 'products', hasLength(10))
            .having((s) => s.isLoadingMore, 'isLoadingMore', isFalse),
      ],
    );

    // The filter sheet has nowhere else to read its price slider bounds from,
    // so losing them on page two would silently reset the slider to 0–0.
    blocTest<ProductSearchCubit, ProductSearchState>(
      'price bounds come off page one and survive paging',
      setUp: () => stub((Invocation call) async {
        final int offset = call.namedArguments[#offset] as int;
        return _page(
          total: 25,
          count: 10,
          from: offset,
          minPrice: offset == 0 ? "20" : "0",
          maxPrice: offset == 0 ? "480" : "0",
        );
      }),
      build: build,
      act: (ProductSearchCubit cubit) async {
        await cubit.search('milk');
        await cubit.loadMore();
      },
      expect: () => <Matcher>[
        isA<ProductSearchLoading>(),
        isA<ProductSearchSuccess>()
            .having((s) => s.minPrice, 'minPrice', 20)
            .having((s) => s.maxPrice, 'maxPrice', 480),
        isA<ProductSearchSuccess>().having(
          (s) => s.isLoadingMore,
          'isLoadingMore',
          isTrue,
        ),
        isA<ProductSearchSuccess>()
            .having((s) => s.minPrice, 'minPrice', 20)
            .having((s) => s.maxPrice, 'maxPrice', 480),
      ],
    );

    blocTest<ProductSearchCubit, ProductSearchState>(
      'clear drops back to idle',
      setUp: () => stub((_) async => _page(total: 2, count: 2)),
      build: build,
      act: (ProductSearchCubit cubit) async {
        await cubit.search('milk');
        cubit.clear();
      },
      expect: () => <Matcher>[
        isA<ProductSearchLoading>(),
        isA<ProductSearchSuccess>(),
        isA<ProductSearchIdle>(),
      ],
    );

    // The reason this cubit exists. The old provider appended whichever
    // response landed last, so typing quickly could leave the grid showing the
    // results of a query the user had already typed past.
    test('a superseded response never reaches the state', () async {
      final Completer<ProductList> slow = Completer<ProductList>();
      stub((Invocation call) {
        final String query = call.namedArguments[#query] as String;
        if (query == 'mil') return slow.future;
        return Future<ProductList>.value(_page(total: 1, count: 1));
      });

      final ProductSearchCubit cubit = build();
      final List<ProductSearchState> seen = <ProductSearchState>[];
      final StreamSubscription<ProductSearchState> sub = cubit.stream.listen(
        seen.add,
      );

      // "mil" is in flight and will answer late; "milk" supersedes it.
      unawaited(cubit.search('mil'));
      await cubit.search('milk');

      // The abandoned request answers now, out of order.
      slow.complete(_page(total: 99, count: 3));
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state, isA<ProductSearchSuccess>());
      expect((cubit.state as ProductSearchSuccess).query, 'milk');
      expect((cubit.state as ProductSearchSuccess).total, 1);
      // And it did not sneak in as an intermediate emission either.
      expect(
        seen.whereType<ProductSearchSuccess>().where((s) => s.total == 99),
        isEmpty,
      );

      await sub.cancel();
      await cubit.close();
    });

    test('each search asks for one page at the configured size', () async {
      stub((_) async => _page(total: 2, count: 2));
      final ProductSearchCubit cubit = build();
      await cubit.search('milk');

      final VerificationResult call = verify(
        () => repository.search(
          query: captureAny(named: 'query'),
          offset: captureAny(named: 'offset'),
          limit: captureAny(named: 'limit'),
          cancelToken: any(named: 'cancelToken'),
          applyFilters: any(named: 'applyFilters'),
        ),
      )..called(1);

      expect(call.captured, <Object>[
        'milk',
        0,
        Constant.defaultDataLoadLimitAtOnce,
      ]);
      await cubit.close();
    });
  });
}
