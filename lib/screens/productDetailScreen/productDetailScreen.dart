import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:project/features/deep_link/deep_link_aware_mixin.dart';
import 'package:project/features/deep_link/deep_link_handler.dart';
import 'package:project/features/deep_link/deep_link_target.dart';
import 'package:project/helper/utils/generalImports.dart';
import 'package:project/helper/utils/analyticsHelper.dart';

class ProductDetailScreen extends StatefulWidget {
  final String? title;
  final String id;
  final ProductListItem? productListItem;
  final String? from;
  final String? heroTag;

  const ProductDetailScreen({
    Key? key,
    this.title,
    required this.id,
    this.productListItem,
    this.from,
    this.heroTag,
  }) : super(key: key);

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen>
    with DeepLinkAware<ProductDetailScreen, ProductLink> {
  ScrollController scrollController = ScrollController();

  /// The product currently on screen. Starts as the one the route named, and
  /// changes when a product link arrives while this screen is already open -
  /// see [createDeepLinkHandler].
  late String _productId = widget.id;

  @override
  DeepLinkHandler<ProductLink> createDeepLinkHandler() =>
      ProductLinkHandler(onProduct: _openProduct);

  /// Reloads in place instead of pushing another product screen.
  ///
  /// Three shared products opened one after another used to leave three
  /// identical screens stacked, so getting back to the catalogue meant three
  /// back presses. Same product tapped twice does nothing.
  void _openProduct(String idOrSlug) {
    if (idOrSlug == _productId) return;
    setState(() => _productId = idOrSlug);
    scrollController.hasClients ? scrollController.jumpTo(0) : null;
    _load();
  }

  scrollListener() {
    // _scrollController detects weather screen scroll done 30% or scrolled more then 600px then bottom add to cart button will be visible
    if (scrollController.position.pixels > 600) {
      if (mounted) {
        context.read<ProductDetailProvider>().changeVisibility(true);
      }
    } else {
      if (mounted) {
        context.read<ProductDetailProvider>().changeVisibility(false);
      }
    }
  }

  @override
  void initState() {
    super.initState();
    // Optimistically pre-load existing product data immediately for instant 0ms rendering
    final provider = context.read<ProductDetailProvider>();
    if (widget.productListItem != null && !provider.isPreLoaded) {
      provider.setInitialProductData(widget.productListItem!, notify: false);
    }

    //fetch productList from api
    scrollController.addListener(scrollListener);
    _load();
  }

  /// Fetches everything this screen shows for [_productId].
  ///
  /// Split out of `initState` so a deep link landing on an open product screen
  /// can run it again for a different product. The optimistic pre-load stays in
  /// `initState`: it seeds from the list item this route was pushed with, which
  /// a later link does not have.
  void _load() {
    // fetch full product details from api in background
    Future.delayed(Duration.zero).then((value) async {
      if (!mounted) return;
      try {
        Map<String, String> params = await Constant.getProductsDefaultParams();
        if (!mounted) return;

        if (widget.from == "barcode") {
          params[ApiAndParams.barcode] = _productId;
        } else if (RegExp(r'^\d+$').hasMatch(_productId)) {
          params[ApiAndParams.id] = _productId;
        } else {
          params[ApiAndParams.slug] = _productId;
        }

        final bool isSilent = widget.productListItem != null;

        await context.read<RatingListProvider>().getRatingApiProvider(
          params: {ApiAndParams.productId: _productId},
          context: context,
          limit: "5",
        );
        if (!mounted) return;

        await context.read<RatingListProvider>().getRatingImagesApiProvider(
          params: {ApiAndParams.productId: _productId},
          limit: "5",
          context: context,
        );
        if (!mounted) return;

        await context.read<ProductDetailProvider>().getProductDetailProvider(
          context: context,
          params: params,
          isSilent: isSilent,
        );
        if (!mounted) return;

        // Log product view analytics
        final productProvider = context.read<ProductDetailProvider>();
        if (productProvider.productDetailState == ProductDetailState.loaded &&
            productProvider.productData.variants.isNotEmpty) {
          final product = productProvider.productData;
          final variant = product.variants.first;
          AnalyticsHelper.logViewProduct(
            productId: product.id,
            productName: product.name,
            category: product.categoryName,
            price:
                double.tryParse(
                  variant.discountedPrice.isNotEmpty
                      ? variant.discountedPrice
                      : variant.price,
                ) ??
                0.0,
          );
        }

        // Add product to recently visited
        if (Constant.session.isUserLoggedIn()) {
          await context
              .read<AddRecentlyVisitedProvider>()
              .addRecentlyVisitedProduct(
                context: context,
                params: {ApiAndParams.productId: _productId},
              );
        }
      } catch (_) {}
    });
  }

  @override
  dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<SelectedVariantItemProvider>(
      create: (context) => SelectedVariantItemProvider(),
      child: Scaffold(
        appBar: ProductDetailAppBar(productListItem: widget.productListItem),
        body: Stack(
          fit: StackFit.expand,
          children: [
            Consumer<ProductDetailProvider>(
              builder: (context, productDetailProvider, child) {
                if (productDetailProvider.productDetailState ==
                    ProductDetailState.loaded) {
                  return BlocProvider<AddonSelectionCubit>(
                    // Pre-loaded flag is in the key: the placeholder has no
                    // add-ons, so the cubit is rebuilt when the real ones land.
                    key: ValueKey(
                      "addons_${productDetailProvider.productDetail.data.id}"
                      "_${productDetailProvider.isPreLoaded ? "pre" : "full"}",
                    ),
                    create: (_) => AddonSelectionCubit(
                      groups:
                          productDetailProvider.productDetail.data.addonGroups,
                    ),
                    child: Stack(
                    children: [
                      Column(
                        children: [
                          Expanded(
                            child: SingleChildScrollView(
                              physics: const ClampingScrollPhysics(),
                              controller: scrollController,
                              child: ProductDetailWidget(
                                context: context,
                                product:
                                    productDetailProvider.productDetail.data,
                                heroTag: widget.heroTag,
                              ),
                            ),
                          ),
                          // Always visible: the selected variant's price lives
                          // here now, so it must never scroll away.
                          ProductDetailActionBar(
                            product: productDetailProvider.productData,
                          ),
                        ],
                      ),
                      // Figma 1985:9234 — floats over the page, 16 above the
                      // action bar, and hides itself when the cart is empty.
                      // Only in the loaded branch: the other three have no
                      // action bar, so it would hover over nothing.
                      PositionedDirectional(
                        start: 0,
                        end: 0,
                        bottom:
                            ProductDetailActionBar.cartedHeight +
                            MediaQuery.viewPaddingOf(context).bottom,
                        child: CartOverlay(
                          bottomGap: 16,
                          scrollController: scrollController,
                        ),
                      ),
                    ],
                    ),
                  );
                } else if (productDetailProvider.productDetailState ==
                      ProductDetailState.loading ||
                  productDetailProvider.productDetailState ==
                      ProductDetailState.initial) {
                return _buildLoadingState(context);
              } else if (productDetailProvider.productDetailState ==
                  ProductDetailState.error) {
                return DefaultBlankItemMessageScreen(
                  title: getTranslatedValue(context, oopsLabel),
                  description: getTranslatedValue(
                    context,
                    productUnavailableLabel,
                  ),
                  image: AppAssets.noProductIcon,
                  buttonTitle: getTranslatedValue(context, goBackLabel),
                  callback: () {
                    Navigator.pop(context);
                  },
                );
              } else {
                return NoInternetConnectionScreen(
                  height: context.height * 0.65,
                  message: productDetailProvider.message,
                  callback: () async {
                    if (mounted) {
                      try {
                        Map<String, String> params =
                            await Constant.getProductsDefaultParams();
                        params[ApiAndParams.id] = widget.id;

                        context
                            .read<RatingListProvider>()
                            .getRatingApiProvider(
                              params: {
                                ApiAndParams.productId: widget.id.toString(),
                              },
                              context: context,
                              limit: "5",
                            )
                            .then((value) async {
                              context
                                  .read<RatingListProvider>()
                                  .getRatingImagesApiProvider(
                                    params: {
                                      ApiAndParams.productId: widget.id
                                          .toString(),
                                    },
                                    limit: "5",
                                    context: context,
                                  )
                                  .then(
                                    (value) async => await context
                                        .read<ProductDetailProvider>()
                                        .getProductDetailProvider(
                                          context: context,
                                          params: params,
                                        ),
                                  );
                            });
                      } catch (_) {}
                    }
                  },
                );
              }
            },
          ),
          // The CartOverlay is mounted inside the loaded branch above rather
          // than here, so it can be placed relative to the action bar instead
          // of the screen's bottom edge.
        ],
      ),
    ),
  );
}

