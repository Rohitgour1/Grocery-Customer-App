/// Food-module add-ons, read-only. `Content-Language` nulls the flat `name`,
/// so names are read from `translations` first.
library;

class AddonOption {
  final String id;
  final String name;
  final double price;

  /// Nullable on purpose: null is "no discount", zero would be "now free".
  final double? discountedPrice;

  const AddonOption({
    required this.id,
    required this.name,
    required this.price,
    this.discountedPrice,
  });

  bool get hasDiscount =>
      discountedPrice != null && discountedPrice! < price && price > 0;

  double get effectivePrice => hasDiscount ? discountedPrice! : price;

  bool get isFree => effectivePrice <= 0;

  factory AddonOption.fromJson(Map<String, dynamic> json) => AddonOption(
    id: _readString(json['id']),
    name: _readName(json),
    price: _readDouble(json['price']),
    discountedPrice: _readNullableDouble(json['discounted_price']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'price': price,
    'discounted_price': discountedPrice,
  };
}

class AddonGroup {
  final String id;
  final String name;

  final String subTitle;

  /// `"single"` or `"multiple"`; anything else reads as multiple.
  final String selectionType;

  final String type;

  final int maxSelect;
  final List<AddonOption> options;

  const AddonGroup({
    required this.id,
    required this.name,
    required this.selectionType,
    required this.maxSelect,
    this.subTitle = "",
    this.type = "",
    this.options = const [],
  });

  bool get isSingleSelect => selectionType.toLowerCase() == "single";

  /// A priced option forces the column even on a group typed "free", so a
  /// mistyped group cannot hide a charge.
  bool get isPaid =>
      type.toLowerCase() == "paid" ||
      options.any((AddonOption o) => !o.isFree);

  /// `max_select` 0 means unlimited.
  int get effectiveMax {
    if (isSingleSelect) return 1;
    return maxSelect > 0 ? maxSelect : options.length;
  }

  /// `is_required` and `min_select` are deliberately not read: add-ons are
  /// never mandatory.
  factory AddonGroup.fromJson(Map<String, dynamic> json) {
    final dynamic rawOptions = json['options'];
    return AddonGroup(
      id: _readString(json['id']),
      name: _readName(json),
      subTitle: _readTranslated(json, 'sub_title'),
      selectionType: _readString(json['selection_type']).isNotEmpty
          ? _readString(json['selection_type'])
          : "multiple",
      type: _readString(json['type']),
      maxSelect: _readInt(json['max_select']),
      options: rawOptions is List
          ? _ordered(
              rawOptions.whereType<Map<String, dynamic>>().where(_isActive),
            ).map(AddonOption.fromJson).toList()
          : const [],
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'sub_title': subTitle,
    'selection_type': selectionType,
    'type': type,
    'max_select': maxSelect,
    'options': options.map((AddonOption o) => o.toJson()).toList(),
  };
}

List<AddonGroup> parseAddonGroupList(dynamic raw) {
  if (raw is! List) return const [];
  return _ordered(
    raw.whereType<Map<String, dynamic>>().where(_isActive),
  ).map(AddonGroup.fromJson).toList();
}

/// Add-ons already chosen, echoed back on a cart line or order item.
List<AddonOption> parseSelectedAddons(dynamic raw) {
  if (raw is! List) return const [];
  return raw
      .whereType<Map<String, dynamic>>()
      .map(AddonOption.fromJson)
      .toList();
}

String _readName(Map<String, dynamic> json) => _readTranslated(json, 'name');

/// Prefers the `translations` object, falling back to the flat key.
String _readTranslated(Map<String, dynamic> json, String key) {
  final dynamic translations = json['translations'];
  if (translations is Map) {
    final String translated = _readString(translations[key]);
    if (translated.isNotEmpty) return translated;
  }
  return _readString(json[key]);
}

/// A missing `status` reads as active: the cart's echo omits it.
bool _isActive(Map<String, dynamic> json) {
  if (!json.containsKey('status')) return true;
  return _readBool(json['status']);
}

/// By `row_order`; arrival index breaks ties, since [List.sort] is unstable.
Iterable<Map<String, dynamic>> _ordered(Iterable<Map<String, dynamic>> items) {
  final List<Map<String, dynamic>> list = items.toList();
  final Map<Map<String, dynamic>, int> arrival = {
    for (int i = 0; i < list.length; i++) list[i]: i,
  };
  list.sort((Map<String, dynamic> a, Map<String, dynamic> b) {
    final int byOrder = _readInt(
      a['row_order'],
    ).compareTo(_readInt(b['row_order']));
    return byOrder != 0 ? byOrder : arrival[a]!.compareTo(arrival[b]!);
  });
  return list;
}

String _readString(Object? raw) {
  if (raw == null) return "";
  final String value = raw.toString().trim();
  return value == "null" ? "" : value;
}

double _readDouble(Object? raw) => double.tryParse(_readString(raw)) ?? 0;

double? _readNullableDouble(Object? raw) {
  final String value = _readString(raw);
  return value.isEmpty ? null : double.tryParse(value);
}

int _readInt(Object? raw) => int.tryParse(_readString(raw)) ?? 0;

bool _readBool(Object? raw) {
  final String value = _readString(raw).toLowerCase();
  return value == "1" || value == "true" || value == "yes";
}
