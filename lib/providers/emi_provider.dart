import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../models/emi_model.dart';
import '../services/emi_service.dart';
import '../services/notification_service.dart';

class EmiProvider with ChangeNotifier {
  final EmiService _emiService = EmiService();
  final NotificationService _notificationService = NotificationService();

  List<EmiModel> _emis = [];
  bool _isLoading = false;
  String? _errorMessage;
  String _statusFilter = 'ALL'; // ALL, Active, Completed
  String _searchQuery = '';

  bool _remindersEnabled = true;
  int _reminderDaysBefore = 1;

  List<EmiModel> get emis => _emis;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get statusFilter => _statusFilter;
  String get searchQuery => _searchQuery;

  List<EmiModel> get activeEmis => _emis.where((e) => !e.isCompleted).toList();
  List<EmiModel> get completedEmis => _emis.where((e) => e.isCompleted).toList();
  List<EmiModel> get overdueEmis => _emis.where((e) => e.isOverdue).toList();
  List<EmiModel> get upcomingEmis => _emis.where((e) => !e.isCompleted && !e.isOverdue).toList();

  int get totalEmiCount => _emis.length;
  int get activeEmiCount => activeEmis.length;

  void updateReminderSettings({required bool enabled, required int daysBefore}) {
    _remindersEnabled = enabled;
    _reminderDaysBefore = daysBefore;
  }

  Future<void> fetchEmis() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _emis = await _emiService.getEmis(
        statusFilter: _statusFilter,
        searchQuery: _searchQuery,
      );
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setStatusFilter(String status) {
    _statusFilter = status;
    fetchEmis();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    fetchEmis();
  }

  Future<bool> createEmi({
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
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final emi = await _emiService.createEmi(
        userId: userId,
        emiName: emiName,
        loanAmount: loanAmount,
        emiAmount: emiAmount,
        frequency: frequency,
        startDate: startDate,
        nextDueDate: nextDueDate,
        totalInstallments: totalInstallments,
        paidInstallments: paidInstallments,
        endDate: endDate,
        financeCompany: financeCompany,
        loanAccountRef: loanAccountRef,
        interestRate: interestRate,
        description: description,
        documentBytes: documentBytes,
        documentName: documentName,
      );
      _emis.insert(0, emi);
      await _notificationService.scheduleEmiReminder(
        emi: emi,
        daysBefore: _reminderDaysBefore,
        remindersEnabled: _remindersEnabled,
      );
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateEmi({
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
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = await _emiService.updateEmi(
        existingEmi: existingEmi,
        emiName: emiName,
        loanAmount: loanAmount,
        emiAmount: emiAmount,
        frequency: frequency,
        startDate: startDate,
        nextDueDate: nextDueDate,
        totalInstallments: totalInstallments,
        paidInstallments: paidInstallments,
        endDate: endDate,
        financeCompany: financeCompany,
        loanAccountRef: loanAccountRef,
        interestRate: interestRate,
        description: description,
        newDocumentBytes: newDocumentBytes,
        newDocumentName: newDocumentName,
        removeDocument: removeDocument,
      );

      final index = _emis.indexWhere((e) => e.id == updated.id);
      if (index != -1) {
        _emis[index] = updated;
      }
      await _notificationService.scheduleEmiReminder(
        emi: updated,
        daysBefore: _reminderDaysBefore,
        remindersEnabled: _remindersEnabled,
      );
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<EmiModel?> markInstallmentPaid(EmiModel emi) async {
    try {
      final updated = await _emiService.markInstallmentPaid(emi);
      final index = _emis.indexWhere((e) => e.id == updated.id);
      if (index != -1) {
        _emis[index] = updated;
      }
      await _notificationService.scheduleEmiReminder(
        emi: updated,
        daysBefore: _reminderDaysBefore,
        remindersEnabled: _remindersEnabled,
      );
      notifyListeners();
      return updated;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return null;
    }
  }

  Future<EmiModel?> updateInstallmentCount({
    required EmiModel emi,
    required int paidInstallments,
    required DateTime nextDueDate,
  }) async {
    try {
      final updated = await _emiService.updateInstallmentCount(
        emi: emi,
        paidInstallments: paidInstallments,
        nextDueDate: nextDueDate,
      );
      final index = _emis.indexWhere((e) => e.id == updated.id);
      if (index != -1) {
        _emis[index] = updated;
      }
      await _notificationService.scheduleEmiReminder(
        emi: updated,
        daysBefore: _reminderDaysBefore,
        remindersEnabled: _remindersEnabled,
      );
      notifyListeners();
      return updated;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return null;
    }
  }

  Future<bool> deleteEmi(EmiModel emi) async {
    try {
      await _emiService.deleteEmi(emi);
      await _notificationService.cancelEmiReminder(emi.id);
      _emis.removeWhere((e) => e.id == emi.id);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  void clear() {
    _emis = [];
    _statusFilter = 'ALL';
    _searchQuery = '';
    _errorMessage = null;
    notifyListeners();
  }
}
