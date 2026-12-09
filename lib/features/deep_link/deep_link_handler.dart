import 'package:flutter/widgets.dart';
import 'package:project/features/deep_link/deep_link_target.dart';

/// Something that can take a [DeepLinkTarget] off the dispatcher.
///
/// Screens register one for the link type they already display, so a link that
/// lands while that screen is open is answered by the screen itself - it
/// reloads with the new id - instead of pushing a second copy of itself over
/// the first. Without this, three shared products opened in a row leave three
/// product screens stacked, and back has to be pressed three times.
abstract class DeepLinkHandler<T extends DeepLinkTarget> {
  bool canHandle(DeepLinkTarget target) => target is T;

  void handle(covariant T target);
}

/// The fallback: navigates, and is only reached when no open screen claimed
/// the link.
class GlobalDeepLinkHandler extends DeepLinkHandler<DeepLinkTarget> {
  GlobalDeepLinkHandler({required this.onLink});

  final ValueChanged<DeepLinkTarget> onLink;

  @override
  void handle(DeepLinkTarget target) => onLink(target);
}

/// Product detail, already open, asked to show a different product.
class ProductLinkHandler extends DeepLinkHandler<ProductLink> {
  ProductLinkHandler({required this.onProduct});

  final ValueChanged<String> onProduct;

  @override
  void handle(ProductLink target) => onProduct(target.idOrSlug);
}
