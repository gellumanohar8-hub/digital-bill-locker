import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/bill_provider.dart';
import '../../providers/category_provider.dart';
import '../../routes/app_routes.dart';
import '../../utils/app_colors.dart';
import '../../widgets/bill_card.dart';
import '../../widgets/empty_state_widget.dart';

class AllBillsScreen extends StatefulWidget {
  const AllBillsScreen({super.key});

  @override
  State<AllBillsScreen> createState() => _AllBillsScreenState();
}

class _AllBillsScreenState extends State<AllBillsScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<BillProvider>(context, listen: false).fetchBills();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final billProvider = context.watch<BillProvider>();
    final categoryProvider = context.watch<CategoryProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('All Bills', style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.sort_rounded, color: AppColors.textPrimary),
            tooltip: 'Sort Bills',
            onSelected: (value) {
              if (value == 'newest') {
                billProvider.setSorting(byAmount: false, newest: true);
              } else if (value == 'oldest') {
                billProvider.setSorting(byAmount: false, newest: false);
              } else if (value == 'amount') {
                billProvider.setSorting(byAmount: true, newest: true);
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'newest', child: Text('Date: Newest First')),
              const PopupMenuItem(value: 'oldest', child: Text('Date: Oldest First')),
              const PopupMenuItem(value: 'amount', child: Text('Amount: High to Low')),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.pushNamed(context, AppRoutes.addBill),
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Column(
        children: [
          // Search Bar & Filter Header
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search by bill or vendor name...',
                    hintStyle: const TextStyle(fontSize: 14, color: AppColors.textMuted),
                    prefixIcon: const Icon(Icons.search, color: AppColors.textSecondary, size: 20),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              billProvider.setSearchQuery('');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: AppColors.background,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onChanged: (val) => billProvider.setSearchQuery(val),
                ),
                const SizedBox(height: 10),

                // Status Filter Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildStatusFilterChip(context, 'ALL', 'All'),
                      const SizedBox(width: 8),
                      _buildStatusFilterChip(context, 'UNPAID', 'Unpaid'),
                      const SizedBox(width: 8),
                      _buildStatusFilterChip(context, 'PARTIALLY PAID', 'Partially Paid'),
                      const SizedBox(width: 8),
                      _buildStatusFilterChip(context, 'PAID', 'Paid'),
                    ],
                  ),
                ),
                const SizedBox(height: 8),

                // Category Filter Dropdown
                Row(
                  children: [
                    const Icon(Icons.filter_list_rounded, size: 18, color: AppColors.textSecondary),
                    const SizedBox(width: 8),
                    const Text('Category:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String?>(
                          value: billProvider.selectedCategoryId,
                          isDense: true,
                          hint: const Text('All Categories', style: TextStyle(fontSize: 13)),
                          items: [
                            const DropdownMenuItem<String?>(
                              value: null,
                              child: Text('All Categories', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                            ),
                            ...categoryProvider.categories.map(
                              (c) => DropdownMenuItem<String?>(
                                value: c.id,
                                child: Text(c.name, style: const TextStyle(fontSize: 13)),
                              ),
                            ),
                          ],
                          onChanged: (val) => billProvider.setCategoryFilter(val),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Bill Cards List
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => billProvider.fetchBills(),
              color: AppColors.secondary,
              child: billProvider.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : billProvider.bills.isEmpty
                      ? EmptyStateWidget(
                          icon: Icons.search_off_rounded,
                          title: 'No Bills Found',
                          description: 'Try adjusting your search query or filters, or add a new bill.',
                          actionButtonText: 'Add New Bill',
                          onActionPressed: () => Navigator.pushNamed(context, AppRoutes.addBill),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: billProvider.bills.length,
                          itemBuilder: (context, index) {
                            final bill = billProvider.bills[index];
                            return BillCard(
                              bill: bill,
                              onTap: () {
                                Navigator.pushNamed(
                                  context,
                                  AppRoutes.billDetails,
                                  arguments: bill,
                                );
                              },
                            );
                          },
                        ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusFilterChip(BuildContext context, String statusKey, String label) {
    final billProvider = context.watch<BillProvider>();
    final isSelected = billProvider.selectedPaymentStatus == statusKey;

    return FilterChip(
      selected: isSelected,
      label: Text(label),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
        color: isSelected ? Colors.white : AppColors.textPrimary,
      ),
      backgroundColor: Colors.white,
      selectedColor: AppColors.primary,
      checkmarkColor: Colors.white,
      side: BorderSide(color: isSelected ? AppColors.primary : AppColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      onSelected: (_) => billProvider.setPaymentStatusFilter(statusKey),
    );
  }
}
