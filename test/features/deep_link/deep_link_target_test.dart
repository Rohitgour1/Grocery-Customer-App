import 'package:flutter_test/flutter_test.dart';
import 'package:project/features/deep_link/deep_link_target.dart';

/// The parser is the one part of deep linking that reads input from outside the
/// app - anything anyone can put in a message - so it is tested against the
/// shapes that actually arrive rather than only the happy path.
void main() {
  group('DeepLinkTarget.parse', () {
    test('reads a product slug from a website URL', () {
      final DeepLinkTarget? target = DeepLinkTarget.parse(
        Uri.parse('https://shop.example.com/product/fresh-tomatoes-1kg'),
      );
      expect(target, isA<ProductLink>());
      expect((target! as ProductLink).idOrSlug, 'fresh-tomatoes-1kg');
    });

    test('reads a product id, which the API accepts just as well', () {
      final DeepLinkTarget? target = DeepLinkTarget.parse(
        Uri.parse('https://shop.example.com/product/1042'),
      );
      expect((target! as ProductLink).idOrSlug, '1042');
    });

    test('ignores a language prefix the website adds', () {
      final DeepLinkTarget? target = DeepLinkTarget.parse(
        Uri.parse('https://shop.example.com/en/category/vegetables'),
      );
      expect(target, isA<CategoryLink>());
      expect((target! as CategoryLink).idOrSlug, 'vegetables');
    });

    test('accepts the plural spelling the website also uses', () {
      expect(
        DeepLinkTarget.parse(Uri.parse('https://s.example.com/products/abc')),
        isA<ProductLink>(),
      );
    });

    test('reads the custom scheme', () {
      final DeepLinkTarget? target = DeepLinkTarget.parse(
        Uri.parse('emarket://seller/store-24'),
      );
      expect((target! as SellerLink).idOrSlug, 'store-24');
    });

    test('takes only the segment after the keyword', () {
      // `/seller/12/reviews` is the seller. There is no reviews screen behind
      // a seller, and reading the last segment instead would have made this a
      // seller called "reviews".
      final DeepLinkTarget? target = DeepLinkTarget.parse(
        Uri.parse('https://shop.example.com/seller/12/reviews'),
      );
      expect((target! as SellerLink).idOrSlug, '12');
    });

    test('does not mistake a keyword inside a slug for the keyword', () {
      // The product slug contains the word "seller". Matching the keyword
      // anywhere in the path - rather than as a whole segment after the type -
      // read this as a seller link.
      final DeepLinkTarget? target = DeepLinkTarget.parse(
        Uri.parse('https://shop.example.com/product/best-seller-rice'),
      );
      expect(target, isA<ProductLink>());
      expect((target! as ProductLink).idOrSlug, 'best-seller-rice');
    });

    test('reads the screens that carry no value', () {
      expect(
        DeepLinkTarget.parse(Uri.parse('https://s.example.com/cart')),
        isA<CartLink>(),
      );
      expect(
        DeepLinkTarget.parse(Uri.parse('https://s.example.com/wallet')),
        isA<WalletLink>(),
      );
    });

    test('a type that needs a value is not matched without one', () {
      // `/product` with nothing after it is the website's listing page, not a
      // product. Falls through rather than opening a detail screen for "".
      expect(DeepLinkTarget.parse(Uri.parse('https://s.example.com/product')),
          isNull);
    });

    test('returns null for URLs that are not ours', () {
      expect(DeepLinkTarget.parse(Uri.parse('https://s.example.com/')), isNull);
      expect(
        DeepLinkTarget.parse(Uri.parse('https://s.example.com/about-us')),
        isNull,
      );
      // Google Sign-In's OAuth redirect shares the same stream.
      expect(
        DeepLinkTarget.parse(
          Uri.parse('com.googleusercontent.apps.123://oauth?code=x'),
        ),
        isNull,
      );
    });

    test('does not throw on hostile or malformed input', () {
      final List<String> nasty = <String>[
        'emarket://',
        'https://s.example.com/order/',
        'https://s.example.com/seller/%%%',
        'https://s.example.com//////',
        'emarket://product/../../etc/passwd',
      ];
      for (final String url in nasty) {
        expect(
          () => DeepLinkTarget.parse(Uri.parse(url)),
          returnsNormally,
          reason: url,
        );
      }
    });

    test('personal destinations are marked as needing a login', () {
      expect(const OrderLink('55').requiresLogin, isTrue);
      expect(const WalletLink().requiresLogin, isTrue);
      expect(const CartLink().requiresLogin, isFalse);
      expect(const ProductLink('x').requiresLogin, isFalse);
    });
  });

  group('shareUrl', () {
    test('round-trips: what the app writes, the app can read back', () {
      const ProductLink original = ProductLink('fresh-tomatoes-1kg');
      final DeepLinkTarget? parsed = DeepLinkTarget.parse(
        Uri.parse(original.shareUrl),
      );
      expect(parsed, isA<ProductLink>());
      expect((parsed! as ProductLink).idOrSlug, original.idOrSlug);
    });
  });
}
