import 'package:project/helper/utils/generalImports.dart';

/// One row in the suggestion list the search screen shows while the user types.
///
/// Sealed so the tap handler has to name every kind: each one navigates
/// somewhere different (a recent refills the field, a category or brand opens a
/// filtered product list, a product opens its detail screen), and a fifth kind
/// added later must not silently fall through to "do nothing".
sealed class SearchSuggestion {
  const SearchSuggestion(this.label);

  /// What the row reads, and — for the local kinds — what was matched against.
  final String label;
}

/// A query the user ran before. Tapping it refills the field and searches.
final class RecentSearchSuggestion extends SearchSuggestion {
  const RecentSearchSuggestion(super.label);
}

/// A category from the local index. Opens the category's product list.
final class CategorySuggestion extends SearchSuggestion {
  const CategorySuggestion({
    required this.id,
    required String name,
    this.imageUrl = "",
  }) : super(name);

  final String id;
  final String imageUrl;
}

/// A brand from the local index. Opens the brand's product list.
final class BrandSuggestion extends SearchSuggestion {
  const BrandSuggestion({
    required this.id,
    required String name,
    this.imageUrl = "",
  }) : super(name);

  final String id;
  final String imageUrl;
}

/// A product the server matched. Opens the product detail screen.
final class ProductSuggestion extends SearchSuggestion {
  /// Prefers the translated name, same as the product cards: the untranslated
  /// `name` is the admin's own language and would read wrong beside a category
  /// row, which is translated.
  ProductSuggestion(this.product)
    : super(
        (product.translations?.name?.isNotEmpty ?? false)
            ? product.translations!.name!
            : (product.name ?? ""),
      );

  final ProductListItem product;
}

/// A category or brand held in the on-device index.
///
/// Deliberately not [CategoryItem] / [BrandItem]: those carry translations,
/// theme colours and child flags that the suggestion row never draws, and this
/// list is written to `SharedPreferences` on every warm-up. Three fields keep
/// the cached payload small enough to read back synchronously at launch.
class CatalogEntry {
  const CatalogEntry({
    required this.id,
    required this.name,
    required this.imageUrl,
    required this.isBrand,
  });

  final String id;
  final String name;
  final String imageUrl;
  final bool isBrand;

  /// Lowercased once at construction time would be better still, but this is
  /// rebuilt from cache on every launch and the list is short; matching
  /// lowercases on the fly instead.
  factory CatalogEntry.fromJson(Map<String, dynamic> json) => CatalogEntry(
    id: json['id']?.toString() ?? "",
    name: json['name']?.toString() ?? "",
    imageUrl: json['image_url']?.toString() ?? "",
    isBrand: json['is_brand'] == true,
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'name': name,
    'image_url': imageUrl,
    'is_brand': isBrand,
  };

  /// The suggestion row this entry renders as.
  SearchSuggestion toSuggestion() => isBrand
      ? BrandSuggestion(id: id, name: name, imageUrl: imageUrl)
      : CategorySuggestion(id: id, name: name, imageUrl: imageUrl);
}
