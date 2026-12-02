import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../models/bill_model.dart';
import '../../providers/bill_provider.dart';
import '../../providers/category_provider.dart';
import '../../utils/app_colors.dart';
import '../../utils/formatters.dart';
import '../../utils/validators.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_textfield.dart';

class EditBillScreen extends StatefulWidget {
  final BillModel bill;

  const EditBillScreen({super.key, required this.bill});

  @override
  State<EditBillScreen> createState() => _EditBillScreenState();
}

class _EditBillScreenState extends State<EditBillScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _billNameController;
  late TextEditingController _vendorController;
  late TextEditingController _totalAmountController;
  late TextEditingController _paidAmountController;
  late TextEditingController _descriptionController;

  late DateTime _selectedDate;
  String? _selectedCategoryId;
  Uint8List? _newImageBytes;
  String? _newImageName;
  bool _isSubmitting = false;

  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _billNameController = TextEditingController(text: widget.bill.billName);
    _vendorController = TextEditingController(text: widget.bill.vendorName ?? '');
    _totalAmountController = TextEditingController(text: widget.bill.totalAmount.toStringAsFixed(2));
    _paidAmountController = TextEditingController(text: widget.bill.paidAmount.toStringAsFixed(2));
    _descriptionController = TextEditingController(text: widget.bill.description ?? '');
    _selectedDate = widget.bill.billDate;
    _selectedCategoryId = widget.bill.categoryId;
  }

  @override
  void dispose() {
    _billNameController.dispose();
    _vendorController.dispose();
    _totalAmountController.dispose();
    _paidAmountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickNewImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (picked != null) {
        final bytes = await picked.readAsBytes();
        setState(() {
          _newImageBytes = bytes;
          _newImageName = picked.name;
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to pick image: $e')),
      );
    }
  }

  void _showImageSourceDialog() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Replace Bill Photograph', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.camera_alt_rounded, color: AppColors.primary),
                title: const Text('Capture from Camera'),
                onTap: () {
                  Navigator.pop(context);
                  _pickNewImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_rounded, color: AppColors.secondary),
                title: const Text('Choose from Gallery'),
                onTap: () {
                  Navigator.pop(context);
                  _pickNewImage(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _handleUpdate() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    final billProvider = Provider.of<BillProvider>(context, listen: false);
    final total = double.parse(_totalAmountController.text.trim());
    final paid = double.tryParse(_paidAmountController.text.trim()) ?? 0.0;

    final success = await billProvider.updateBill(
      existingBill: widget.bill,
      billName: _billNameController.text.trim(),
      billDate: _selectedDate,
      totalAmount: total,
      paidAmount: paid,
      newImageBytes: _newImageBytes,
      newImageName: _newImageName,
      categoryId: _selectedCategoryId,
      vendorName: _vendorController.text.trim(),
      description: _descriptionController.text.trim(),
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bill updated successfully!'),
          backgroundColor: AppColors.success,
        ),
      );
      // Return updated bill instance
      final updatedBill = billProvider.bills.firstWhere(
        (b) => b.id == widget.bill.id,
        orElse: () => widget.bill,
      );
      Navigator.pop(context, updatedBill);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(billProvider.errorMessage ?? 'Update failed'),
          backgroundColor: AppColors.unpaid,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoryProvider = context.watch<CategoryProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Edit Bill', style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image preview & replace
              const Text('Bill Photograph', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),

              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: _newImageBytes != null
                        ? Image.memory(
                            _newImageBytes!,
                            width: double.infinity,
                            height: 200,
                            fit: BoxFit.cover,
                          )
                        : widget.bill.signedImageUrl != null && widget.bill.signedImageUrl!.isNotEmpty
                            ? CachedNetworkImage(
                                imageUrl: widget.bill.signedImageUrl!,
                                width: double.infinity,
                                height: 200,
                                fit: BoxFit.cover,
                              )
                            : Container(
                                width: double.infinity,
                                height: 200,
                                color: Colors.grey.shade200,
                                child: const Icon(Icons.receipt_long, size: 48),
                              ),
                  ),
                  Positioned(
                    bottom: 10,
                    right: 10,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.primary,
                        elevation: 2,
                      ),
                      onPressed: _showImageSourceDialog,
                      icon: const Icon(Icons.camera_alt_outlined, size: 18),
                      label: const Text('Change Photo'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              CustomTextField(
                controller: _billNameController,
                label: 'Bill Name *',
                prefixIcon: Icons.receipt_outlined,
                validator: (v) => Validators.validateRequired(v, 'Bill name'),
              ),
              const SizedBox(height: 16),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Category', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  TextButton.icon(
                    onPressed: () async {
                      final result = await Navigator.pushNamed(context, '/add-category');
                      if (result == null && mounted) {
                        // Categories auto-refresh via CategoryProvider
                      }
                    },
                    icon: const Icon(Icons.add_circle_outline_rounded, size: 16, color: AppColors.secondary),
                    label: const Text(
                      'New Category',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.secondary),
                    ),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                value: _selectedCategoryId,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
                ),
                hint: const Text('Select Category', style: TextStyle(color: AppColors.textMuted, fontSize: 14)),
                items: categoryProvider.categories.map((cat) {
                  return DropdownMenuItem<String>(
                    value: cat.id,
                    child: Text(cat.name, style: const TextStyle(fontSize: 14)),
                  );
                }).toList(),
                onChanged: (val) => setState(() => _selectedCategoryId = val),
              ),
              const SizedBox(height: 16),

              const Text('Bill Date *', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              InkWell(
                onTap: _selectDate,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(Formatters.formatDate(_selectedDate), style: const TextStyle(fontSize: 15)),
                      const Icon(Icons.calendar_today_rounded, size: 20, color: AppColors.textSecondary),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              CustomTextField(
                controller: _vendorController,
                label: 'Vendor / Shop Name',
                prefixIcon: Icons.store_outlined,
              ),
              const SizedBox(height: 16),

              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: CustomTextField(
                      controller: _totalAmountController,
                      label: 'Total Amount (₹) *',
                      prefixIcon: Icons.currency_rupee_rounded,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      validator: Validators.validateTotalAmount,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: CustomTextField(
                      controller: _paidAmountController,
                      label: 'Paid Amount (₹)',
                      prefixIcon: Icons.check_circle_outline,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      validator: (v) {
                        final total = double.tryParse(_totalAmountController.text.trim()) ?? 0.0;
                        return Validators.validatePaidAmount(v, total);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              CustomTextField(
                controller: _descriptionController,
                label: 'Description / Notes',
                maxLines: 3,
                prefixIcon: Icons.notes_rounded,
              ),
              const SizedBox(height: 28),

              CustomButton(
                text: 'Save Changes',
                isLoading: _isSubmitting,
                onPressed: _handleUpdate,
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
