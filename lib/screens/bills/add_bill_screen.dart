import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/bill_provider.dart';
import '../../providers/category_provider.dart';
import '../../utils/app_colors.dart';
import '../../utils/formatters.dart';
import '../../utils/validators.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_textfield.dart';

class AddBillScreen extends StatefulWidget {
  const AddBillScreen({super.key});

  @override
  State<AddBillScreen> createState() => _AddBillScreenState();
}

class _AddBillScreenState extends State<AddBillScreen> {
  final _formKey = GlobalKey<FormState>();
  final _billNameController = TextEditingController();
  final _vendorController = TextEditingController();
  final _billNumberController = TextEditingController();
  final _totalAmountController = TextEditingController();
  final _paidAmountController = TextEditingController(text: '0');
  final _descriptionController = TextEditingController();

  DateTime _selectedDate = DateTime.now();
  DateTime? _dueDate;
  String? _selectedCategoryId;
  bool _isFavorite = false;

  Uint8List? _selectedImageBytes;
  String? _selectedImageName;
  Uint8List? _selectedPdfBytes;
  String? _selectedPdfName;

  bool _isSubmitting = false;
  final ImagePicker _picker = ImagePicker();

  @override
  void dispose() {
    _billNameController.dispose();
    _vendorController.dispose();
    _billNumberController.dispose();
    _totalAmountController.dispose();
    _paidAmountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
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
          _selectedImageBytes = bytes;
          _selectedImageName = picked.name;
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to pick image: $e')),
      );
    }
  }

  Future<void> _pickPdf() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        withData: true,
      );
      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        if (file.bytes != null) {
          setState(() {
            _selectedPdfBytes = file.bytes;
            _selectedPdfName = file.name;
          });
        }
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to pick PDF: $e')),
      );
    }
  }

  void _showImageSourceDialog() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Add Bill Photograph (Optional)',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined, color: AppColors.primary),
                title: const Text('Capture from Camera'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined, color: AppColors.secondary),
                title: const Text('Choose from Gallery'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showCreateCategoryDialog() async {
    final nameController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final createdName = await showDialog<String>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Create New Category'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: nameController,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Category Name',
              hintText: 'e.g. Internet, Repairs, Dairy',
              border: OutlineInputBorder(),
            ),
            validator: (v) => v == null || v.trim().isEmpty ? 'Enter a category name' : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(dialogCtx, nameController.text.trim());
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );

    if (createdName == null || !mounted) return;
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final categoryProvider = Provider.of<CategoryProvider>(context, listen: false);
    final user = authProvider.currentUser;
    if (user == null) return;

    final success = await categoryProvider.addCategory(createdName, user.id);
    if (!mounted) return;

    if (success) {
      final match = categoryProvider.categories.where(
        (c) => c.name.toLowerCase() == createdName.toLowerCase(),
      );
      if (match.isNotEmpty) {
        setState(() => _selectedCategoryId = match.last.id);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Category "$createdName" created and selected!'),
          backgroundColor: AppColors.success,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(categoryProvider.errorMessage ?? 'Could not create category'),
          backgroundColor: AppColors.unpaid,
        ),
      );
    }
  }

  Future<void> _selectDate({required bool isDue}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isDue ? (_dueDate ?? DateTime.now().add(const Duration(days: 7))) : _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        if (isDue) {
          _dueDate = picked;
        } else {
          _selectedDate = picked;
        }
      });
    }
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final billProvider = Provider.of<BillProvider>(context, listen: false);
    final user = authProvider.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Session expired. Please log in again.')),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    final total = double.parse(_totalAmountController.text.trim());
    final paid = double.tryParse(_paidAmountController.text.trim()) ?? 0.0;

    final success = await billProvider.createBill(
      userId: user.id,
      billName: _billNameController.text.trim(),
      imageBytes: _selectedImageBytes,
      imageName: _selectedImageName,
      attachmentBytes: _selectedPdfBytes,
      attachmentName: _selectedPdfName,
      billDate: _selectedDate,
      dueDate: _dueDate,
      totalAmount: total,
      paidAmount: paid,
      categoryId: _selectedCategoryId,
      vendorName: _vendorController.text.trim(),
      billNumber: _billNumberController.text.trim(),
      description: _descriptionController.text.trim(),
      isFavorite: _isFavorite,
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bill saved securely!'),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(billProvider.errorMessage ?? 'Failed to save bill.'),
          backgroundColor: AppColors.unpaid,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoryProvider = context.watch<CategoryProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add New Bill'),
        actions: [
          IconButton(
            icon: Icon(
              _isFavorite ? Icons.star_rounded : Icons.star_outline_rounded,
              color: _isFavorite ? AppColors.partiallyPaid : null,
            ),
            tooltip: 'Mark as Favorite',
            onPressed: () => setState(() => _isFavorite = !_isFavorite),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CustomTextField(
                controller: _billNameController,
                label: 'Bill Name *',
                hint: 'e.g. Electricity Bill, Tractor Diesel',
                prefixIcon: Icons.receipt_long_outlined,
                validator: (v) => Validators.validateRequired(v, 'Bill name'),
              ),
              const SizedBox(height: 16),

              // Category Dropdown + Inline Create
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Category *',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  TextButton.icon(
                    onPressed: _showCreateCategoryDialog,
                    icon: const Icon(Icons.add_circle_outline_rounded, size: 16, color: AppColors.secondary),
                    label: const Text(
                      'New Category',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.secondary),
                    ),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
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
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                hint: const Text('Select Category', style: TextStyle(color: AppColors.textMuted, fontSize: 14)),
                validator: (val) => val == null ? 'Please select a category' : null,
                items: categoryProvider.categories.map((cat) {
                  return DropdownMenuItem<String>(
                    value: cat.id,
                    child: Text(cat.name, style: const TextStyle(fontSize: 14)),
                  );
                }).toList(),
                onChanged: (val) => setState(() => _selectedCategoryId = val),
              ),
              const SizedBox(height: 16),

              // Dates Row
              Row(
                children: [
                  Expanded(
                    child: _buildDateTile(
                      label: 'Bill Date *',
                      value: Formatters.formatDate(_selectedDate),
                      onTap: () => _selectDate(isDue: false),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildDateTile(
                      label: 'Due Date (Optional)',
                      value: _dueDate != null ? Formatters.formatDate(_dueDate!) : 'No due date',
                      onTap: () => _selectDate(isDue: true),
                      onClear: _dueDate != null ? () => setState(() => _dueDate = null) : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Amounts Row
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: CustomTextField(
                      controller: _totalAmountController,
                      label: 'Total Amount (₹) *',
                      hint: '0.00',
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
                      hint: '0.00',
                      prefixIcon: Icons.check_circle_outline_rounded,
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

              Row(
                children: [
                  Expanded(
                    child: CustomTextField(
                      controller: _vendorController,
                      label: 'Vendor / Shop (Opt.)',
                      hint: 'e.g. DMart, BESCOM',
                      prefixIcon: Icons.store_outlined,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: CustomTextField(
                      controller: _billNumberController,
                      label: 'Bill Number (Opt.)',
                      hint: 'INV-001',
                      prefixIcon: Icons.tag_rounded,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              CustomTextField(
                controller: _descriptionController,
                label: 'Description / Notes (Optional)',
                hint: 'Warranty details, serial number, or note...',
                maxLines: 2,
                prefixIcon: Icons.notes_rounded,
              ),
              const SizedBox(height: 20),

              // Optional Bill Photo
              const Text(
                'Bill Photograph (Optional)',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              if (_selectedImageBytes == null)
                OutlinedButton.icon(
                  onPressed: _showImageSourceDialog,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.add_a_photo_outlined),
                  label: const Text('Add Photo from Camera or Gallery (Optional)'),
                )
              else
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.memory(
                        _selectedImageBytes!,
                        width: double.infinity,
                        height: 180,
                        fit: BoxFit.cover,
                      ),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Row(
                        children: [
                          IconButton.filled(
                            style: IconButton.styleFrom(backgroundColor: Colors.white),
                            icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
                            onPressed: _showImageSourceDialog,
                          ),
                          const SizedBox(width: 6),
                          IconButton.filled(
                            style: IconButton.styleFrom(backgroundColor: Colors.white),
                            icon: const Icon(Icons.close_rounded, color: AppColors.unpaid),
                            onPressed: () => setState(() {
                              _selectedImageBytes = null;
                              _selectedImageName = null;
                            }),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 14),

              // Optional PDF Attachment
              const Text(
                'PDF Document Attachment (Optional)',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              if (_selectedPdfBytes == null)
                OutlinedButton.icon(
                  onPressed: _pickPdf,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.picture_as_pdf_outlined, color: AppColors.unpaid),
                  label: const Text('Attach PDF Receipt (Optional)'),
                )
              else
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.picture_as_pdf_rounded, color: AppColors.unpaid),
                    title: Text(_selectedPdfName ?? 'document.pdf', overflow: TextOverflow.ellipsis),
                    trailing: IconButton(
                      icon: const Icon(Icons.close_rounded, color: AppColors.unpaid),
                      onPressed: () => setState(() {
                        _selectedPdfBytes = null;
                        _selectedPdfName = null;
                      }),
                    ),
                  ),
                ),

              const SizedBox(height: 28),
              CustomButton(
                text: 'Save Bill',
                icon: Icons.check_rounded,
                isLoading: _isSubmitting,
                onPressed: _handleSubmit,
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDateTile({
    required String label,
    required String value,
    required VoidCallback onTap,
    VoidCallback? onClear,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(value, style: const TextStyle(fontSize: 13), overflow: TextOverflow.ellipsis),
                ),
                if (onClear != null)
                  GestureDetector(
                    onTap: onClear,
                    child: const Icon(Icons.close_rounded, size: 16, color: AppColors.textMuted),
                  )
                else
                  const Icon(Icons.calendar_today_rounded, size: 18, color: AppColors.textSecondary),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
