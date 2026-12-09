import 'package:project/helper/utils/generalImports.dart';

/// Multi-module store type (Grocery, Pharmacy, ...) from `customer/modules`.
///
/// Defensive on `translations`: backend currently returns it as an ARRAY
/// `[{language_id, name}]` for modules, but as an OBJECT `{lang, name}` for
/// categories. This parses either shape so the app keeps working through the
/// backend migration.
class ModulesResponse {
  final String status;
  final String message;
  final List<ModuleModel> data;

  ModulesResponse({
    required this.status,
    required this.message,
    required this.data,
  });

  factory ModulesResponse.fromJson(Map<String, dynamic> json) {
    final rawList = json[ApiAndParams.data];
    return ModulesResponse(
      status: json[ApiAndParams.status]?.toString() ?? "0",
      message: json[ApiAndParams.message]?.toString() ?? "",
      data: rawList is List
          ? rawList
                .map((e) => ModuleModel.fromJson(e as Map<String, dynamic>))
                .toList()
          : <ModuleModel>[],
    );
  }
}

class ModuleModel {
  final int id;
  final String name;
  final String description;
  final String imageUrl;
  final int status;
  final int sort;
  final String slug;

  ModuleModel({
    required this.id,
    required this.name,
    required this.description,
    required this.imageUrl,
    required this.status,
    required this.sort,
    required this.slug,
  });

  bool get isActive => status == 1;

  factory ModuleModel.fromJson(Map<String, dynamic> json) {
    final translation = _parseTranslation(json["translations"]);

    return ModuleModel(
      id: int.tryParse(json[ApiAndParams.id]?.toString() ?? "") ?? 0,
      name: translation["name"] ?? "",
      description: translation["description"] ?? "",
      imageUrl: json[ApiAndParams.imageUrl]?.toString() ?? "",
      status: int.tryParse(json[ApiAndParams.status]?.toString() ?? "") ?? 0,
      // `sort`/`row_order` may not exist yet; fall back to id ordering via 0
      sort:
          int.tryParse(
            (json[ApiAndParams.sort] ?? json["row_order"])?.toString() ?? "",
          ) ??
          0,
      slug: json[ApiAndParams.slug]?.toString() ?? "",
    );
  }

  /// Returns {name, description} regardless of whether `translations` is an
  /// array (modules API today) or an object (categories API style).
  static Map<String, String> _parseTranslation(dynamic translations) {
    // object shape: {lang, name, description}
    if (translations is Map) {
      return {
        "name": translations[ApiAndParams.name]?.toString() ?? "",
        "description": translations[ApiAndParams.description]?.toString() ?? "",
      };
    }

    // array shape: [{language_id, name, description}, ...]
    if (translations is List && translations.isNotEmpty) {
      final currentLangId = Constant.session.getData(
        SessionManager.keySelectedLanguageId,
      );

      Map<String, dynamic>? picked;
      // prefer translation matching the user's selected language
      for (final t in translations) {
        if (t is Map &&
            t[ApiAndParams.languageId]?.toString() == currentLangId &&
            currentLangId.trim().isNotEmpty) {
          picked = t.cast<String, dynamic>();
          break;
        }
      }
      // fallback to first available translation
      picked ??= (translations.first is Map)
          ? (translations.first as Map).cast<String, dynamic>()
          : null;

      if (picked != null) {
        return {
          "name": picked[ApiAndParams.name]?.toString() ?? "",
          "description": picked[ApiAndParams.description]?.toString() ?? "",
        };
      }
    }

    return {"name": "", "description": ""};
  }
}
