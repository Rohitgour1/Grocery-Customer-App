import 'package:project/features/deep_link/deep_link_target.dart';
import 'package:project/helper/utils/generalImports.dart';

/// Product detail — "Top App Bar" (Figma node 138:3515).
///
/// Three 48pt circular buttons on the subtle surface: back at the start, then
/// favourite and share at the end. The design carries a title slot between
/// them, but it is hidden on this screen — the product name lives in the header
/// section below the gallery — so the row is just the two clusters.
class ProductDetailAppBar extends StatefulWidget
    implements PreferredSizeWidget {
  /// Passed through to the favourite toggle so the wishlist provider updates the
  /// same item the listing pushed, rather than a copy rebuilt from the detail.
  final ProductListItem? productListItem;

  const ProductDetailAppBar({super.key, this.productListItem});

  /// Figma height: 48pt buttons inside 8pt vertical padding.
  static const double height = 64;

  @override
  Size get preferredSize => const Size.fromHeight(height);

  @override
  State<ProductDetailAppBar> createState() => _ProductDetailAppBarState();
}

class _ProductDetailAppBarState extends State<ProductDetailAppBar> {
  /// Share sheets take a moment to appear; without this a double tap opens two.
  bool _isSharing = false;

  @override
  Widget build(BuildContext context) {
    // Scaffold sizes the bar to preferredSize *plus* the status bar inset and
    // leaves applying that inset to the bar itself — which is what AppBar does
    // out of sight. The app also draws edge-to-edge with the global SafeArea's
    // top disabled, so nothing else pushes this down: without the SafeArea
    // below, the buttons sit under the clock and battery.
    //
    // Fill and rule stay outside it so the surface still runs behind the status
    // bar; only the row of buttons is inset.
    return Container(
      decoration: BoxDecoration(
        color: context.colors.surfaceDefault,
        border: Border(bottom: BorderSide(color: context.colors.borderSubtle)),
      ),
      child: SafeArea(
        bottom: false,
        child: Container(
          height: ProductDetailAppBar.height,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              _buildCircleButton(
                context,
                onTap: () => Navigator.pop(context),
                child: defaultImg(
                  image: AppAssets.icArrowBackIcon,
                  height: 24,
                  width: 24,
                  boxFit: BoxFit.contain,
                  iconColor: context.colors.foregroundPrimary,
                ),
              ),
              const Spacer(),
              // Favourite before share, per the design.
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 12,
                children: [_buildFavourite(context), _buildShare(context)],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 24pt glyph inset 12 on every side, on a pill — 48pt overall.
  ///
  /// [background] overrides the neutral fill; the favourited heart is the only
  /// button that takes one (Figma node 1524:6995 tints its pill brand-subtle).
  Widget _buildCircleButton(
    BuildContext context, {
    required Widget child,
    VoidCallback? onTap,
    Color? background,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: background ?? context.colors.surfaceSubtle,
          shape: BoxShape.circle,
        ),
        child: SizedBox(height: 24, width: 24, child: child),
      ),
    );
  }

  /// Hidden until the detail has loaded — both actions need the product.
  Widget _buildFavourite(BuildContext context) {
    return Consumer<ProductDetailProvider>(
      builder: (context, provider, _) {
        if (provider.productDetailState != ProductDetailState.loaded) {
          return const SizedBox.shrink();
        }
        final ProductData product = provider.productDetail.data;
        final ProductListItem item =
            widget.productListItem ??
            ProductListItem.fromJson(product.toJson());

        // The pill is tinted by favourite state, so it has to rebuild on the
        // same signal the glyph inside it does — ProductWishListIcon has its own
        // Consumer on this provider, and without one out here the fill would
        // stay neutral until something else happened to rebuild the bar.
        return Consumer<ProductAddOrRemoveFavoriteProvider>(
          builder: (context, _, __) {
            // Unset: neutral pill, neutral outline heart. Set: brand-subtle pill
            // and a solid brand heart (Figma 138:3515 vs 1524:6995). The filled
            // glyph comes from the asset swap in getDarkLightIcon, so only the
            // two colours are decided here.
            final bool isFavourite =
                Constant.session.isUserLoggedIn() &&
                Constant.favorite.contains(int.tryParse(product.id) ?? 0);

            // The icon owns the tap, the login gate and the wishlist sync, so
            // the pill here is decoration only and must not swallow the gesture.
            return _buildCircleButton(
              context,
              background: isFavourite
                  ? context.colors.brandBackgroundSubtle
                  : null,
              child: ProductWishListIcon(
                product: Constant.session.isUserLoggedIn() ? item : null,
                isListing: false,
                iconSize: 24,
                iconColor: isFavourite
                    ? context.colors.brandBackgroundDefault
                    : context.colors.foregroundPrimary,
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildShare(BuildContext context) {
    return Consumer<ProductDetailProvider>(
      builder: (context, provider, _) {
        if (provider.productDetailState != ProductDetailState.loaded) {
          return const SizedBox.shrink();
        }
        final ProductData product = provider.productDetail.data;

        return _buildCircleButton(
          context,
          onTap: () => _share(context, product),
          child: defaultImg(
            image: AppAssets.shareIcon,
            height: 24,
            width: 24,
            iconColor: context.colors.foregroundPrimary,
          ),
        );
      },
    );
  }

  Future<void> _share(BuildContext context, ProductData product) async {
    if (_isSharing) return;
    _isSharing = true;

    final RenderBox? box = context.findRenderObject() as RenderBox?;
    await SharePlus.instance.share(
      ShareParams(
        // Built from the same type the deep-link parser reads, so the URL the
        // app writes and the URL it accepts cannot drift apart. The old
        // hand-written string carried `?isMobile=true`, a website-only flag
        // that meant nothing to the app opening it.
        text:
            "${product.translations.name}\n\n${ProductLink(product.slug).shareUrl}",
        subject: "Share product",
        sharePositionOrigin: box == null
            ? null
            : box.localToGlobal(Offset.zero) & box.size,
      ),
    );

    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) _isSharing = false;
    });
  }
}
