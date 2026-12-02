enum PaymentStatus {
  unpaid('UNPAID'),
  partiallyPaid('PARTIALLY PAID'),
  paid('PAID');

  final String value;
  const PaymentStatus(this.value);

  static PaymentStatus fromString(String val) {
    switch (val.toUpperCase()) {
      case 'PAID':
        return PaymentStatus.paid;
      case 'PARTIALLY PAID':
        return PaymentStatus.partiallyPaid;
      case 'UNPAID':
      default:
        return PaymentStatus.unpaid;
    }
  }

  static PaymentStatus calculate(double totalAmount, double paidAmount) {
    if (paidAmount <= 0) {
      return PaymentStatus.unpaid;
    } else if (paidAmount >= totalAmount) {
      return PaymentStatus.paid;
    } else {
      return PaymentStatus.partiallyPaid;
    }
  }
}

class BillModel {
  final String id;
  final String userId;
  final String? categoryId;
  final String? categoryName;
  final String billName;
  final String imagePath;
  final String? signedImageUrl;
  final String? vendorName;
  final DateTime billDate;
  final double totalAmount;
  final double paidAmount;
  final double remainingAmount;
  final PaymentStatus paymentStatus;
  final String? description;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  BillModel({
    required this.id,
    required this.userId,
    this.categoryId,
    this.categoryName,
    required this.billName,
    required this.imagePath,
    this.signedImageUrl,
    this.vendorName,
    required this.billDate,
    required this.totalAmount,
    required this.paidAmount,
    required this.remainingAmount,
    required this.paymentStatus,
    this.description,
    this.createdAt,
    this.updatedAt,
  });

  factory BillModel.fromJson(Map<String, dynamic> json, {String? signedUrl, String? categoryName}) {
    final total = (json['total_amount'] as num).toDouble();
    final paid = (json['paid_amount'] as num?)?.toDouble() ?? 0.0;
    final remaining = (json['remaining_amount'] as num?)?.toDouble() ?? (total - paid);

    return BillModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      categoryId: json['category_id'] as String?,
      categoryName: categoryName ?? (json['categories'] != null ? json['categories']['name'] as String? : null),
      billName: json['bill_name'] as String,
      imagePath: json['image_path'] as String,
      signedImageUrl: signedUrl,
      vendorName: json['vendor_name'] as String?,
      billDate: DateTime.parse(json['bill_date'] as String),
      totalAmount: total,
      paidAmount: paid,
      remainingAmount: remaining < 0 ? 0.0 : remaining,
      paymentStatus: PaymentStatus.fromString(json['payment_status'] as String? ?? 'UNPAID'),
      description: json['description'] as String?,
      createdAt: json['created_at'] != null ? DateTime.parse(json['created_at'] as String) : null,
      updatedAt: json['updated_at'] != null ? DateTime.parse(json['updated_at'] as String) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'category_id': categoryId,
      'bill_name': billName,
      'image_path': imagePath,
      'vendor_name': vendorName,
      'bill_date': billDate.toIso8601String().split('T')[0],
      'total_amount': totalAmount,
      'paid_amount': paidAmount,
      'remaining_amount': remainingAmount,
      'payment_status': paymentStatus.value,
      'description': description,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
  }

  BillModel copyWith({
    String? categoryId,
    String? categoryName,
    String? billName,
    String? imagePath,
    String? signedImageUrl,
    String? vendorName,
    DateTime? billDate,
    double? totalAmount,
    double? paidAmount,
    double? remainingAmount,
    PaymentStatus? paymentStatus,
    String? description,
  }) {
    return BillModel(
      id: id,
      userId: userId,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      billName: billName ?? this.billName,
      imagePath: imagePath ?? this.imagePath,
      signedImageUrl: signedImageUrl ?? this.signedImageUrl,
      vendorName: vendorName ?? this.vendorName,
      billDate: billDate ?? this.billDate,
      totalAmount: totalAmount ?? this.totalAmount,
      paidAmount: paidAmount ?? this.paidAmount,
      remainingAmount: remainingAmount ?? this.remainingAmount,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      description: description ?? this.description,
      createdAt: createdAt,
      updatedAt: DateTime.now().toUtc(),
    );
  }
}
