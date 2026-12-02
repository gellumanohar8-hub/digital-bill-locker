import 'package:flutter_test/flutter_test.dart';
import 'package:digital_bill_locker/models/bill_model.dart';
import 'package:digital_bill_locker/utils/validators.dart';

void main() {
  group('Payment Status Calculation Tests', () {
    test('Calculates UNPAID when paid amount is 0', () {
      final status = PaymentStatus.calculate(1000.0, 0.0);
      expect(status, equals(PaymentStatus.unpaid));
    });

    test('Calculates PARTIALLY PAID when paid amount is greater than 0 but less than total', () {
      final status = PaymentStatus.calculate(1000.0, 450.0);
      expect(status, equals(PaymentStatus.partiallyPaid));
    });

    test('Calculates PAID when paid amount equals total amount', () {
      final status = PaymentStatus.calculate(1000.0, 1000.0);
      expect(status, equals(PaymentStatus.paid));
    });

    test('Calculates PAID when paid amount exceeds total amount (overpayment safeguard)', () {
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

    test('Validates total amount correctly', () {
      expect(Validators.validateTotalAmount(''), isNotNull);
      expect(Validators.validateTotalAmount('0'), isNotNull);
      expect(Validators.validateTotalAmount('-50'), isNotNull);
      expect(Validators.validateTotalAmount('abc'), isNotNull);
      expect(Validators.validateTotalAmount('150.50'), isNull);
    });

    test('Validates paid amount does not exceed total amount', () {
      expect(Validators.validatePaidAmount('200', 100), isNotNull);
      expect(Validators.validatePaidAmount('-10', 100), isNotNull);
      expect(Validators.validatePaidAmount('50', 100), isNull);
      expect(Validators.validatePaidAmount('100', 100), isNull);
      expect(Validators.validatePaidAmount('0', 100), isNull);
    });
  });

  group('Bill Model Serialization and Calculations', () {
    test('Correctly calculates remaining amount in JSON serialization', () {
      final now = DateTime.now();
      final bill = BillModel(
        id: 'test-uuid-1',
        userId: 'user-uuid-1',
        billName: 'Fertiliser Purchase',
        imagePath: 'user-uuid-1/test-uuid-1/photo.jpg',
        billDate: now,
        totalAmount: 5000.0,
        paidAmount: 2000.0,
        remainingAmount: 3000.0,
        paymentStatus: PaymentStatus.partiallyPaid,
      );

      final json = bill.toJson();
      expect(json['total_amount'], equals(5000.0));
      expect(json['paid_amount'], equals(2000.0));
      expect(json['remaining_amount'], equals(3000.0));
      expect(json['payment_status'], equals('PARTIALLY PAID'));
    });
  });
}
