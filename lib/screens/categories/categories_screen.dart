import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/bill_provider.dart';
import '../../providers/category_provider.dart';
import '../../routes/app_routes.dart';
import '../../utils/app_colors.dart';
import '../../widgets/empty_state_widget.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<CategoryProvider>(context, listen: false).fetchCategories();
    });
  }

  void _showEditCategoryDialog(String id, String currentName) {
    final controller = TextEditingController(text: currentName);
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Edit Category'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Category Name',
              border: OutlineInputBorder(),
            ),
            validator: (val) => val == null || val.trim().isEmpty ? 'Category name cannot be empty' : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(dialogCtx);
              final categoryProvider = Provider.of<CategoryProvider>(context, listen: false);
              await categoryProvider.updateCategory(id, controller.text.trim());
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteCategory(String id, String name) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text('Delete "$name"?'),
        content: const Text(
          'Any bills assigned to this category will NOT be deleted. They will simply become unassigned so no bills are lost.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.unpaid, foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.pop(dialogCtx);
              final categoryProvider = Provider.of<CategoryProvider>(context, listen: false);
              final success = await categoryProvider.deleteCategory(id);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(success
                        ? 'Category deleted'
                        : (categoryProvider.errorMessage ?? 'Delete failed')),
                  ),
                );
              }
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categoryProvider = context.watch<CategoryProvider>();
    final billProvider = context.watch<BillProvider>();
    final allBills = billProvider.allRawBills;

    return Scaffold(
      appBar: AppBar(title: const Text('Categories')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_categories',
        onPressed: () => Navigator.pushNamed(context, AppRoutes.addCategory),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Category', style: TextStyle(fontWeight: FontWeight.w600)),
      ),
      body: categoryProvider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : categoryProvider.categories.isEmpty
              ? EmptyStateWidget(
                  icon: Icons.category_outlined,
                  title: 'No Categories Available',
                  description: 'Add custom categories to organize your bills.',
                  actionButtonText: 'Create Category',
                  onActionPressed: () => Navigator.pushNamed(context, AppRoutes.addCategory),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                  itemCount: categoryProvider.categories.length,
                  itemBuilder: (context, index) {
                    final cat = categoryProvider.categories[index];
                    final billCount = allBills.where((b) => b.categoryId == cat.id).length;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: cat.isDefault
                                ? AppColors.primary.withValues(alpha: 0.08)
                                : AppColors.secondary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            cat.isDefault ? Icons.folder_outlined : Icons.create_new_folder_outlined,
                            color: cat.isDefault ? AppColors.primary : AppColors.secondary,
                            size: 22,
                          ),
                        ),
                        title: Text(
                          cat.name,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                        subtitle: Text(
                          '$billCount bill${billCount == 1 ? '' : 's'} • ${cat.isDefault ? 'Default' : 'Custom'}',
                          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        ),
                        trailing: cat.isDefault
                            ? const Icon(Icons.lock_outline_rounded, size: 18, color: AppColors.textMuted)
                            : Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit_outlined, size: 20),
                                    onPressed: () => _showEditCategoryDialog(cat.id, cat.name),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline_rounded, size: 20, color: AppColors.unpaid),
                                    onPressed: () => _confirmDeleteCategory(cat.id, cat.name),
                                  ),
                                ],
                              ),
                        onTap: () {
                          billProvider.setCategoryFilter(cat.id);
                          Navigator.pushNamed(context, AppRoutes.allBills);
                        },
                      ),
                    );
                  },
                ),
    );
  }
}
