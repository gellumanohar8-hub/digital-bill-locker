class EmiModel {
  final String id;
  final String userId;
  final String emiName;
  final String? financeCompany;
  final String? loanAccountRef;
  final double loanAmount;
  final double emiAmount;
  final String frequency; // Monthly, Weekly, Quarterly
  final DateTime startDate;
  final DateTime nextDueDate;
  final DateTime? endDate;
  final int totalInstallments;
  final int paidInstallments;
  final int remainingInstallments;
  final double? interestRate;
  final String? documentPath;
  final String? signedDocumentUrl;
  final String? description;
  final String status; // Active, Completed
  final DateTime? createdAt;
  final DateTime? updatedAt;

  EmiModel({
    required this.id,
    required this.userId,
    required this.emiName,
    this.financeCompany,
    this.loanAccountRef,
    required this.loanAmount,
    required this.emiAmount,
    this.frequency = 'Monthly',
    required this.startDate,
    required this.nextDueDate,
    this.endDate,
    required this.totalInstallments,
    required this.paidInstallments,
    required this.remainingInstallments,
    this.interestRate,
    this.documentPath,
    this.signedDocumentUrl,
    this.description,
    this.status = 'Active',
    this.createdAt,
    this.updatedAt,
  });

  bool get isCompleted => status == 'Completed' || remainingInstallments <= 0;

  double get progress =>
      totalInstallments > 0 ? (paidInstallments / totalInstallments).clamp(0.0, 1.0) : 0.0;

  /// Estimated total remaining installment payments (distinct from principal balance)
  double get estimatedRemainingPayments => remainingInstallments * emiAmount;

  bool get isOverdue {
    if (isCompleted) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(nextDueDate.year, nextDueDate.month, nextDueDate.day);
    return due.isBefore(today);
  }

  bool get isDueToday {
    if (isCompleted) return false;
    final now = DateTime.now();
    return nextDueDate.year == now.year &&
        nextDueDate.month == now.month &&
        nextDueDate.day == now.day;
  }

  String get displayDueStatus {
    if (isCompleted) return 'Completed';
    if (isOverdue) return 'Overdue';
    if (isDueToday) return 'Due Today';
    return 'Upcoming';
  }

  DateTime calculateNextDueDateAfterPayment() {
    switch (frequency) {
      case 'Weekly':
        return nextDueDate.add(const Duration(days: 7));
      case 'Quarterly':
        return DateTime(nextDueDate.year, nextDueDate.month + 3, nextDueDate.day);
      case 'Monthly':
      default:
        final nextMonth = nextDueDate.month + 1;
        final nextYear = nextDueDate.year + (nextMonth > 12 ? 1 : 0);
        final normalizedMonth = nextMonth > 12 ? nextMonth - 12 : nextMonth;
        final lastDayOfMonth = DateTime(nextYear, normalizedMonth + 1, 0).day;
        final clampedDay = nextDueDate.day > lastDayOfMonth ? lastDayOfMonth : nextDueDate.day;
        return DateTime(nextYear, normalizedMonth, clampedDay);
    }
  }

  factory EmiModel.fromJson(Map<String, dynamic> json, {String? signedUrl}) {
    final totalInst = (json['total_installments'] as num).toInt();
    final paidInst = (json['paid_installments'] as num?)?.toInt() ?? 0;
    final remInst = (json['remaining_installments'] as num?)?.toInt() ?? (totalInst - paidInst);

    return EmiModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      emiName: json['emi_name'] as String,
      financeCompany: json['finance_company'] as String?,
      loanAccountRef: json['loan_account_ref'] as String?,
      loanAmount: (json['loan_amount'] as num).toDouble(),
      emiAmount: (json['emi_amount'] as num).toDouble(),
      frequency: json['frequency'] as String? ?? 'Monthly',
      startDate: DateTime.parse(json['start_date'] as String),
      nextDueDate: DateTime.parse(json['next_due_date'] as String),
      endDate: json['end_date'] != null ? DateTime.parse(json['end_date'] as String) : null,
      totalInstallments: totalInst,
      paidInstallments: paidInst,
      remainingInstallments: remInst < 0 ? 0 : remInst,
      interestRate: json['interest_rate'] != null ? (json['interest_rate'] as num).toDouble() : null,
      documentPath: json['document_path'] as String?,
      signedDocumentUrl: signedUrl,
      description: json['description'] as String?,
      status: json['status'] as String? ?? 'Active',
      createdAt: json['created_at'] != null ? DateTime.parse(json['created_at'] as String) : null,
      updatedAt: json['updated_at'] != null ? DateTime.parse(json['updated_at'] as String) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'emi_name': emiName,
      'finance_company': financeCompany,
      'loan_account_ref': loanAccountRef,
      'loan_amount': loanAmount,
      'emi_amount': emiAmount,
      'frequency': frequency,
      'start_date': startDate.toIso8601String().split('T')[0],
      'next_due_date': nextDueDate.toIso8601String().split('T')[0],
      'end_date': endDate?.toIso8601String().split('T')[0],
      'total_installments': totalInstallments,
      'paid_installments': paidInstallments,
      'remaining_installments': remainingInstallments,
      'interest_rate': interestRate,
      'document_path': documentPath,
      'description': description,
      'status': status,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
  }

  EmiModel copyWith({
    String? emiName,
    String? financeCompany,
    String? loanAccountRef,
    double? loanAmount,
    double? emiAmount,
    String? frequency,
    DateTime? startDate,
    DateTime? nextDueDate,
    DateTime? endDate,
    int? totalInstallments,
    int? paidInstallments,
    int? remainingInstallments,
    double? interestRate,
    String? documentPath,
    String? signedDocumentUrl,
    String? description,
    String? status,
  }) {
    return EmiModel(
      id: id,
      userId: userId,
      emiName: emiName ?? this.emiName,
      financeCompany: financeCompany ?? this.financeCompany,
      loanAccountRef: loanAccountRef ?? this.loanAccountRef,
      loanAmount: loanAmount ?? this.loanAmount,
      emiAmount: emiAmount ?? this.emiAmount,
      frequency: frequency ?? this.frequency,
      startDate: startDate ?? this.startDate,
      nextDueDate: nextDueDate ?? this.nextDueDate,
      endDate: endDate ?? this.endDate,
      totalInstallments: totalInstallments ?? this.totalInstallments,
      paidInstallments: paidInstallments ?? this.paidInstallments,
      remainingInstallments: remainingInstallments ?? this.remainingInstallments,
      interestRate: interestRate ?? this.interestRate,
      documentPath: documentPath ?? this.documentPath,
      signedDocumentUrl: signedDocumentUrl ?? this.signedDocumentUrl,
      description: description ?? this.description,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: DateTime.now().toUtc(),
    );
  }
}
