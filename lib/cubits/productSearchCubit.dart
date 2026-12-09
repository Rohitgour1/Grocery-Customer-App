import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart' show Cubit;
import 'package:project/helper/utils/generalImports.dart';
import 'package:project/repositories/apiClient.dart';
sealed class ProductSearchState {
  const ProductSearchState();
}
final class ProductSearchIdle extends ProductSearchState {
  const ProductSearchIdle();
}
final class ProductSearchLoading extends ProductSearchState {
  const ProductSearchLoading(this.query);
  final String query;
}
final class ProductSearchSuccess extends ProductSearchState {
  const ProductSearchSuccess({
    required this.query,
    required this.products,
    required this.hasMore,
    required this.total,
    this.sizes = const <Sizes>[],
    this.minPrice = 0,
    this.maxPrice = 0,
    this.isLoadingMore = false,
  });
  final String query;
  final List<ProductListItem> products;
  final bool hasMore;
  final int total;
  final List<Sizes> sizes;
  final double minPrice;
  final double maxPrice;
  final bool isLoadingMore;
  ProductSearchSuccess copyWith({
    List<ProductListItem>? products,
    bool? hasMore,
    int? total,
    bool? isLoadingMore,
  }) => ProductSearchSuccess(
    query: query,
    products: products ?? this.products,
    hasMore: hasMore ?? this.hasMore,
    total: total ?? this.total,
    sizes: sizes,
    minPrice: minPrice,
    maxPrice: maxPrice,
    isLoadingMore: isLoadingMore ?? this.isLoadingMore,
  );
}
final class ProductSearchEmpty extends ProductSearchState {
  const ProductSearchEmpty(this.query);
  final String query;
}
final class ProductSearchFailure extends ProductSearchState {
  const ProductSearchFailure(this.message);
  final String message;
}
class ProductSearchCubit extends Cubit<ProductSearchState> {
  ProductSearchCubit(this._repository) : super(const ProductSearchIdle());
  final ProductSearchRepository _repository;
  String _query = "";
  int _offset = 0;
  CancelToken? _inFlight;
  int _sequence = 0;
  String get query => _query;
  Future<void> search(String query) {
    _query = query.trim();
    _offset = 0;
    if (_query.isEmpty) {
      _cancelInFlight();
      _sequence++;
      emit(const ProductSearchIdle());
      return Future<void>.value();
    }
    emit(ProductSearchLoading(_query));
    return _fetch(isFirstPage: true);
  }
  Future<void> reload() {
    if (_query.isEmpty) return Future<void>.value();
    _offset = 0;
    emit(ProductSearchLoading(_query));
    return _fetch(isFirstPage: true);
  }
  Future<void> loadMore() {
    final ProductSearchState current = state;
    if (current is! ProductSearchSuccess ||
        !current.hasMore ||
        current.isLoadingMore) {
      return Future<void>.value();
    }
    emit(current.copyWith(isLoadingMore: true));
    return _fetch(isFirstPage: false);
  }
  void clear() {
    _cancelInFlight();
    _sequence++;
    _query = "";
    _offset = 0;
    emit(const ProductSearchIdle());
  }
  Future<void> _fetch({required bool isFirstPage}) async {
    _cancelInFlight();
    final CancelToken token = CancelToken();
    _inFlight = token;
    final int sequence = ++_sequence;
    final String query = _query;
    try {
      final ProductList page = await _repository.search(
        query: query,
        offset: _offset,
        limit: Constant.defaultDataLoadLimitAtOnce,
        cancelToken: token,
      );
      if (isClosed || sequence != _sequence) return;
      final int total = int.tryParse(page.total) ?? 0;
      final List<ProductListItem> products = <ProductListItem>[
        if (!isFirstPage) ...switch (state) {
          ProductSearchSuccess(:final List<ProductListItem> products) =>
            products,
          _ => const <ProductListItem>[],
        },
        ...page.data,
      ];
      if (products.isEmpty) {
        emit(ProductSearchEmpty(query));
        return;
      }
      _offset = products.length;
      emit(
        ProductSearchSuccess(
          query: query,
          products: products,
          hasMore: total > products.length,
          total: total,
          sizes: isFirstPage
              ? (page.sizes ?? const <Sizes>[])
              : switch (state) {
                  ProductSearchSuccess(:final List<Sizes> sizes) => sizes,
                  _ => const <Sizes>[],
                },
          minPrice: isFirstPage
              ? (double.tryParse(page.totalMinPrice) ?? 0)
              : switch (state) {
                  ProductSearchSuccess(:final double minPrice) => minPrice,
                  _ => 0,
                },
          maxPrice: isFirstPage
              ? (double.tryParse(page.totalMaxPrice) ?? 0)
              : switch (state) {
                  ProductSearchSuccess(:final double maxPrice) => maxPrice,
                  _ => 0,
                },
        ),
      );
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) return;
      _emitFailure(sequence, e.message ?? Constant.somethingWentWrong);
    } on ApiException catch (e) {
      _emitFailure(sequence, e.message);
    } catch (e) {
      _emitFailure(sequence, e.toString());
    } finally {
      if (identical(_inFlight, token)) _inFlight = null;
    }
  }
  void _emitFailure(int sequence, String message) {
    if (isClosed || sequence != _sequence) return;
    final ProductSearchState current = state;
    if (current is ProductSearchSuccess) {
      emit(current.copyWith(isLoadingMore: false));
      return;
    }
    emit(ProductSearchFailure(message));
  }
  void _cancelInFlight() {
    _inFlight?.cancel("superseded");
    _inFlight = null;
  }
  @override
  Future<void> close() {
    _cancelInFlight();
    return super.close();
  }
}