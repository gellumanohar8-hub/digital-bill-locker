import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import '../models/bill_model.dart';
import '../utils/formatters.dart';

class ExportService {
  static String generateCsvContent(List<BillModel> bills) {
    final buffer = StringBuffer();
    buffer.writeln('Bill Name,Vendor,Category,Bill Number,Bill Date,Due Date,Total Amount,Paid Amount,Remaining Amount,Status');

    for (final b in bills) {
      final row = [
        _escapeCsv(b.billName),
        _escapeCsv(b.vendorName ?? ''),
        _escapeCsv(b.categoryName ?? ''),
        _escapeCsv(b.billNumber ?? ''),
        Formatters.formatDate(b.billDate),
        b.dueDate != null ? Formatters.formatDate(b.dueDate!) : '',
        b.totalAmount.toStringAsFixed(2),
        b.paidAmount.toStringAsFixed(2),
        b.remainingAmount.toStringAsFixed(2),
        b.paymentStatus.value,
      ];
      buffer.writeln(row.join(','));
    }
    return buffer.toString();
  }

  static String _escapeCsv(String value) {
    if (value.contains(',') || value.contains('"') || value.contains('\n')) {
      return '"${value.replaceAll('"', '""')}"';
    }
    return value;
  }

  static Future<void> shareBillsAsCsv(List<BillModel> bills) async {
    final csv = generateCsvContent(bills);
    final bytes = Uint8List.fromList(utf8.encode(csv));

    if (kIsWeb) {
      await Share.shareXFiles([
        XFile.fromData(bytes, name: 'digital_bill_locker_bills.csv', mimeType: 'text/csv'),
      ], text: 'Digital Bill Locker - Bills Export');
      return;
    }

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/digital_bill_locker_bills.csv');
    await file.writeAsBytes(bytes);
    await Share.shareXFiles([XFile(file.path)], text: 'Digital Bill Locker - Bills Export');
  }

  static Future<void> shareBillsAsPdf(List<BillModel> bills) async {
    final pdf = pw.Document();

    final totalAmount = bills.fold<double>(0, (sum, b) => sum + b.totalAmount);
    final totalPaid = bills.fold<double>(0, (sum, b) => sum + b.paidAmount);
    final totalRemaining = bills.fold<double>(0, (sum, b) => sum + b.remainingAmount);

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Text(
              'Digital Bill Locker - Bills Report',
              style: const pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Text('Generated on ${Formatters.formatDateTime(DateTime.now())}'),
          pw.SizedBox(height: 12),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('Total Bills: ${bills.length}'),
              pw.Text('Total: INR ${totalAmount.toStringAsFixed(2)}'),
              pw.Text('Paid: INR ${totalPaid.toStringAsFixed(2)}'),
              pw.Text('Due: INR ${totalRemaining.toStringAsFixed(2)}'),
            ],
          ),
          pw.SizedBox(height: 16),
          pw.TableHelper.fromTextArray(
            headers: const ['Bill Name', 'Category', 'Date', 'Total', 'Paid', 'Status'],
            data: bills.map((b) => [
              b.billName,
              b.categoryName ?? '-',
              Formatters.formatDate(b.billDate),
              b.totalAmount.toStringAsFixed(2),
              b.paidAmount.toStringAsFixed(2),
              b.paymentStatus.value,
            ]).toList(),
          ),
        ],
      ),
    );

    final bytes = await pdf.save();
    if (kIsWeb) {
      await Share.shareXFiles([
        XFile.fromData(bytes, name: 'digital_bill_locker_report.pdf', mimeType: 'application/pdf'),
      ], text: 'Digital Bill Locker - Bills Report');
      return;
    }

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/digital_bill_locker_report.pdf');
    await file.writeAsBytes(bytes);
    await Share.shareXFiles([XFile(file.path)], text: 'Digital Bill Locker - Bills Report');
  }

  static Future<void> shareSingleBill(BillModel bill) async {
    final summary = StringBuffer()
      ..writeln('Bill: ${bill.billName}')
      ..writeln('Date: ${Formatters.formatDate(bill.billDate)}')
      ..writeln('Category: ${bill.categoryName ?? "Unassigned"}')
      ..writeln('Vendor: ${bill.vendorName ?? "N/A"}')
      ..writeln('Total Amount: ${Formatters.formatCurrency(bill.totalAmount)}')
      ..writeln('Paid Amount: ${Formatters.formatCurrency(bill.paidAmount)}')
      ..writeln('Remaining: ${Formatters.formatCurrency(bill.remainingAmount)}')
      ..writeln('Status: ${bill.paymentStatus.value}');
    if (bill.dueDate != null) {
      summary.writeln('Due Date: ${Formatters.formatDate(bill.dueDate!)}');
    }
    if (bill.signedImageUrl != null && bill.signedImageUrl!.isNotEmpty) {
      summary.writeln('Document Link: ${bill.signedImageUrl}');
    }
    await Share.share(summary.toString());
  }
}
