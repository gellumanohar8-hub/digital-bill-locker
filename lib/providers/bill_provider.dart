import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../models/bill_model.dart';
import '../services/bill_service.dart';

class BillProvider with ChangeNotifier {
  final BillService _billService = BillService();

  List<BillModel> _bills = [];
  bool _isLoading = false;
  String? _errorMessage;

  // Filter & Search states
  String? _selectedCategoryId;
  String _selectedPaymentStatus = 'ALL';
  String _searchQuery = '';
  bool _sortByNewest = true;
  bool _sortByAmount = false;

  List<BillModel> get bills => _bills;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  String? get selectedCategoryId => _selectedCategoryId;
  String get selectedPaymentStatus => _selectedPaymentStatus;
  String get searchQuery => _searchQuery;
  bool get sortByNewest => _sortByNewest;
  bool get sortByAmount => _sortByAmount;

  // Dashboard Metrics
  int get totalBillCount => _bills.length;
  double get totalBillAmount => _bills.fold(0.0, (sum, bill) => sum + bill.totalAmount);
  double get totalPaidAmount => _bills.fold(0.0, (sum, bill) => sum + bill.paidAmount);
  double get totalOutstandingAmount => _bills.fold(0.0, (sum, bill) => sum + bill.remainingAmount);

  List<BillModel> get recentBills {
    final list = List<BillModel>.from(_bills);
    list.sort((a, b) => b.billDate.compareTo(a.billDate));
    return list.take(5).toList();
  }

  Future<void> fetchBills() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _bills = await _billService.getBills(
        categoryId: _selectedCategoryId,
        paymentStatus: _selectedPaymentStatus,
        searchQuery: _searchQuery,
        sortByNewest: _sortByNewest,
        sortByAmount: _sortByAmount,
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
    fetchBills();
  }

  void setSorting({required bool byAmount, required bool newest}) {
    _sortByAmount = byAmount;
    _sortByNewest = newest;
    fetchBills();
  }

  Future<bool> createBill({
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
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final bill = await _billService.createBill(
        userId: userId,
        billName: billName,
        imageBytes: imageBytes,
        imageName: imageName,
        billDate: billDate,
        totalAmount: totalAmount,
        paidAmount: paidAmount,
        categoryId: categoryId,
        vendorName: vendorName,
        description: description,
      );
      _bills.insert(0, bill);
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
    String? categoryId,
    String? vendorName,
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
        categoryId: categoryId,
        vendorName: vendorName,
        description: description,
      );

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
    _sortByNewest = true;
    _sortByAmount = false;
    _errorMessage = null;
    notifyListeners();
  }
}
