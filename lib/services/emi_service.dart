import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../config/supabase_config.dart';
import '../models/emi_model.dart';
import 'storage_service.dart';

class EmiService {
  final SupabaseClient _client = SupabaseConfig.client;
  final StorageService _storageService = StorageService();

  Future<List<EmiModel>> getEmis({
    String? statusFilter, // ALL, Active, Completed
    String? searchQuery,
  }) async {
    dynamic query = _client.from('emis').select();

    if (statusFilter != null && statusFilter != 'ALL') {
      query = query.eq('status', statusFilter);
    }

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final term = '%${searchQuery.trim()}%';
      query = query.or('emi_name.ilike.$term,finance_company.ilike.$term');
    }

    query = query.order('next_due_date', ascending: true);

    final response = await query;
    final List<EmiModel> emis = [];

    for (final item in response as List) {
      final emi = EmiModel.fromJson(item);
      final signedUrl = await _storageService.getSignedUrl(emi.documentPath);
      emis.add(emi.copyWith(signedDocumentUrl: signedUrl));
    }

    return emis;
  }

  Future<EmiModel> createEmi({
    required String userId,
    required String emiName,
    required double loanAmount,
    required double emiAmount,
    required String frequency,
    required DateTime startDate,
    required DateTime nextDueDate,
    required int totalInstallments,
    int paidInstallments = 0,
    DateTime? endDate,
    String? financeCompany,
    String? loanAccountRef,
    double? interestRate,
    String? description,
    Uint8List? documentBytes,
    String? documentName,
  }) async {
    final emiId = const Uuid().v4();

    String? documentPath;
    if (documentBytes != null) {
      documentPath = await _storageService.uploadFileBytes(
        bytes: documentBytes,
        fileName: documentName ?? 'emi_doc.jpg',
        userId: userId,
        recordId: emiId,
        folderPrefix: 'emis',
      );
    }

    final remainingInstallments = (totalInstallments - paidInstallments).clamp(0, totalInstallments);
    final status = remainingInstallments == 0 ? 'Completed' : 'Active';

    final data = {
      'id': emiId,
      'user_id': userId,
      'emi_name': emiName.trim(),
      'finance_company': financeCompany?.trim().isEmpty == true ? null : financeCompany?.trim(),
      'loan_account_ref': loanAccountRef?.trim().isEmpty == true ? null : loanAccountRef?.trim(),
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
      'description': description?.trim().isEmpty == true ? null : description?.trim(),
      'status': status,
      'created_at': DateTime.now().toUtc().toIso8601String(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };

    final response = await _client.from('emis').insert(data).select().single();
    final signedUrl = await _storageService.getSignedUrl(documentPath);
    return EmiModel.fromJson(response, signedUrl: signedUrl);
  }

  Future<EmiModel> updateEmi({
    required EmiModel existingEmi,
    required String emiName,
    required double loanAmount,
    required double emiAmount,
    required String frequency,
    required DateTime startDate,
    required DateTime nextDueDate,
    required int totalInstallments,
    required int paidInstallments,
    DateTime? endDate,
    String? financeCompany,
    String? loanAccountRef,
    double? interestRate,
    String? description,
    Uint8List? newDocumentBytes,
    String? newDocumentName,
    bool removeDocument = false,
  }) async {
    String? documentPath = existingEmi.documentPath;
    if (removeDocument) {
      await _storageService.deleteImage(existingEmi.documentPath);
      documentPath = null;
    } else if (newDocumentBytes != null) {
      final newPath = await _storageService.uploadFileBytes(
        bytes: newDocumentBytes,
        fileName: newDocumentName ?? 'emi_doc.jpg',
        userId: existingEmi.userId,
        recordId: existingEmi.id,
        folderPrefix: 'emis',
      );
      await _storageService.deleteImage(existingEmi.documentPath);
      documentPath = newPath;
    }

    final safePaid = paidInstallments.clamp(0, totalInstallments);
    final remaining = (totalInstallments - safePaid).clamp(0, totalInstallments);
    final status = remaining == 0 ? 'Completed' : 'Active';

    final updateData = {
      'emi_name': emiName.trim(),
      'finance_company': financeCompany?.trim().isEmpty == true ? null : financeCompany?.trim(),
      'loan_account_ref': loanAccountRef?.trim().isEmpty == true ? null : loanAccountRef?.trim(),
      'loan_amount': loanAmount,
      'emi_amount': emiAmount,
      'frequency': frequency,
      'start_date': startDate.toIso8601String().split('T')[0],
      'next_due_date': nextDueDate.toIso8601String().split('T')[0],
      'end_date': endDate?.toIso8601String().split('T')[0],
      'total_installments': totalInstallments,
      'paid_installments': safePaid,
      'remaining_installments': remaining,
      'interest_rate': interestRate,
      'document_path': documentPath,
      'description': description?.trim().isEmpty == true ? null : description?.trim(),
      'status': status,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };

    final response = await _client
        .from('emis')
        .update(updateData)
        .eq('id', existingEmi.id)
        .select()
        .single();

    final signedUrl = await _storageService.getSignedUrl(documentPath);
    return EmiModel.fromJson(response, signedUrl: signedUrl);
  }

  /// Marks 1 EMI installment as paid and advances next_due_date
  Future<EmiModel> markInstallmentPaid(EmiModel emi) async {
    if (emi.isCompleted) return emi;

    final nextPaid = (emi.paidInstallments + 1).clamp(0, emi.totalInstallments);
    final nextRemaining = (emi.totalInstallments - nextPaid).clamp(0, emi.totalInstallments);
    final nextStatus = nextRemaining == 0 ? 'Completed' : 'Active';
    final nextDue = nextRemaining == 0
        ? emi.nextDueDate
        : emi.calculateNextDueDateAfterPayment();

    final response = await _client
        .from('emis')
        .update({
          'paid_installments': nextPaid,
          'remaining_installments': nextRemaining,
          'next_due_date': nextDue.toIso8601String().split('T')[0],
          'status': nextStatus,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', emi.id)
        .select()
        .single();

    return EmiModel.fromJson(response, signedUrl: emi.signedDocumentUrl);
  }

  /// Allows manual correction of paid installments if user made a mistake
  Future<EmiModel> updateInstallmentCount({
    required EmiModel emi,
    required int paidInstallments,
    required DateTime nextDueDate,
  }) async {
    final safePaid = paidInstallments.clamp(0, emi.totalInstallments);
    final remaining = (emi.totalInstallments - safePaid).clamp(0, emi.totalInstallments);
    final status = remaining == 0 ? 'Completed' : 'Active';

    final response = await _client
        .from('emis')
        .update({
          'paid_installments': safePaid,
          'remaining_installments': remaining,
          'next_due_date': nextDueDate.toIso8601String().split('T')[0],
          'status': status,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', emi.id)
        .select()
        .single();

    return EmiModel.fromJson(response, signedUrl: emi.signedDocumentUrl);
  }

  Future<void> deleteEmi(EmiModel emi) async {
    await _client.from('emis').delete().eq('id', emi.id);
    await _storageService.deleteImage(emi.documentPath);
  }
}
