import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/emi_provider.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_constants.dart';
import '../../utils/formatters.dart';
import '../../utils/validators.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_textfield.dart';

class AddEmiScreen extends StatefulWidget {
  const AddEmiScreen({super.key});

  @override
  State<AddEmiScreen> createState() => _AddEmiScreenState();
}

class _AddEmiScreenState extends State<AddEmiScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emiNameController = TextEditingController();
  final _financeCompanyController = TextEditingController();
  final _loanRefController = TextEditingController();
  final _loanAmountController = TextEditingController();
  final _emiAmountController = TextEditingController();
  final _totalInstallmentsController = TextEditingController();
  final _paidInstallmentsController = TextEditingController(text: '0');
  final _interestRateController = TextEditingController();
  final _descriptionController = TextEditingController();

  String _frequency = 'Monthly';
  DateTime _startDate = DateTime.now();
  DateTime _nextDueDate = DateTime.now().add(const Duration(days: 30));
  DateTime? _endDate;
  Uint8List? _docBytes;
  String? _docName;
  bool _isSubmitting = false;

  final ImagePicker _picker = ImagePicker();

  @override
  void dispose() {
    _emiNameController.dispose();
    _financeCompanyController.dispose();
    _loanRefController.dispose();
    _loanAmountController.dispose();
    _emiAmountController.dispose();
    _totalInstallmentsController.dispose();
    _paidInstallmentsController.dispose();
    _interestRateController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDocument(ImageSource source) async {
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
          _docBytes = bytes;
          _docName = picked.name;
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not pick image: $e')),
      );
    }
  }

  Future<void> _pickDate({
    required DateTime initial,
    required ValueChanged<DateTime> onSelected,
  }) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) onSelected(picked);
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final emiProvider = Provider.of<EmiProvider>(context, listen: false);
    final user = authProvider.currentUser;
    if (user == null) return;

    final totalInst = int.parse(_totalInstallmentsController.text.trim());
    final paidInst = int.tryParse(_paidInstallmentsController.text.trim()) ?? 0;
    if (paidInst < 0 || paidInst > totalInst) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Paid installments must be between 0 and total installments.'),
          backgroundColor: AppColors.unpaid,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    final success = await emiProvider.createEmi(
      userId: user.id,
      emiName: _emiNameController.text.trim(),
      loanAmount: double.parse(_loanAmountController.text.trim()),
      emiAmount: double.parse(_emiAmountController.text.trim()),
      frequency: _frequency,
      startDate: _startDate,
      nextDueDate: _nextDueDate,
      totalInstallments: totalInst,
      paidInstallments: paidInst,
      endDate: _endDate,
      financeCompany: _financeCompanyController.text.trim(),
      loanAccountRef: _loanRefController.text.trim(),
      interestRate: double.tryParse(_interestRateController.text.trim()),
      description: _descriptionController.text.trim(),
      documentBytes: _docBytes,
      documentName: _docName,
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('EMI saved successfully!'),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(emiProvider.errorMessage ?? 'Failed to save EMI'),
          backgroundColor: AppColors.unpaid,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Loan / EMI')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CustomTextField(
                controller: _emiNameController,
                label: 'EMI / Loan Name *',
                hint: 'e.g. Tractor Loan, Bike EMI, Home Loan',
                prefixIcon: Icons.account_balance_outlined,
                validator: (v) => Validators.validateRequired(v, 'EMI name'),
              ),
              const SizedBox(height: 16),

              CustomTextField(
                controller: _financeCompanyController,
                label: 'Bank / Finance Company (Optional)',
                hint: 'e.g. SBI, HDFC, Bajaj Finserv',
                prefixIcon: Icons.business_outlined,
              ),
              const SizedBox(height: 16),

              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: CustomTextField(
                      controller: _loanAmountController,
                      label: 'Total Loan Amount (₹) *',
                      hint: '0.00',
                      prefixIcon: Icons.currency_rupee_rounded,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      validator: (v) => Validators.validatePositiveAmount(v, 'Loan amount'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: CustomTextField(
                      controller: _emiAmountController,
                      label: 'EMI Amount (₹) *',
                      hint: '0.00',
                      prefixIcon: Icons.payments_outlined,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      validator: (v) => Validators.validatePositiveAmount(v, 'EMI amount'),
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
                      controller: _totalInstallmentsController,
                      label: 'Total Installments *',
                      hint: 'e.g. 24',
                      prefixIcon: Icons.format_list_numbered_rounded,
                      keyboardType: TextInputType.number,
                      validator: (v) => Validators.validatePositiveInteger(v, 'Installments'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: CustomTextField(
                      controller: _paidInstallmentsController,
                      label: 'Already Paid',
                      hint: '0',
                      prefixIcon: Icons.check_circle_outline_rounded,
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              const Text('Payment Frequency *', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                value: _frequency,
                decoration: InputDecoration(
                  filled: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                ),
                items: AppConstants.emiFrequencies
                    .map((f) => DropdownMenuItem(value: f, child: Text(f)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _frequency = val);
                },
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: _buildDateTile(
                      label: 'Start Date *',
                      value: Formatters.formatDate(_startDate),
                      onTap: () => _pickDate(
                        initial: _startDate,
                        onSelected: (d) => setState(() => _startDate = d),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildDateTile(
                      label: 'Next Due Date *',
                      value: Formatters.formatDate(_nextDueDate),
                      onTap: () => _pickDate(
                        initial: _nextDueDate,
                        onSelected: (d) => setState(() => _nextDueDate = d),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: _buildDateTile(
                      label: 'End Date (Optional)',
                      value: _endDate != null ? Formatters.formatDate(_endDate!) : 'Select date',
                      onTap: () => _pickDate(
                        initial: _endDate ?? _nextDueDate,
                        onSelected: (d) => setState(() => _endDate = d),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: CustomTextField(
                      controller: _interestRateController,
                      label: 'Interest % (Opt.)',
                      hint: 'e.g. 9.5',
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              CustomTextField(
                controller: _loanRefController,
                label: 'Loan Account Reference (Optional)',
                hint: 'Last 4 digits or reference ID',
                prefixIcon: Icons.tag_rounded,
              ),
              const SizedBox(height: 16),

              CustomTextField(
                controller: _descriptionController,
                label: 'Notes / Description (Optional)',
                hint: 'Additional loan details...',
                maxLines: 3,
                prefixIcon: Icons.notes_rounded,
              ),
              const SizedBox(height: 16),

              // Optional Loan Document Image
              const Text('Loan Document / Photo (Optional)', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              if (_docBytes == null)
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickDocument(ImageSource.camera),
                        icon: const Icon(Icons.camera_alt_outlined),
                        label: const Text('Camera'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickDocument(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Gallery'),
                      ),
                    ),
                  ],
                )
              else
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.memory(_docBytes!, width: double.infinity, height: 160, fit: BoxFit.cover),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: IconButton.filled(
                        style: IconButton.styleFrom(backgroundColor: Colors.white),
                        icon: const Icon(Icons.close_rounded, color: AppColors.unpaid),
                        onPressed: () => setState(() {
                          _docBytes = null;
                          _docName = null;
                        }),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 28),

              CustomButton(
                text: 'Save EMI',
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
                  child: Text(value, style: const TextStyle(fontSize: 14), overflow: TextOverflow.ellipsis),
                ),
                const Icon(Icons.calendar_today_rounded, size: 18, color: AppColors.textSecondary),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
