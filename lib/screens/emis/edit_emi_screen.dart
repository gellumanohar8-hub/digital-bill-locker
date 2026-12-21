import 'dart:typed_data';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../models/emi_model.dart';
import '../../providers/emi_provider.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_constants.dart';
import '../../utils/formatters.dart';
import '../../utils/validators.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_textfield.dart';

class EditEmiScreen extends StatefulWidget {
  final EmiModel emi;

  const EditEmiScreen({super.key, required this.emi});

  @override
  State<EditEmiScreen> createState() => _EditEmiScreenState();
}

class _EditEmiScreenState extends State<EditEmiScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _emiNameController;
  late TextEditingController _financeCompanyController;
  late TextEditingController _loanRefController;
  late TextEditingController _loanAmountController;
  late TextEditingController _emiAmountController;
  late TextEditingController _totalInstallmentsController;
  late TextEditingController _paidInstallmentsController;
  late TextEditingController _interestRateController;
  late TextEditingController _descriptionController;

  late String _frequency;
  late DateTime _startDate;
  late DateTime _nextDueDate;
  DateTime? _endDate;
  Uint8List? _newDocBytes;
  String? _newDocName;
  bool _removeDoc = false;
  bool _isSubmitting = false;

  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _emiNameController = TextEditingController(text: widget.emi.emiName);
    _financeCompanyController = TextEditingController(text: widget.emi.financeCompany ?? '');
    _loanRefController = TextEditingController(text: widget.emi.loanAccountRef ?? '');
    _loanAmountController = TextEditingController(text: widget.emi.loanAmount.toStringAsFixed(2));
    _emiAmountController = TextEditingController(text: widget.emi.emiAmount.toStringAsFixed(2));
    _totalInstallmentsController = TextEditingController(text: widget.emi.totalInstallments.toString());
    _paidInstallmentsController = TextEditingController(text: widget.emi.paidInstallments.toString());
    _interestRateController = TextEditingController(text: widget.emi.interestRate?.toString() ?? '');
    _descriptionController = TextEditingController(text: widget.emi.description ?? '');
    _frequency = widget.emi.frequency;
    _startDate = widget.emi.startDate;
    _nextDueDate = widget.emi.nextDueDate;
    _endDate = widget.emi.endDate;
  }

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
      final picked = await _picker.pickImage(source: source, maxWidth: 1600, maxHeight: 1600, imageQuality: 85);
      if (picked != null) {
        final bytes = await picked.readAsBytes();
        setState(() {
          _newDocBytes = bytes;
          _newDocName = picked.name;
          _removeDoc = false;
        });
      }
    } catch (_) {}
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;
    final totalInst = int.parse(_totalInstallmentsController.text.trim());
    final paidInst = int.tryParse(_paidInstallmentsController.text.trim()) ?? 0;

    setState(() => _isSubmitting = true);
    final provider = Provider.of<EmiProvider>(context, listen: false);
    final ok = await provider.updateEmi(
      existingEmi: widget.emi,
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
      newDocumentBytes: _newDocBytes,
      newDocumentName: _newDocName,
      removeDocument: _removeDoc,
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (ok) {
      final updated = provider.emis.firstWhere((e) => e.id == widget.emi.id, orElse: () => widget.emi);
      Navigator.pop(context, updated);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.errorMessage ?? 'Update failed'), backgroundColor: AppColors.unpaid),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasExistingDoc = !_removeDoc && widget.emi.signedDocumentUrl != null && widget.emi.signedDocumentUrl!.isNotEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text('Edit EMI')),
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
                validator: (v) => Validators.validateRequired(v, 'EMI name'),
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _financeCompanyController,
                label: 'Bank / Finance Company',
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: CustomTextField(
                      controller: _loanAmountController,
                      label: 'Loan Amount (₹) *',
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      validator: (v) => Validators.validatePositiveAmount(v, 'Loan amount'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: CustomTextField(
                      controller: _emiAmountController,
                      label: 'EMI Amount (₹) *',
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      validator: (v) => Validators.validatePositiveAmount(v, 'EMI amount'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: CustomTextField(
                      controller: _totalInstallmentsController,
                      label: 'Total Installments *',
                      keyboardType: TextInputType.number,
                      validator: (v) => Validators.validatePositiveInteger(v, 'Installments'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: CustomTextField(
                      controller: _paidInstallmentsController,
                      label: 'Paid Installments',
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _frequency,
                decoration: InputDecoration(
                  labelText: 'Frequency',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                items: AppConstants.emiFrequencies.map((f) => DropdownMenuItem(value: f, child: Text(f))).toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _frequency = v);
                },
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Next Due Date'),
                subtitle: Text(Formatters.formatDate(_nextDueDate)),
                trailing: const Icon(Icons.calendar_today_rounded),
                onTap: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: _nextDueDate,
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                  );
                  if (d != null) setState(() => _nextDueDate = d);
                },
              ),
              CustomTextField(
                controller: _descriptionController,
                label: 'Notes / Description',
                maxLines: 2,
              ),
              const SizedBox(height: 16),
              if (_newDocBytes != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.memory(_newDocBytes!, width: double.infinity, height: 160, fit: BoxFit.cover),
                )
              else if (hasExistingDoc)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: CachedNetworkImage(
                    imageUrl: widget.emi.signedDocumentUrl!,
                    width: double.infinity,
                    height: 160,
                    fit: BoxFit.cover,
                  ),
                ),
              const SizedBox(height: 8),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _pickDocument(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined, size: 18),
                    label: const Text('Replace Doc'),
                  ),
                  const SizedBox(width: 8),
                  if (hasExistingDoc || _newDocBytes != null)
                    TextButton.icon(
                      onPressed: () => setState(() {
                        _newDocBytes = null;
                        _removeDoc = true;
                      }),
                      icon: const Icon(Icons.delete_outline, color: AppColors.unpaid, size: 18),
                      label: const Text('Remove', style: TextStyle(color: AppColors.unpaid)),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              CustomButton(text: 'Save Changes', isLoading: _isSubmitting, onPressed: _handleSave),
            ],
          ),
        ),
      ),
    );
  }
}
