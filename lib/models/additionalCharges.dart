class AdditionalCharges {
  String? title;
  String? amount;
  String? chargeType;
  bool? isRefundable;

  AdditionalCharges({
    this.title,
    this.amount,
    this.chargeType,
    this.isRefundable,
  });

  AdditionalCharges.fromJson(Map<String, dynamic> json) {
    title = json['title'] ?? "";
    amount = json['amount'] ?? "";
    chargeType = json['charge_type'] ?? "";
    isRefundable = json['is_refundable'] ?? false;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['title'] = this.title;
    data['amount'] = this.amount;
    data['charge_type'] = this.chargeType;
    data['is_refundable'] = this.isRefundable;
    return data;
  }
}
