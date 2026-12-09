class SubscriptionFaqs {
  String? id;
  String? question;
  String? answer;
  String? sortOrder;
  String? status;
  bool isExpanded = false;
  SubscriptionFaqsTranslation? translations;

  SubscriptionFaqs({
    this.id,
    this.question,
    this.answer,
    this.sortOrder,
    this.status,
    this.translations,
  });

  SubscriptionFaqs.fromJson(Map<String, dynamic> json) {
    id = (json['id'] ?? 0).toString();
    question = json['question'];
    answer = json['answer'];
    sortOrder = (json['sort_order'] ?? 0).toString();
    status = (json['status'] ?? 0).toString();
    isExpanded = json['is_expanded'] ?? false;
    translations = (json['translations'] is Map<String, dynamic>)
        ? SubscriptionFaqsTranslation.fromJson(
            json['translations'] as Map<String, dynamic>,
          )
        : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['id'] = this.id;
    data['question'] = this.question;
    data['answer'] = this.answer;
    data['sort_order'] = this.sortOrder;
    data['status'] = this.status;
    data['is_expanded'] = isExpanded;
    if (this.translations != null) {
      data['translations'] = this.translations!.toJson();
    }
    return data;
  }
}

class SubscriptionFaqsTranslation {
  String? lang;
  String? question;
  String? answer;

  SubscriptionFaqsTranslation({this.lang, this.question, this.answer});

  SubscriptionFaqsTranslation.fromJson(Map<String, dynamic> json) {
    lang = json['lang']?.toString();
    question = json['question']?.toString();
    answer = json['answer']?.toString();
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['lang'] = this.lang;
    data['question'] = this.question;
    data['answer'] = this.answer;
    return data;
  }
}
