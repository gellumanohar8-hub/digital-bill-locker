import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/emi_provider.dart';
import '../../routes/app_routes.dart';
import '../../utils/app_colors.dart';
import '../../widgets/emi_card.dart';
import '../../widgets/empty_state_widget.dart';

class AllEmisScreen extends StatefulWidget {
  const AllEmisScreen({super.key});

  @override
  State<AllEmisScreen> createState() => _AllEmisScreenState();
}

class _AllEmisScreenState extends State<AllEmisScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<EmiProvider>(context, listen: false).fetchEmis();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final emiProvider = context.watch<EmiProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Loans & EMIs'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_all_emis',
        onPressed: () => Navigator.pushNamed(context, AppRoutes.addEmi),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add EMI', style: TextStyle(fontWeight: FontWeight.w600)),
      ),
      body: Column(
        children: [
          Container(
            color: isDark ? AppColors.darkSurface : Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search by loan name or bank...',
                    hintStyle: const TextStyle(fontSize: 14, color: AppColors.textMuted),
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              emiProvider.setSearchQuery('');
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
                  onChanged: (val) => emiProvider.setSearchQuery(val),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _buildFilterChip(emiProvider, 'ALL', 'All'),
                    const SizedBox(width: 8),
                    _buildFilterChip(emiProvider, 'Active', 'Active'),
                    const SizedBox(width: 8),
                    _buildFilterChip(emiProvider, 'Completed', 'Completed'),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => emiProvider.fetchEmis(),
              color: AppColors.secondary,
              child: emiProvider.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : emiProvider.emis.isEmpty
                      ? EmptyStateWidget(
                          icon: Icons.account_balance_outlined,
                          title: 'No Loans or EMIs',
                          description: 'Track home, vehicle, tractor, or personal EMIs with due-date reminders.',
                          actionButtonText: 'Add First EMI',
                          onActionPressed: () => Navigator.pushNamed(context, AppRoutes.addEmi),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                          itemCount: emiProvider.emis.length,
                          itemBuilder: (context, index) {
                            final emi = emiProvider.emis[index];
                            return EmiCard(
                              emi: emi,
                              onTap: () => Navigator.pushNamed(
                                context,
                                AppRoutes.emiDetails,
                                arguments: emi,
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

  Widget _buildFilterChip(EmiProvider provider, String key, String label) {
    final selected = provider.statusFilter == key;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => provider.setStatusFilter(key),
      selectedColor: AppColors.primary,
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        color: selected ? Colors.white : null,
      ),
    );
  }
}
