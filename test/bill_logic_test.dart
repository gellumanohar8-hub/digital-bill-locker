import 'package:flutter_test/flutter_test.dart';
import 'package:digital_bill_locker/models/bill_model.dart';
import 'package:digital_bill_locker/models/emi_model.dart';
import 'package:digital_bill_locker/services/export_service.dart';
import 'package:digital_bill_locker/utils/validators.dart';

void main() {
  group('Payment Status Calculation Tests', () {
    test('Test Case 1: Total 10000, Paid 0 -> Remaining 10000 and UNPAID', () {
      const total = 10000.0;
      const paid = 0.0;
      const remaining = total - paid;
      final status = PaymentStatus.calculate(total, paid);
      expect(remaining, equals(10000.0));
      expect(status, equals(PaymentStatus.unpaid));
    });

    test('Calculates PARTIALLY PAID when paid amount > 0 and < total', () {
      final status = PaymentStatus.calculate(10000.0, 4000.0);
      expect(status, equals(PaymentStatus.partiallyPaid));
    });

    test('Calculates PAID when paid amount equals total amount', () {
      final status = PaymentStatus.calculate(10000.0, 10000.0);
      expect(status, equals(PaymentStatus.paid));
    });

    test('Calculates PAID when paid amount exceeds total amount (safeguard)', () {
      final status = PaymentStatus.calculate(1000.0, 1200.0);
      expect(status, equals(PaymentStatus.paid));
    });
  });

  group('Validation Logic Tests', () {
    test('Validates required fields correctly', () {
      expect(Validators.validateRequired('', 'Bill Name'), isNotNull);
      expect(Validators.validateRequired('   ', 'Bill Name'), isNotNull);
      expect(Validators.validateRequired('Electricity Bill', 'Bill Name'), isNull);
    });

    test('Validates email format correctly', () {
      expect(Validators.validateEmail(''), isNotNull);
      expect(Validators.validateEmail('invalid-email'), isNotNull);
      expect(Validators.validateEmail('user@test.com'), isNull);
    });

    test('Validates password rules correctly', () {
      expect(Validators.validatePassword('123'), isNotNull);
      expect(Validators.validatePassword('secure123'), isNull);
    });

    test('Validates total amount and positive integers correctly', () {
      expect(Validators.validateTotalAmount('0'), isNotNull);
      expect(Validators.validateTotalAmount('-50'), isNotNull);
      expect(Validators.validateTotalAmount('150.50'), isNull);
      expect(Validators.validatePositiveInteger('0', 'Installments'), isNotNull);
      expect(Validators.validatePositiveInteger('24', 'Installments'), isNull);
    });

    test('Validates paid amount does not exceed total amount', () {
      expect(Validators.validatePaidAmount('200', 100), isNotNull);
      expect(Validators.validatePaidAmount('-10', 100), isNotNull);
      expect(Validators.validatePaidAmount('50', 100), isNull);
      expect(Validators.validatePaidAmount('100', 100), isNull);
    });
  });

  group('Bill Model Tests (Optional Image, Due Status, Archive, Favorite)', () {
    test('Supports saving bill without image and tracks due status', () {
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      final bill = BillModel(
        id: 'bill-1',
        userId: 'user-1',
        billName: 'Water Bill',
        imagePath: null,
        billDate: DateTime.now(),
        dueDate: yesterday,
        totalAmount: 500.0,
        paidAmount: 0.0,
        remainingAmount: 500.0,
        paymentStatus: PaymentStatus.unpaid,
        isFavorite: true,
        isArchived: false,
      );

      expect(bill.hasImage, isFalse);
      expect(bill.isOverdue, isTrue);
      expect(bill.dueStatusLabel, equals('Overdue'));
      expect(bill.toJson()['image_path'], isNull);
      expect(bill.toJson()['is_favorite'], isTrue);
    });
  });

  group('EMI Model Tests', () {
    test('Calculates progress, estimated remaining payments, and next due date', () {
      final emi = EmiModel(
        id: 'emi-1',
        userId: 'user-1',
        emiName: 'Tractor Loan',
        financeCompany: 'SBI',
        loanAmount: 500000.0,
        emiAmount: 15000.0,
        frequency: 'Monthly',
        startDate: DateTime(2026, 1, 5),
        nextDueDate: DateTime(2026, 12, 5),
        totalInstallments: 36,
        paidInstallments: 12,
        remainingInstallments: 24,
      );

      expect(emi.progress, closeTo(12 / 36, 0.001));
      expect(emi.estimatedRemainingPayments, equals(24 * 15000.0));
      expect(emi.isCompleted, isFalse);

      final nextDue = emi.calculateNextDueDateAfterPayment();
      expect(nextDue, equals(DateTime(2027, 1, 5)));
    });
  });

  group('Export Service Tests', () {
    test('Generates valid CSV with header and escaped values', () {
      final bills = [
        BillModel(
          id: 'b1',
          userId: 'u1',
          billName: 'Shop, Item',
          categoryName: 'Household',
          billDate: DateTime(2026, 12, 1),
          totalAmount: 1000.0,
          paidAmount: 400.0,
          remainingAmount: 600.0,
          paymentStatus: PaymentStatus.partiallyPaid,
        ),
      ];

      final csv = ExportService.generateCsvContent(bills);
      expect(csv, contains('Bill Name,Vendor,Category'));
      expect(csv, contains('"Shop, Item"'));
      expect(csv, contains('PARTIALLY PAID'));
    });
  });
}
