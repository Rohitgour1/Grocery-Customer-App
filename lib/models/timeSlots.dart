class TimeSlotsSettings {
  TimeSlotsSettings({
    required this.status,
    required this.message,
    required this.total,
    required this.data,
  });

  late final String status;
  late final String message;
  late final String total;
  late final TimeSlotsData data;

  TimeSlotsSettings.fromJson(Map<String, dynamic> json) {
    status = json['status'].toString();
    message = json['message'].toString();
    total = json['total'].toString();
    data = TimeSlotsData.fromJson(json['data']);
  }

  Map<String, dynamic> toJson() {
    final itemData = <String, dynamic>{};
    itemData['status'] = status;
    itemData['message'] = message;
    itemData['total'] = total;
    itemData['data'] = data.toJson();
    return itemData;
  }
}

class TimeSlotsData {
  TimeSlotsData({
    required this.timeSlotsIsEnabled,
    required this.timeSlotsAllowedDays,
    required this.timeSlots,
  });

  late final String timeSlotsIsEnabled;
  late final String timeSlotsAllowedDays;
  late final String estimateDeliveryDays;
  late final List<TimeSlots> timeSlots;

  TimeSlotsData.fromJson(Map<String, dynamic> json) {
    timeSlotsIsEnabled = json['time_slots_is_enabled'].toString();
    timeSlotsAllowedDays = json['time_slots_allowed_days'].toString();
    estimateDeliveryDays = json['delivery_estimate_days'].toString();
    timeSlots = List.from(
      json['time_slots'],
    ).map((e) => TimeSlots.fromJson(e)).toList();
  }

  Map<String, dynamic> toJson() {
    final itemData = <String, dynamic>{};
    itemData['time_slots_is_enabled'] = timeSlotsIsEnabled;
    itemData['time_slots_allowed_days'] = timeSlotsAllowedDays;
    itemData['delivery_estimate_days'] = estimateDeliveryDays;
    itemData['time_slots'] = timeSlots.map((e) => e.toJson()).toList();
    return itemData;
  }
}

class TimeSlots {
  TimeSlots({
    required this.id,
    required this.title,
    required this.fromTime,
    required this.toTime,
    required this.lastOrderTime,
    required this.status,
    required this.isFreeDelivery,
    this.translations,
    this.defaultTitle,
  });

  late final String id;
  late final String title;
  late final String fromTime;
  late final String toTime;
  late final String lastOrderTime;
  late final String status;
  late final String isFreeDelivery;

  /// "express" delivers [durationMinutes] after the order; "fixed" is a
  /// from/to window and leaves [durationMinutes] null.
  late final String slotType;
  late final int? durationMinutes;
  late final String moduleId;

  bool get isExpress => slotType == "express";
  TimeSlotTranslation? translations;
  String? defaultTitle;

  TimeSlots.fromJson(Map<String, dynamic> json) {
    id = json['id'].toString();
    title = json['title'].toString();
    defaultTitle = json['default_title']?.toString();
    fromTime = json['from_time'].toString();
    toTime = json['to_time'].toString();
    lastOrderTime = json['last_order_time'].toString();
    status = json['status'].toString();
    isFreeDelivery = (json['is_free_delivery'] ?? 0).toString();
    slotType = (json['slot_type'] ?? "fixed").toString();
    durationMinutes = int.tryParse((json['duration_minutes'] ?? "").toString());
    moduleId = (json['module_id'] ?? "").toString();
    translations = (json['translations'] is Map<String, dynamic>)
        ? TimeSlotTranslation.fromJson(
            json['translations'] as Map<String, dynamic>,
          )
        : null;
  }

  Map<String, dynamic> toJson() {
    final itemData = <String, dynamic>{};
    itemData['id'] = id;
    itemData['title'] = title;
    itemData['from_time'] = fromTime;
    itemData['to_time'] = toTime;
    itemData['last_order_time'] = lastOrderTime;
    itemData['status'] = status;
    itemData['is_free_delivery'] = isFreeDelivery;
    itemData['default_title'] = defaultTitle;
    itemData['slot_type'] = slotType;
    itemData['duration_minutes'] = durationMinutes;
    itemData['module_id'] = moduleId;
    if (translations != null) {
      itemData['translations'] = translations!.toJson();
    }
    return itemData;
  }
}

class TimeSlotTranslation {
  String? lang;
  String? title;

  TimeSlotTranslation({this.lang, this.title});

  TimeSlotTranslation.fromJson(Map<String, dynamic> json) {
    lang = json['lang']?.toString();
    title = json['title']?.toString();
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['lang'] = this.lang;
    data['title'] = this.title;
    return data;
  }
}
