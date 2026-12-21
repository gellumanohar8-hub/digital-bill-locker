import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../config/supabase_config.dart';
import '../models/bill_model.dart';
import 'storage_service.dart';

class BillService {
  final SupabaseClient _client = SupabaseConfig.client;
  final StorageService _storageService = StorageService();

  /// Fetches bills for the authenticated user with categories & signed URLs
  Future<List<BillModel>> getBills({
    String? categoryId,
    String? paymentStatus,
    String? searchQuery,
    bool includeArchived = false,
    bool onlyArchived = false,
    bool onlyFavorites = false,
    String sortBy = 'newest', // newest, oldest, highest, lowest, due_date
  }) async {
    dynamic query = _client.from('bills').select('*, categories(name)');

    if (onlyArchived) {
      query = query.eq('is_archived', true);
    } else if (!includeArchived) {
      query = query.eq('is_archived', false);
    }

    if (onlyFavorites) {
      query = query.eq('is_favorite', true);
    }

    if (categoryId != null && categoryId.isNotEmpty) {
      query = query.eq('category_id', categoryId);
    }

    if (paymentStatus != null && paymentStatus.isNotEmpty && paymentStatus != 'ALL') {
      query = query.eq('payment_status', paymentStatus);
    }

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final term = '%${searchQuery.trim()}%';
      query = query.or('bill_name.ilike.$term,vendor_name.ilike.$term,bill_number.ilike.$term');
    }

    switch (sortBy) {
      case 'oldest':
        query = query.order('bill_date', ascending: true);
        break;
      case 'highest':
        query = query.order('total_amount', ascending: false);
        break;
      case 'lowest':
        query = query.order('total_amount', ascending: true);
        break;
      case 'due_date':
        query = query.order('due_date', ascending: true);
        break;
      case 'newest':
      default:
        query = query.order('bill_date', ascending: false);
        break;
    }

    final response = await query;
    final List<BillModel> bills = [];

    for (final item in response as List) {
      final bill = BillModel.fromJson(item);
      final signedImage = await _storageService.getSignedUrl(bill.imagePath);
      final signedAttachment = await _storageService.getSignedUrl(bill.attachmentPath);
      bills.add(bill.copyWith(
        signedImageUrl: signedImage,
        signedAttachmentUrl: signedAttachment,
      ));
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
    final signedImage = await _storageService.getSignedUrl(bill.imagePath);
    final signedAttachment = await _storageService.getSignedUrl(bill.attachmentPath);
    return bill.copyWith(
      signedImageUrl: signedImage,
      signedAttachmentUrl: signedAttachment,
    );
  }

