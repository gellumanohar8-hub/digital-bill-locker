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
  final String? imagePath;
  final String? signedImageUrl;
  final String? attachmentPath;
  final String? signedAttachmentUrl;
  final String? vendorName;
  final String? billNumber;
  final DateTime billDate;
  final DateTime? dueDate;
  final double totalAmount;
  final double paidAmount;
  final double remainingAmount;
  final PaymentStatus paymentStatus;
  final String? description;
  final bool isFavorite;
  final bool isArchived;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  BillModel({
    required this.id,
    required this.userId,
    this.categoryId,
    this.categoryName,
    required this.billName,
    this.imagePath,
    this.signedImageUrl,
    this.attachmentPath,
    this.signedAttachmentUrl,
    this.vendorName,
    this.billNumber,
    required this.billDate,
    this.dueDate,
    required this.totalAmount,
    required this.paidAmount,
    required this.remainingAmount,
    required this.paymentStatus,
    this.description,
    this.isFavorite = false,
    this.isArchived = false,
    this.createdAt,
    this.updatedAt,
  });

  bool get hasImage => imagePath != null && imagePath!.isNotEmpty;
  bool get hasAttachment => attachmentPath != null && attachmentPath!.isNotEmpty;

  bool get isOverdue {
    if (dueDate == null || paymentStatus == PaymentStatus.paid) return false;
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final due = DateTime(dueDate!.year, dueDate!.month, dueDate!.day);
    return due.isBefore(todayDate);
  }

  bool get isDueToday {
    if (dueDate == null || paymentStatus == PaymentStatus.paid) return false;
    final today = DateTime.now();
    return dueDate!.year == today.year &&
        dueDate!.month == today.month &&
        dueDate!.day == today.day;
  }

  bool get isUpcoming {
    if (dueDate == null || paymentStatus == PaymentStatus.paid) return false;
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final due = DateTime(dueDate!.year, dueDate!.month, dueDate!.day);
    return !due.isBefore(todayDate);
  }

  String get dueStatusLabel {
    if (paymentStatus == PaymentStatus.paid) return 'Paid';
    if (dueDate == null) return '';
    if (isOverdue) return 'Overdue';
    if (isDueToday) return 'Due Today';
    return 'Upcoming';
  }

  factory BillModel.fromJson(
    Map<String, dynamic> json, {
    String? signedUrl,
    String? signedAttachmentUrl,
    String? categoryName,
  }) {
    final total = (json['total_amount'] as num).toDouble();
    final paid = (json['paid_amount'] as num?)?.toDouble() ?? 0.0;
    final remaining = (json['remaining_amount'] as num?)?.toDouble() ?? (total - paid);

    return BillModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      categoryId: json['category_id'] as String?,
      categoryName: categoryName ??
          (json['categories'] != null ? json['categories']['name'] as String? : null),
      billName: json['bill_name'] as String,
      imagePath: json['image_path'] as String?,
      signedImageUrl: signedUrl,
      attachmentPath: json['attachment_path'] as String?,
      signedAttachmentUrl: signedAttachmentUrl,
      vendorName: json['vendor_name'] as String?,
      billNumber: json['bill_number'] as String?,
      billDate: DateTime.parse(json['bill_date'] as String),
      dueDate: json['due_date'] != null ? DateTime.parse(json['due_date'] as String) : null,
      totalAmount: total,
      paidAmount: paid,
      remainingAmount: remaining < 0 ? 0.0 : remaining,
      paymentStatus: PaymentStatus.fromString(json['payment_status'] as String? ?? 'UNPAID'),
      description: json['description'] as String?,
      isFavorite: json['is_favorite'] as bool? ?? false,
      isArchived: json['is_archived'] as bool? ?? false,
      createdAt: json['created_at'] != null ? DateTime.parse(json['created_at']) : null,
      updatedAt: json['updated_at'] != null ? DateTime.parse(json['updated_at']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'category_id': categoryId,
      'bill_name': billName,
      'image_path': imagePath,
      'attachment_path': attachmentPath,
      'vendor_name': vendorName,
      'bill_number': billNumber,
      'bill_date': billDate.toIso8601String().split('T')[0],
      'due_date': dueDate?.toIso8601String().split('T')[0],
      'total_amount': totalAmount,
      'paid_amount': paidAmount,
      'remaining_amount': remainingAmount,
      'payment_status': paymentStatus.value,
      'description': description,
      'is_favorite': isFavorite,
      'is_archived': isArchived,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
  }

  BillModel copyWith({
    String? categoryId,
    String? categoryName,
    String? billName,
    String? imagePath,
    String? signedImageUrl,
    String? attachmentPath,
    String? signedAttachmentUrl,
    String? vendorName,
    String? billNumber,
    DateTime? billDate,
    DateTime? dueDate,
    bool clearDueDate = false,
    double? totalAmount,
    double? paidAmount,
    double? remainingAmount,
    PaymentStatus? paymentStatus,
    String? description,
    bool? isFavorite,
    bool? isArchived,
  }) {
    return BillModel(
      id: id,
      userId: userId,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      billName: billName ?? this.billName,
      imagePath: imagePath ?? this.imagePath,
      signedImageUrl: signedImageUrl ?? this.signedImageUrl,
      attachmentPath: attachmentPath ?? this.attachmentPath,
      signedAttachmentUrl: signedAttachmentUrl ?? this.signedAttachmentUrl,
      vendorName: vendorName ?? this.vendorName,
      billNumber: billNumber ?? this.billNumber,
      billDate: billDate ?? this.billDate,
      dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
      totalAmount: totalAmount ?? this.totalAmount,
      paidAmount: paidAmount ?? this.paidAmount,
      remainingAmount: remainingAmount ?? this.remainingAmount,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      description: description ?? this.description,
      isFavorite: isFavorite ?? this.isFavorite,
      isArchived: isArchived ?? this.isArchived,
      createdAt: createdAt,
      updatedAt: DateTime.now().toUtc(),
    );
  }
}
