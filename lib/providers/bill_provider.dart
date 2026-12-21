import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../models/bill_model.dart';
import '../services/bill_service.dart';
import '../services/notification_service.dart';

class BillProvider with ChangeNotifier {
  final BillService _billService = BillService();
  final NotificationService _notificationService = NotificationService();

  List<BillModel> _bills = [];
  bool _isLoading = false;
  String? _errorMessage;

  // Filter & Search states
  String? _selectedCategoryId;
  String _selectedPaymentStatus = 'ALL'; // ALL, UNPAID, PARTIALLY PAID, PAID, OVERDUE, UPCOMING
  String _searchQuery = '';
  bool _showArchived = false;
  bool _onlyFavorites = false;
  String _sortBy = 'newest'; // newest, oldest, highest, lowest, due_date

  // Reminder preferences
  bool _remindersEnabled = true;
  int _reminderDaysBefore = 1;

  List<BillModel> get bills {
    var list = _bills;
    if (_selectedPaymentStatus == 'OVERDUE') {
      list = list.where((b) => b.isOverdue).toList();
    } else if (_selectedPaymentStatus == 'UPCOMING') {
      list = list.where((b) => b.isUpcoming).toList();
    }
    return list;
  }

  List<BillModel> get allRawBills => _bills;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  String? get selectedCategoryId => _selectedCategoryId;
  String get selectedPaymentStatus => _selectedPaymentStatus;
  String get searchQuery => _searchQuery;
  bool get showArchived => _showArchived;
  bool get onlyFavorites => _onlyFavorites;
  String get sortBy => _sortBy;

  // Dashboard Metrics (computed on active non-archived bills)
  int get totalBillCount => _bills.length;
  double get totalBillAmount => _bills.fold(0.0, (sum, bill) => sum + bill.totalAmount);
  double get totalPaidAmount => _bills.fold(0.0, (sum, bill) => sum + bill.paidAmount);
  double get totalOutstandingAmount => _bills.fold(0.0, (sum, bill) => sum + bill.remainingAmount);

  List<BillModel> get recentBills {
    final list = List<BillModel>.from(_bills);
    list.sort((a, b) => b.billDate.compareTo(a.billDate));
    return list.take(5).toList();
  }

  List<BillModel> get upcomingDueBills {
    final list = _bills.where((b) => b.isUpcoming).toList();
    list.sort((a, b) => a.dueDate!.compareTo(b.dueDate!));
    return list;
  }

  List<BillModel> get overdueBills {
    final list = _bills.where((b) => b.isOverdue).toList();
    list.sort((a, b) => a.dueDate!.compareTo(b.dueDate!));
    return list;
  }

  void updateReminderSettings({required bool enabled, required int daysBefore}) {
    _remindersEnabled = enabled;
    _reminderDaysBefore = daysBefore;
  }

  Future<void> fetchBills() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final serverStatusFilter =
          (_selectedPaymentStatus == 'OVERDUE' || _selectedPaymentStatus == 'UPCOMING')
              ? 'ALL'
              : _selectedPaymentStatus;

      _bills = await _billService.getBills(
        categoryId: _selectedCategoryId,
        paymentStatus: serverStatusFilter,
        searchQuery: _searchQuery,
        onlyArchived: _showArchived,
        onlyFavorites: _onlyFavorites,
        sortBy: _sortBy,
      );
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    fetchBills();
  }

  void setCategoryFilter(String? categoryId) {
    _selectedCategoryId = categoryId;
    fetchBills();
  }

  void setPaymentStatusFilter(String status) {
    _selectedPaymentStatus = status;
    if (status == 'OVERDUE' || status == 'UPCOMING') {
      notifyListeners();
    } else {
      fetchBills();
    }
  }

  void setShowArchived(bool archived) {
    _showArchived = archived;
    fetchBills();
  }

  void setOnlyFavorites(bool favOnly) {
    _onlyFavorites = favOnly;
    fetchBills();
  }

  void setSorting(String sortBy) {
    _sortBy = sortBy;
    fetchBills();
  }

  Future<bool> createBill({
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
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final bill = await _billService.createBill(
        userId: userId,
        billName: billName,
        billDate: billDate,
        totalAmount: totalAmount,
        paidAmount: paidAmount,
        imageBytes: imageBytes,
        imageName: imageName,
        attachmentBytes: attachmentBytes,
        attachmentName: attachmentName,
        categoryId: categoryId,
        vendorName: vendorName,
        billNumber: billNumber,
        dueDate: dueDate,
        description: description,
        isFavorite: isFavorite,
      );
      _bills.insert(0, bill);
      await _notificationService.scheduleBillReminder(
        bill: bill,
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

  Future<bool> updateBill({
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
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = await _billService.updateBill(
        existingBill: existingBill,
        billName: billName,
        billDate: billDate,
        totalAmount: totalAmount,
        paidAmount: paidAmount,
        newImageBytes: newImageBytes,
        newImageName: newImageName,
        removeImage: removeImage,
        newAttachmentBytes: newAttachmentBytes,
        newAttachmentName: newAttachmentName,
        removeAttachment: removeAttachment,
        categoryId: categoryId,
        vendorName: vendorName,
        billNumber: billNumber,
        dueDate: dueDate,
        description: description,
      );

      final index = _bills.indexWhere((b) => b.id == updated.id);
      if (index != -1) {
        _bills[index] = updated;
      }
      await _notificationService.scheduleBillReminder(
        bill: updated,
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

  Future<bool> updatePaymentAmount({
    required BillModel bill,
    required double newPaidAmount,
  }) async {
    try {
      final updated = await _billService.updatePaymentAmount(
        bill: bill,
        newPaidAmount: newPaidAmount,
      );

      final index = _bills.indexWhere((b) => b.id == updated.id);
      if (index != -1) {
        _bills[index] = updated;
      }
      await _notificationService.scheduleBillReminder(
        bill: updated,
        daysBefore: _reminderDaysBefore,
        remindersEnabled: _remindersEnabled,
      );
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> toggleFavorite(BillModel bill) async {
    try {
      final updated = await _billService.toggleFavorite(bill);
      final index = _bills.indexWhere((b) => b.id == updated.id);
      if (index != -1) {
        _bills[index] = updated;
      }
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> toggleArchive(BillModel bill) async {
    try {
      await _billService.toggleArchive(bill);
      _bills.removeWhere((b) => b.id == bill.id);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteBill(BillModel bill) async {
    try {
      await _billService.deleteBill(bill);
      await _notificationService.cancelBillReminder(bill.id);
      _bills.removeWhere((b) => b.id == bill.id);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  void clear() {
    _bills = [];
    _selectedCategoryId = null;
    _selectedPaymentStatus = 'ALL';
    _searchQuery = '';
    _showArchived = false;
    _onlyFavorites = false;
    _sortBy = 'newest';
    _errorMessage = null;
    notifyListeners();
  }
}