  /// Creates a new bill (image and PDF attachment are both optional)
  Future<BillModel> createBill({
    required String userId,
    required String billName,
    required DateTime billDate,
    required double totalAmount,
    required double paidAmount,
    Uint8List? imageBytes,
    String? imageName,
    Uint8List? attachmentBytes,
    String? attachmentName,
    String? categoryId,
    String? vendorName,
    String? billNumber,
    DateTime? dueDate,
    String? description,
    bool isFavorite = false,
  }) async {
    final billId = const Uuid().v4();

    String? imagePath;
    if (imageBytes != null) {
      imagePath = await _storageService.uploadFileBytes(
        bytes: imageBytes,
        fileName: imageName ?? 'bill.jpg',
        userId: userId,
        recordId: billId,
      );
    }

    String? attachmentPath;
    if (attachmentBytes != null) {
      attachmentPath = await _storageService.uploadFileBytes(
        bytes: attachmentBytes,
        fileName: attachmentName ?? 'attachment.pdf',
        userId: userId,
        recordId: billId,
        folderPrefix: 'attachments',
      );
    }

    final remainingAmount = totalAmount - paidAmount;
    final paymentStatus = PaymentStatus.calculate(totalAmount, paidAmount);

    final billData = {
      'id': billId,
      'user_id': userId,
      'category_id': categoryId,
      'bill_name': billName.trim(),
      'image_path': imagePath,
      'attachment_path': attachmentPath,
      'vendor_name': vendorName?.trim().isEmpty == true ? null : vendorName?.trim(),
      'bill_number': billNumber?.trim().isEmpty == true ? null : billNumber?.trim(),
      'bill_date': billDate.toIso8601String().split('T')[0],
      'due_date': dueDate?.toIso8601String().split('T')[0],
      'total_amount': totalAmount,
      'paid_amount': paidAmount,
      'remaining_amount': remainingAmount < 0 ? 0.0 : remainingAmount,
      'payment_status': paymentStatus.value,
      'description': description?.trim().isEmpty == true ? null : description?.trim(),
      'is_favorite': isFavorite,
      'is_archived': false,
      'created_at': DateTime.now().toUtc().toIso8601String(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };

    final response = await _client
        .from('bills')
        .insert(billData)
        .select('*, categories(name)')
        .single();

    final signedUrl = await _storageService.getSignedUrl(imagePath);
    final signedAttachmentUrl = await _storageService.getSignedUrl(attachmentPath);
    return BillModel.fromJson(
      response,
      signedUrl: signedUrl,
      signedAttachmentUrl: signedAttachmentUrl,
    );
  }

  /// Updates existing bill with optional image/attachment replacement or removal
  Future<BillModel> updateBill({
    required BillModel existingBill,
    required String billName,
    required DateTime billDate,
    required double totalAmount,
    required double paidAmount,
    Uint8List? newImageBytes,
    String? newImageName,
    bool removeImage = false,
    Uint8List? newAttachmentBytes,
    String? newAttachmentName,
    bool removeAttachment = false,
    String? categoryId,
    String? vendorName,
    String? billNumber,
    DateTime? dueDate,
    String? description,
  }) async {
    String? imagePath = existingBill.imagePath;
    if (removeImage) {
      await _storageService.deleteImage(existingBill.imagePath);
      imagePath = null;
    } else if (newImageBytes != null) {
      final newPath = await _storageService.uploadFileBytes(
        bytes: newImageBytes,
        fileName: newImageName ?? 'bill.jpg',
        userId: existingBill.userId,
        recordId: existingBill.id,
      );
      await _storageService.deleteImage(existingBill.imagePath);
      imagePath = newPath;
    }

    String? attachmentPath = existingBill.attachmentPath;
    if (removeAttachment) {
      await _storageService.deleteImage(existingBill.attachmentPath);
      attachmentPath = null;
    } else if (newAttachmentBytes != null) {
      final newAttPath = await _storageService.uploadFileBytes(
        bytes: newAttachmentBytes,
        fileName: newAttachmentName ?? 'attachment.pdf',
        userId: existingBill.userId,
        recordId: existingBill.id,
        folderPrefix: 'attachments',
      );
      await _storageService.deleteImage(existingBill.attachmentPath);
      attachmentPath = newAttPath;
    }

    final remainingAmount = totalAmount - paidAmount;
    final paymentStatus = PaymentStatus.calculate(totalAmount, paidAmount);

    final updateData = {
      'category_id': categoryId,
      'bill_name': billName.trim(),
      'image_path': imagePath,
      'attachment_path': attachmentPath,
      'vendor_name': vendorName?.trim().isEmpty == true ? null : vendorName?.trim(),
      'bill_number': billNumber?.trim().isEmpty == true ? null : billNumber?.trim(),
      'bill_date': billDate.toIso8601String().split('T')[0],
      'due_date': dueDate?.toIso8601String().split('T')[0],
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
    final signedAttachmentUrl = await _storageService.getSignedUrl(attachmentPath);
    return BillModel.fromJson(
      response,
      signedUrl: signedUrl,
      signedAttachmentUrl: signedAttachmentUrl,
    );
  }

  /// Updates only the paid amount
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

    return BillModel.fromJson(
      response,
      signedUrl: bill.signedImageUrl,
      signedAttachmentUrl: bill.signedAttachmentUrl,
    );
  }

  /// Toggle favorite status
  Future<BillModel> toggleFavorite(BillModel bill) async {
    final next = !bill.isFavorite;
    final response = await _client
        .from('bills')
        .update({
          'is_favorite': next,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', bill.id)
        .select('*, categories(name)')
        .single();

    return BillModel.fromJson(
      response,
      signedUrl: bill.signedImageUrl,
      signedAttachmentUrl: bill.signedAttachmentUrl,
    );
  }

  /// Toggle archive status
  Future<BillModel> toggleArchive(BillModel bill) async {
    final next = !bill.isArchived;
    final response = await _client
        .from('bills')
        .update({
          'is_archived': next,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', bill.id)
        .select('*, categories(name)')
        .single();

    return BillModel.fromJson(
      response,
      signedUrl: bill.signedImageUrl,
      signedAttachmentUrl: bill.signedAttachmentUrl,
    );
  }

  /// Deletes a bill and its associated cloud files
  Future<void> deleteBill(BillModel bill) async {
    await _client.from('bills').delete().eq('id', bill.id);
    await _storageService.deleteImage(bill.imagePath);
    await _storageService.deleteImage(bill.attachmentPath);
  }
}
