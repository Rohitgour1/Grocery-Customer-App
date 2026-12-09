class FAQ {
  FAQ({
    required this.id,
    required this.question,
    required this.answer,
    this.translations,
  });

  late final String id;
  late final String question;
  late final String answer;
  FaqTranslations? translations;
  bool isExpanded = false;

  FAQ.fromJson(Map<String, dynamic> json) {
    id = json['id'].toString();
    question = json['question'].toString();
    answer = json['answer'].toString();
    translations = json['translations'] != null
        ? FaqTranslations.fromJson(json['translations'])
        : null;
    isExpanded = json['is_expanded'] ?? false;
  }

  Map<String, dynamic> toJson() {
    final itemData = <String, dynamic>{};
    itemData['id'] = id;
    itemData['question'] = question;
    itemData['answer'] = answer;
    if (translations != null) {
      itemData['translations'] = translations!.toJson();
    }
    itemData['is_expanded'] = isExpanded;
    return itemData;
  }
}

class FaqTranslations {
  FaqTranslations({
    required this.lang,
    required this.question,
    required this.answer,
  });

  late final String lang;
  late final String question;
  late final String answer;

  FaqTranslations.fromJson(Map<String, dynamic> json) {
    lang = json['lang'].toString();
    question = json['question'].toString();
    answer = json['answer'].toString();
  }

  Map<String, dynamic> toJson() {
    final itemData = <String, dynamic>{};
    itemData['lang'] = lang;
    itemData['question'] = question;
    itemData['answer'] = answer;
    return itemData;
  }
}