  Widget _buildLoadingState(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Product image shown immediately for Hero animation
          if (widget.productListItem?.imageUrl != null &&
              widget.productListItem!.imageUrl!.isNotEmpty)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                start: 10,
                top: 10,
                end: 10,
              ),
              child: Hero(
                tag: widget.heroTag ?? 'product-${widget.id}',
                child: ClipRRect(
                  borderRadius: Constant.borderRadius10,
                  clipBehavior: Clip.antiAliasWithSaveLayer,
                  child: setNetworkImg(
                    // Fit, not crop — see [ProductImagesSection].
                    boxFit: BoxFit.contain,
                    image: widget.productListItem!.imageUrl!,
                    height: context.width - 20,
                    width: context.width - 20,
                  ),
                ),
              ),
            )
          else
            CustomShimmer(
              height: context.width - 20,
              width: context.width - 20,
              borderRadius: 10,
              margin: const EdgeInsetsDirectional.only(
                start: 10,
                top: 10,
                end: 10,
              ),
            ),
          // Shimmer for title
          CustomShimmer(
            height: 20,
            width: context.width * 0.6,
            borderRadius: 6,
            margin: const EdgeInsetsDirectional.only(
              start: 12,
              top: 16,
              end: 12,
            ),
          ),
          // Shimmer for subtitle / brand
          CustomShimmer(
            height: 14,
            width: context.width * 0.4,
            borderRadius: 6,
            margin: const EdgeInsetsDirectional.only(
              start: 12,
              top: 8,
              end: 12,
            ),
          ),
          // Shimmer for price row
          CustomShimmer(
            height: 24,
            width: context.width * 0.5,
            borderRadius: 6,
            margin: const EdgeInsetsDirectional.only(
              start: 12,
              top: 14,
              end: 12,
            ),
          ),
          // Shimmer for variant selector
          CustomShimmer(
            height: 44,
            width: context.width - 24,
            borderRadius: 8,
            margin: const EdgeInsetsDirectional.only(
              start: 12,
              top: 14,
              end: 12,
            ),
          ),
          // Shimmer for description lines
          ...List.generate(
            4,
            (i) => CustomShimmer(
              height: 12,
              width: i == 3 ? context.width * 0.5 : context.width - 24,
              borderRadius: 6,
              margin: EdgeInsetsDirectional.only(
                start: 12,
                top: i == 0 ? 20 : 8,
                end: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
