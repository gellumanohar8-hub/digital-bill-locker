import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../config/supabase_config.dart';
import '../models/bill_model.dart';
import 'storage_service.dart';

class BillService {
  final SupabaseClient _client = SupabaseConfig.client;
  final StorageService _storageService = StorageService();

  /// Fetches all bills for the authenticated user with categories & signed URLs
  Future<List<BillModel>> getBills({
    String? categoryId,
    String? paymentStatus,
    String? searchQuery,
    bool sortByNewest = true,
    bool sortByAmount = false,
  }) async {
    dynamic query = _client.from('bills').select('*, categories(name)');

    if (categoryId != null && categoryId.isNotEmpty) {
      query = query.eq('category_id', categoryId);
    }

    if (paymentStatus != null && paymentStatus.isNotEmpty && paymentStatus != 'ALL') {
      query = query.eq('payment_status', paymentStatus);
    }

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final term = '%${searchQuery.trim()}%';
      query = query.or('bill_name.ilike.$term,vendor_name.ilike.$term');
    }

    if (sortByAmount) {
      query = query.order('total_amount', ascending: false);
    } else {
      query = query.order('bill_date', ascending: !sortByNewest);
    }

    final response = await query;
    final List<BillModel> bills = [];

    for (final item in response as List) {
      final bill = BillModel.fromJson(item);
      final signedUrl = await _storageService.getSignedUrl(bill.imagePath);
      bills.add(bill.copyWith(signedImageUrl: signedUrl));
    }

    return bills;
  }

  /// Fetch single bill by ID
  Future<BillModel?> getBillById(String id) async {
    final response = await _client
        .from('bills')
        .select('*, categories(name)')
        .eq('id', id)
        .maybeSingle();

    if (response == null) return null;

    final bill = BillModel.fromJson(response);
    final signedUrl = await _storageService.getSignedUrl(bill.imagePath);
    return bill.copyWith(signedImageUrl: signedUrl);
  }

  /// Creates a new bill with image upload (bytes-compatible across Web and Mobile)
  Future<BillModel> createBill({
    required String userId,
    required String billName,
    required Uint8List imageBytes,
    required String imageName,
    required DateTime billDate,
    required double totalAmount,
    required double paidAmount,
    String? categoryId,
    String? vendorName,
    String? description,
  }) async {
    final billId = const Uuid().v4();

    // 1. Upload image to private bucket
    final imagePath = await _storageService.uploadBillImageBytes(
      bytes: imageBytes,
      fileName: imageName,
      userId: userId,
      billId: billId,
    );

    // 2. Calculations
    final remainingAmount = totalAmount - paidAmount;
    final paymentStatus = PaymentStatus.calculate(totalAmount, paidAmount);

    // 3. Save to database
    final billData = {
      'id': billId,
      'user_id': userId,
      'category_id': categoryId,
      'bill_name': billName.trim(),
      'image_path': imagePath,
      'vendor_name': vendorName?.trim().isEmpty == true ? null : vendorName?.trim(),
      'bill_date': billDate.toIso8601String().split('T')[0],
      'total_amount': totalAmount,
      'paid_amount': paidAmount,
      'remaining_amount': remainingAmount < 0 ? 0.0 : remainingAmount,
      'payment_status': paymentStatus.value,
      'description': description?.trim().isEmpty == true ? null : description?.trim(),
      'created_at': DateTime.now().toUtc().toIso8601String(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };

    final response = await _client
        .from('bills')
        .insert(billData)
        .select('*, categories(name)')
        .single();

    final signedUrl = await _storageService.getSignedUrl(imagePath);
    return BillModel.fromJson(response, signedUrl: signedUrl);
  }

  /// Updates existing bill with optional image replacement
  Future<BillModel> updateBill({
    required BillModel existingBill,
    required String billName,
    required DateTime billDate,
    required double totalAmount,
    required double paidAmount,
    Uint8List? newImageBytes,
    String? newImageName,
    String? categoryId,
    String? vendorName,
    String? description,
  }) async {
    String imagePath = existingBill.imagePath;

    // Handle image replacement if provided
    if (newImageBytes != null && newImageName != null) {
      final newImagePath = await _storageService.uploadBillImageBytes(
        bytes: newImageBytes,
        fileName: newImageName,
        userId: existingBill.userId,
        billId: existingBill.id,
      );
      // Remove old image safely
      await _storageService.deleteImage(existingBill.imagePath);
      imagePath = newImagePath;
    }

    final remainingAmount = totalAmount - paidAmount;
    final paymentStatus = PaymentStatus.calculate(totalAmount, paidAmount);

    final updateData = {
      'category_id': categoryId,
      'bill_name': billName.trim(),
      'image_path': imagePath,
      'vendor_name': vendorName?.trim().isEmpty == true ? null : vendorName?.trim(),
      'bill_date': billDate.toIso8601String().split('T')[0],
      'total_amount': totalAmount,
      'paid_amount': paidAmount,
      'remaining_amount': remainingAmount < 0 ? 0.0 : remainingAmount,
      'payment_status': paymentStatus.value,
      'description': description?.trim().isEmpty == true ? null : description?.trim(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };

    final response = await _client
        .from('bills')
        .update(updateData)
        .eq('id', existingBill.id)
        .select('*, categories(name)')
        .single();

    final signedUrl = await _storageService.getSignedUrl(imagePath);
    return BillModel.fromJson(response, signedUrl: signedUrl);
  }

  /// Updates only the paid amount for quick payment management
  Future<BillModel> updatePaymentAmount({
    required BillModel bill,
    required double newPaidAmount,
  }) async {
    final remainingAmount = bill.totalAmount - newPaidAmount;
    final paymentStatus = PaymentStatus.calculate(bill.totalAmount, newPaidAmount);

    final response = await _client
        .from('bills')
        .update({
          'paid_amount': newPaidAmount,
          'remaining_amount': remainingAmount < 0 ? 0.0 : remainingAmount,
          'payment_status': paymentStatus.value,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', bill.id)
        .select('*, categories(name)')
        .single();

    final signedUrl = await _storageService.getSignedUrl(bill.imagePath);
    return BillModel.fromJson(response, signedUrl: signedUrl);
  }

  /// Deletes a bill and its associated cloud image
  Future<void> deleteBill(BillModel bill) async {
    // Delete database entry first
    await _client.from('bills').delete().eq('id', bill.id);
    // Delete image from private bucket
    await _storageService.deleteImage(bill.imagePath);
  }
}
