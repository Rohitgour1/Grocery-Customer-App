import 'package:project/helper/utils/generalImports.dart';

/// A link this app knows how to open, parsed out of a URL.
///
/// One type per destination, so a link is a value the app can hold, queue and
/// hand around rather than a navigation call that has to happen immediately.
/// That matters here more than in most apps: a link can arrive before the app
/// has a delivery location, and opening a product screen at that moment shows
/// an empty catalogue rather than the product.
///
/// The same types back the share URLs ([shareUrl]), so the URL the app writes
/// and the URL it reads can never drift apart.
sealed class DeepLinkTarget {
  const DeepLinkTarget();

  /// The path keyword this target is written as, e.g. `product`.
  DeepLinkKind get kind;

  /// The instance this target points at - a slug, an id, a referral code.
  /// Empty for the destinations that have only one instance, like the cart.
  String get value;

  /// Whether this destination needs a signed-in user.
  bool get requiresLogin => false;

  /// The shareable https URL for this target, built from the configured
  /// website so it stays correct for whichever domain the app is pointed at.
  String get shareUrl {
    final String base = Constant.websiteUrl.endsWith("/")
        ? Constant.websiteUrl
        : "${Constant.websiteUrl}/";
    return value.isEmpty ? "$base${kind.path}" : "$base${kind.path}/$value";
  }

  /// Reads a link, or answers null for a URL that is not one of ours.
  ///
  /// Deliberately tolerant about what sits in front of the keyword: the
  /// website prefixes some URLs with a language code, and a campaign link can
  /// arrive with anything appended. It is strict about the shape that matters -
  /// the keyword must be a whole path segment and the value must be the
  /// segment straight after it, so a product whose slug happens to contain the
  /// word "seller" is not read as a seller link.
  static DeepLinkTarget? parse(Uri uri) {
    // On a custom-scheme link the first token is the URI's *host*, not a path
    // segment: `emarket://product/rice` parses as host "product", path
    // "/rice". Folding the host back in front of the path lets one set of
    // rules read both that and `https://shop.example.com/product/rice`, where
    // the host is a domain and has to be ignored. Only for non-http schemes -
    // on an https link the host is the website, and treating it as a keyword
    // would match a domain that happened to be called "cart".
    final bool isWebUrl = uri.scheme == "http" || uri.scheme == "https";
    final List<String> segments = <String>[
      if (!isWebUrl && uri.host.isNotEmpty) uri.host,
      ...uri.pathSegments,
    ].where((String s) => s.isNotEmpty).toList();
    if (segments.isEmpty) return null;

    for (int i = 0; i < segments.length; i++) {
      final DeepLinkKind? kind = DeepLinkKind.fromSegment(segments[i]);
      if (kind == null) continue;

      // Everything after the keyword, minus any trailing website noise, is the
      // value. Only the first segment is taken: `/seller/12/reviews` is the
      // seller, not a reviews screen this app has.
      final String value = (i + 1 < segments.length) ? segments[i + 1] : "";
      if (kind.needsValue && value.isEmpty) continue;

      return switch (kind) {
        DeepLinkKind.product => ProductLink(value),
        DeepLinkKind.category => CategoryLink(value),
        DeepLinkKind.seller => SellerLink(value),
        DeepLinkKind.brand => BrandLink(value),
        DeepLinkKind.order => OrderLink(value),
        DeepLinkKind.orders => const OrdersLink(),
        DeepLinkKind.cart => const CartLink(),
        DeepLinkKind.wallet => const WalletLink(),
        DeepLinkKind.refer => ReferLink(value),
      };
    }
    return null;
  }
}

/// The keyword each destination is written as in a URL.
///
/// [aliases] exist because the website and the app were not written together:
/// the same destination is `/product/` in one place and `/products/` in
/// another, and a link a user copied out of their browser has to work either
/// way.
enum DeepLinkKind {
  product("product", <String>["products", "item"]),
  category("category", <String>["categories"]),
  seller("seller", <String>["sellers", "store"]),
  brand("brand", <String>["brands"]),
  order("order", <String>[], needsValue: true),
  orders("orders", <String>["order-history"], needsValue: false),
  cart("cart", <String>[], needsValue: false),
  wallet("wallet", <String>["wallet-recharge"], needsValue: false),
  refer("refer", <String>["referral", "refer-and-earn"], needsValue: false);

  const DeepLinkKind(this.path, this.aliases, {this.needsValue = true});

  final String path;
  final List<String> aliases;

  /// False for the destinations that are a screen rather than a thing - the
  /// cart is the cart, with nothing following it in the URL.
  final bool needsValue;

  static DeepLinkKind? fromSegment(String segment) {
    final String s = segment.toLowerCase();
    for (final DeepLinkKind kind in DeepLinkKind.values) {
      if (kind.path == s || kind.aliases.contains(s)) return kind;
    }
    return null;
  }
}

/// A product, by slug or by id - `product_by_id` accepts either, and the
/// detail screen already tells them apart.
final class ProductLink extends DeepLinkTarget {
  const ProductLink(this.idOrSlug);

  final String idOrSlug;

  @override
  DeepLinkKind get kind => DeepLinkKind.product;

  @override
  String get value => idOrSlug;
}

final class CategoryLink extends DeepLinkTarget {
  const CategoryLink(this.idOrSlug);

  final String idOrSlug;

  @override
  DeepLinkKind get kind => DeepLinkKind.category;

  @override
  String get value => idOrSlug;
}

final class SellerLink extends DeepLinkTarget {
  const SellerLink(this.idOrSlug);

  final String idOrSlug;

  @override
  DeepLinkKind get kind => DeepLinkKind.seller;

  @override
  String get value => idOrSlug;
}

/// Brands carry no slug in the database, so this is always an id.
final class BrandLink extends DeepLinkTarget {
  const BrandLink(this.id);

  final String id;

  @override
  DeepLinkKind get kind => DeepLinkKind.brand;

  @override
  String get value => id;
}

final class OrderLink extends DeepLinkTarget {
  const OrderLink(this.orderId);

  final String orderId;

  @override
  DeepLinkKind get kind => DeepLinkKind.order;

  @override
  String get value => orderId;

  @override
  bool get requiresLogin => true;
}

final class OrdersLink extends DeepLinkTarget {
  const OrdersLink();

  @override
  DeepLinkKind get kind => DeepLinkKind.orders;

  @override
  String get value => "";

  @override
  bool get requiresLogin => true;
}

final class CartLink extends DeepLinkTarget {
  const CartLink();

  @override
  DeepLinkKind get kind => DeepLinkKind.cart;

  @override
  String get value => "";
}

final class WalletLink extends DeepLinkTarget {
  const WalletLink();

  @override
  DeepLinkKind get kind => DeepLinkKind.wallet;

  @override
  String get value => "";

  @override
  bool get requiresLogin => true;
}

final class ReferLink extends DeepLinkTarget {
  const ReferLink(this.code);

  final String code;

  @override
  DeepLinkKind get kind => DeepLinkKind.refer;

  @override
  String get value => code;

  @override
  bool get requiresLogin => true;
}
