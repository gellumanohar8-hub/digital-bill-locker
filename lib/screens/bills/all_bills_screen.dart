import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/bill_provider.dart';
import '../../providers/category_provider.dart';
import '../../routes/app_routes.dart';
import '../../services/export_service.dart';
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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('All Bills'),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.sort_rounded),
            tooltip: 'Sort Bills',
            onSelected: (value) => billProvider.setSorting(value),
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'newest', child: Text('Date: Newest First')),
              PopupMenuItem(value: 'oldest', child: Text('Date: Oldest First')),
              PopupMenuItem(value: 'highest', child: Text('Amount: High to Low')),
              PopupMenuItem(value: 'lowest', child: Text('Amount: Low to High')),
              PopupMenuItem(value: 'due_date', child: Text('Upcoming Due Date')),
            ],
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.ios_share_rounded),
            tooltip: 'Export Bills',
            onSelected: (val) async {
              if (billProvider.bills.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('No bills to export.')),
                );
                return;
              }
              if (val == 'pdf') {
                await ExportService.shareBillsAsPdf(billProvider.bills);
              } else {
                await ExportService.shareBillsAsCsv(billProvider.bills);
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'pdf', child: Text('Export PDF Report')),
              PopupMenuItem(value: 'csv', child: Text('Export CSV Spreadsheet')),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_all_bills',
        onPressed: () => Navigator.pushNamed(context, AppRoutes.addBill),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Bill', style: TextStyle(fontWeight: FontWeight.w600)),
      ),
      body: Column(
        children: [
          Container(
            color: isDark ? AppColors.darkSurface : Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search by bill name, vendor, or bill no...',
                    hintStyle: const TextStyle(fontSize: 14, color: AppColors.textMuted),
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              billProvider.setSearchQuery('');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: isDark ? AppColors.darkBackground : AppColors.background,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onChanged: (val) => billProvider.setSearchQuery(val),
                ),
                const SizedBox(height: 10),

                // Status & Quick Filter Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildStatusChip(billProvider, 'ALL', 'All'),
                      const SizedBox(width: 6),
                      _buildStatusChip(billProvider, 'UNPAID', 'Unpaid'),
                      const SizedBox(width: 6),
                      _buildStatusChip(billProvider, 'PARTIALLY PAID', 'Partial'),
                      const SizedBox(width: 6),
                      _buildStatusChip(billProvider, 'PAID', 'Paid'),
                      const SizedBox(width: 6),
                      _buildStatusChip(billProvider, 'UPCOMING', 'Upcoming'),
                      const SizedBox(width: 6),
                      _buildStatusChip(billProvider, 'OVERDUE', 'Overdue'),
                      const SizedBox(width: 6),
                      FilterChip(
                        selected: billProvider.onlyFavorites,
                        label: const Text('Favorites'),
                        avatar: Icon(
                          Icons.star_rounded,
                          size: 16,
                          color: billProvider.onlyFavorites ? Colors.white : AppColors.partiallyPaid,
                        ),
                        selectedColor: AppColors.primary,
                        labelStyle: TextStyle(
                          fontSize: 12,
                          color: billProvider.onlyFavorites ? Colors.white : null,
                        ),
                        onSelected: (v) => billProvider.setOnlyFavorites(v),
                      ),
                      const SizedBox(width: 6),
                      FilterChip(
                        selected: billProvider.showArchived,
                        label: const Text('Archived'),
                        selectedColor: AppColors.primary,
                        labelStyle: TextStyle(
                          fontSize: 12,
                          color: billProvider.showArchived ? Colors.white : null,
                        ),
                        onSelected: (v) => billProvider.setShowArchived(v),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),

                // Category Filter
                Row(
                  children: [
                    const Icon(Icons.filter_list_rounded, size: 18, color: AppColors.textSecondary),
                    const SizedBox(width: 8),
                    const Text('Category:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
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

          Expanded(
            child: RefreshIndicator(
              onRefresh: () => billProvider.fetchBills(),
              color: AppColors.secondary,
              child: billProvider.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : billProvider.bills.isEmpty
                      ? EmptyStateWidget(
                          icon: Icons.receipt_long_outlined,
                          title: billProvider.showArchived ? 'No Archived Bills' : 'No Bills Found',
                          description: billProvider.showArchived
                              ? 'Bills you archive will appear here.'
                              : 'Try adjusting your filters or add a new bill.',
                          actionButtonText: billProvider.showArchived ? null : 'Add New Bill',
                          onActionPressed: billProvider.showArchived
                              ? null
                              : () => Navigator.pushNamed(context, AppRoutes.addBill),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                          itemCount: billProvider.bills.length,
                          itemBuilder: (context, index) {
                            final bill = billProvider.bills[index];
                            return BillCard(
                              bill: bill,
                              onTap: () => Navigator.pushNamed(
                                context,
                                AppRoutes.billDetails,
                                arguments: bill,
                              ),
                            );
                          },
                        ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusChip(BillProvider billProvider, String key, String label) {
    final isSelected = billProvider.selectedPaymentStatus == key;
    return ChoiceChip(
      selected: isSelected,
      label: Text(label),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
        color: isSelected ? Colors.white : null,
      ),
      selectedColor: AppColors.primary,
      onSelected: (_) => billProvider.setPaymentStatusFilter(key),
    );
  }
}
