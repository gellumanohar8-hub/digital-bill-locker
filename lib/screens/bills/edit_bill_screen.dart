import 'dart:typed_data';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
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
  late TextEditingController _billNumberController;
  late TextEditingController _totalAmountController;
  late TextEditingController _paidAmountController;
  late TextEditingController _descriptionController;

  late DateTime _selectedDate;
  DateTime? _dueDate;
  String? _selectedCategoryId;

  Uint8List? _newImageBytes;
  String? _newImageName;
  bool _removeImage = false;

  Uint8List? _newPdfBytes;
  String? _newPdfName;
  bool _removePdf = false;

  bool _isSubmitting = false;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _billNameController = TextEditingController(text: widget.bill.billName);
    _vendorController = TextEditingController(text: widget.bill.vendorName ?? '');
    _billNumberController = TextEditingController(text: widget.bill.billNumber ?? '');
    _totalAmountController = TextEditingController(text: widget.bill.totalAmount.toStringAsFixed(2));
    _paidAmountController = TextEditingController(text: widget.bill.paidAmount.toStringAsFixed(2));
    _descriptionController = TextEditingController(text: widget.bill.description ?? '');
    _selectedDate = widget.bill.billDate;
    _dueDate = widget.bill.dueDate;
    _selectedCategoryId = widget.bill.categoryId;
  }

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
          _removeImage = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to pick image: $e')),
      );
    }
  }

  Future<void> _pickNewPdf() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        withData: true,
      );
      if (result != null && result.files.isNotEmpty && result.files.first.bytes != null) {
        setState(() {
          _newPdfBytes = result.files.first.bytes;
          _newPdfName = result.files.first.name;
          _removePdf = false;
        });
      }
    } catch (_) {}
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
              const Text('Bill Photograph', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined, color: AppColors.primary),
                title: const Text('Capture from Camera'),
                onTap: () {
                  Navigator.pop(context);
                  _pickNewImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined, color: AppColors.secondary),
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

  Future<void> _selectDate({required bool isDue}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isDue ? (_dueDate ?? DateTime.now()) : _selectedDate,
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
      dueDate: _dueDate,
      totalAmount: total,
      paidAmount: paid,
      newImageBytes: _newImageBytes,
      newImageName: _newImageName,
      removeImage: _removeImage,
      newAttachmentBytes: _newPdfBytes,
      newAttachmentName: _newPdfName,
      removeAttachment: _removePdf,
      categoryId: _selectedCategoryId,
      vendorName: _vendorController.text.trim(),
      billNumber: _billNumberController.text.trim(),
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
    final hasExistingImage =
        !_removeImage && widget.bill.signedImageUrl != null && widget.bill.signedImageUrl!.isNotEmpty;
    final hasExistingPdf =
        !_removePdf && widget.bill.attachmentPath != null && widget.bill.attachmentPath!.isNotEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text('Edit Bill')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Optional Image preview, replace, or remove
              const Text('Bill Photograph (Optional)', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),

              if (_newImageBytes != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.memory(_newImageBytes!, width: double.infinity, height: 180, fit: BoxFit.cover),
                )
              else if (hasExistingImage)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: CachedNetworkImage(
                    imageUrl: widget.bill.signedImageUrl!,
                    width: double.infinity,
                    height: 180,
                    fit: BoxFit.cover,
                  ),
                ),

              const SizedBox(height: 8),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _showImageSourceDialog,
                    icon: const Icon(Icons.camera_alt_outlined, size: 18),
                    label: Text(hasExistingImage || _newImageBytes != null ? 'Replace Photo' : 'Add Photo'),
                  ),
                  const SizedBox(width: 8),
                  if (hasExistingImage || _newImageBytes != null)
                    TextButton.icon(
                      onPressed: () => setState(() {
                        _newImageBytes = null;
                        _removeImage = true;
                      }),
                      icon: const Icon(Icons.delete_outline, color: AppColors.unpaid, size: 18),
                      label: const Text('Remove Photo', style: TextStyle(color: AppColors.unpaid)),
                    ),
                ],
              ),
              const SizedBox(height: 16),

              CustomTextField(
                controller: _billNameController,
                label: 'Bill Name *',
                prefixIcon: Icons.receipt_long_outlined,
                validator: (v) => Validators.validateRequired(v, 'Bill name'),
              ),
              const SizedBox(height: 16),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Category', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  TextButton.icon(
                    onPressed: () => Navigator.pushNamed(context, '/add-category'),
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
                items: categoryProvider.categories.map((cat) {
                  return DropdownMenuItem<String>(
                    value: cat.id,
                    child: Text(cat.name, style: const TextStyle(fontSize: 14)),
                  );
                }).toList(),
                onChanged: (val) => setState(() => _selectedCategoryId = val),
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: _dateTile('Bill Date *', Formatters.formatDate(_selectedDate), () => _selectDate(isDue: false)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _dateTile(
                      'Due Date (Opt.)',
                      _dueDate != null ? Formatters.formatDate(_dueDate!) : 'No due date',
                      () => _selectDate(isDue: true),
                      onClear: _dueDate != null ? () => setState(() => _dueDate = null) : null,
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
                      label: 'Vendor / Shop',
                      prefixIcon: Icons.store_outlined,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: CustomTextField(
                      controller: _billNumberController,
                      label: 'Bill Number',
                      prefixIcon: Icons.tag_rounded,
                    ),
                  ),
                ],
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

              CustomTextField(
                controller: _descriptionController,
                label: 'Description / Notes',
                maxLines: 3,
                prefixIcon: Icons.notes_rounded,
              ),
              const SizedBox(height: 16),

              // PDF Attachment Replace / Remove
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _pickNewPdf,
                    icon: const Icon(Icons.picture_as_pdf_outlined, color: AppColors.unpaid, size: 18),
                    label: Text(
                      _newPdfName ?? (hasExistingPdf ? 'Replace PDF' : 'Attach PDF'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (hasExistingPdf || _newPdfBytes != null)
                    TextButton(
                      onPressed: () => setState(() {
                        _newPdfBytes = null;
                        _newPdfName = null;
                        _removePdf = true;
                      }),
                      child: const Text('Remove PDF', style: TextStyle(color: AppColors.unpaid)),
                    ),
                ],
              ),
              const SizedBox(height: 24),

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

  Widget _dateTile(String label, String value, VoidCallback onTap, {VoidCallback? onClear}) {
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
                Flexible(child: Text(value, style: const TextStyle(fontSize: 13), overflow: TextOverflow.ellipsis)),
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
