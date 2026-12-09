import 'package:project/helper/utils/generalImports.dart';

/// A promo code's artwork, with the discount-shape badge standing in when the
/// admin created the code without uploading an image.
///
/// Shared by the cart's offer strip and the offers screen's cards so the
/// fallback is the same everywhere. Sizing and the tile around it stay with the
/// caller, since the two designs use different tiles.
class PromoArtwork extends StatelessWidget {
  /// `image_url` straight off [PromoCodeData].
  final String imageUrl;

  final double size;

  /// How real artwork fills its box. The offers card insets the image inside a
  /// padded tile ([BoxFit.contain]); the cart strip runs it full-bleed to the
  /// tile edge ([BoxFit.cover], Figma 1600:5914). The fallback badge ignores
  /// this — a glyph is always drawn inset, whatever the tile does.
  final BoxFit boxFit;

  const PromoArtwork({
    super.key,
    required this.imageUrl,
    this.size = 26,
    this.boxFit = BoxFit.contain,
  });

  @override
  Widget build(BuildContext context) {
    final String url = imageUrl.trim();

    // A code with no artwork serialises image_url as the literal "null", which
    // setNetworkImg would host-prefix and fetch, so treat it as absent.
    if (url.isEmpty || url == "null") {
      return defaultImg(
        image: AppAssets.discountShapeIcon,
        height: size,
        width: size,
        iconColor: context.colors.brandBackgroundDefault,
      );
    }

    return setNetworkImg(
      image: url,
      height: size,
      width: size,
      boxFit: boxFit,
    );
  }
}
