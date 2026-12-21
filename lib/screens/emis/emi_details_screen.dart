import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/emi_model.dart';
import '../../providers/emi_provider.dart';
import '../../routes/app_routes.dart';
import '../../utils/app_colors.dart';
import '../../utils/formatters.dart';
import '../../widgets/custom_button.dart';

class EmiDetailsScreen extends StatefulWidget {
  final EmiModel emi;

  const EmiDetailsScreen({super.key, required this.emi});

  @override
  State<EmiDetailsScreen> createState() => _EmiDetailsScreenState();
}

class _EmiDetailsScreenState extends State<EmiDetailsScreen> {
  late EmiModel _emi;

  @override
  void initState() {
    super.initState();
    _emi = widget.emi;
  }

  Future<void> _confirmMarkAsPaid() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Mark EMI as Paid?'),
        content: Text(
          'Confirm payment of ${Formatters.formatCurrency(_emi.emiAmount)} for installment ${_emi.paidInstallments + 1} of ${_emi.totalInstallments}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.secondary, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm Paid'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final provider = Provider.of<EmiProvider>(context, listen: false);
    final updated = await provider.markInstallmentPaid(_emi);
    if (updated != null && mounted) {
      setState(() => _emi = updated);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Installment marked as paid!'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  Future<void> _showCorrectInstallmentsDialog() async {
    final controller = TextEditingController(text: _emi.paidInstallments.toString());
    DateTime pickedDueDate = _emi.nextDueDate;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Correct EMI Progress'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Paid Installments (0 - ${_emi.totalInstallments})',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              InkWell(
                onTap: () async {
                  final d = await showDatePicker(
                    context: ctx,
                    initialDate: pickedDueDate,
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                  );
                  if (d != null) setDialogState(() => pickedDueDate = d);
                },
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Next Due Date',
                    border: OutlineInputBorder(),
                  ),
                  child: Text(Formatters.formatDate(pickedDueDate)),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (saved != true || !mounted) return;
    final parsed = int.tryParse(controller.text.trim());
    if (parsed == null || parsed < 0 || parsed > _emi.totalInstallments) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Enter a valid count between 0 and ${_emi.totalInstallments}.'),
          backgroundColor: AppColors.unpaid,
        ),
      );
      return;
    }

    final provider = Provider.of<EmiProvider>(context, listen: false);
    final updated = await provider.updateInstallmentCount(
      emi: _emi,
      paidInstallments: parsed,
      nextDueDate: pickedDueDate,
    );
    if (updated != null && mounted) {
      setState(() => _emi = updated);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('EMI progress updated'), backgroundColor: AppColors.success),
      );
    }
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete EMI Record?'),
        content: const Text('This will permanently remove this loan record and cancel its payment reminders.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.unpaid, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final provider = Provider.of<EmiProvider>(context, listen: false);
    final ok = await provider.deleteEmi(_emi);
    if (ok && mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_emi.emiName),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit EMI',
            onPressed: () async {
              final res = await Navigator.pushNamed(context, AppRoutes.editEmi, arguments: _emi);
              if (res is EmiModel && mounted) {
                setState(() => _emi = res);
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.unpaid),
            tooltip: 'Delete EMI',
            onPressed: _confirmDelete,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Progress Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _emi.displayDueStatus.toUpperCase(),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _emi.isCompleted
                                ? AppColors.success
                                : _emi.isOverdue
                                    ? AppColors.unpaid
                                    : AppColors.secondary,
                          ),
                        ),
                        Text(
                          '${(_emi.progress * 100).toStringAsFixed(0)}% Completed',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: _emi.progress,
                        minHeight: 8,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          _emi.isCompleted ? AppColors.success : AppColors.secondary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _metric('Paid Installments', '${_emi.paidInstallments} / ${_emi.totalInstallments}'),
                        ),
                        Expanded(
                          child: _metric('Remaining', '${_emi.remainingInstallments}'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _metric('EMI Amount', Formatters.formatCurrency(_emi.emiAmount)),
                        ),
                        Expanded(
                          child: _metric('Next Due Date', _emi.isCompleted ? 'Completed' : Formatters.formatDate(_emi.nextDueDate)),
                        ),
                      ],
                    ),
                    if (!_emi.isCompleted) ...[
                      const SizedBox(height: 16),
                      CustomButton(
                        text: 'Mark EMI as Paid',
                        icon: Icons.check_circle_outline_rounded,
                        backgroundColor: AppColors.secondary,
                        onPressed: _confirmMarkAsPaid,
                      ),
                    ],
                    const SizedBox(height: 8),
                    Center(
                      child: TextButton.icon(
                        onPressed: _showCorrectInstallmentsDialog,
                        icon: const Icon(Icons.tune_rounded, size: 16),
                        label: const Text('Correct Installment Count / Due Date'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Financial Summary & Details
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Loan Details', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 12),
                    _row('Original Loan Amount', Formatters.formatCurrency(_emi.loanAmount)),
                    _row(
                      'Est. Remaining Installments Total',
                      Formatters.formatCurrency(_emi.estimatedRemainingPayments),
                    ),
                    _row('Finance Company', _emi.financeCompany ?? 'Not specified'),
                    if (_emi.loanAccountRef != null && _emi.loanAccountRef!.isNotEmpty)
                      _row('Account Reference', _emi.loanAccountRef!),
                    _row('Payment Frequency', _emi.frequency),
                    if (_emi.interestRate != null)
                      _row('Interest Rate', '${_emi.interestRate}%'),
                    _row('Start Date', Formatters.formatDate(_emi.startDate)),
                    if (_emi.endDate != null)
                      _row('End Date', Formatters.formatDate(_emi.endDate!)),
                    if (_emi.description != null && _emi.description!.isNotEmpty)
                      _row('Description', _emi.description!),
                  ],
                ),
              ),
            ),

            if (_emi.signedDocumentUrl != null && _emi.signedDocumentUrl!.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text('Loan Document', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: CachedNetworkImage(
                  imageUrl: _emi.signedDocumentUrl!,
                  width: double.infinity,
                  height: 220,
                  fit: BoxFit.cover,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _metric(String label, String val) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        const SizedBox(height: 2),
        Text(val, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
      ],
    );
  }

  Widget _row(String label, String val) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          ),
          Expanded(
            child: Text(val, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
