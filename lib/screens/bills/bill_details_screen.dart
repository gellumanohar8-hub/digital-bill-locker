import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import '../../models/bill_model.dart';
import '../../providers/bill_provider.dart';
import '../../routes/app_routes.dart';
import '../../utils/app_colors.dart';
import '../../utils/formatters.dart';
import '../../utils/validators.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_textfield.dart';
import '../../widgets/payment_status_badge.dart';

class BillDetailsScreen extends StatefulWidget {
  final BillModel bill;

  const BillDetailsScreen({super.key, required this.bill});

  @override
  State<BillDetailsScreen> createState() => _BillDetailsScreenState();
}

class _BillDetailsScreenState extends State<BillDetailsScreen> {
  late BillModel _currentBill;

  @override
  void initState() {
    super.initState();
    _currentBill = widget.bill;
  }

  void _showUpdatePaymentDialog() {
    final paidController = TextEditingController(text: _currentBill.paidAmount.toStringAsFixed(2));
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Update Paid Amount', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Total Bill: ${Formatters.formatCurrency(_currentBill.totalAmount)}',
                style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: paidController,
                label: 'New Paid Amount (₹)',
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                prefixIcon: Icons.currency_rupee_rounded,
                validator: (val) => Validators.validatePaidAmount(val, _currentBill.totalAmount),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () {
                    paidController.text = _currentBill.totalAmount.toStringAsFixed(2);
                  },
                  icon: const Icon(Icons.done_all_rounded, size: 16, color: AppColors.success),
                  label: const Text(
                    'Mark Fully Paid',
                    style: TextStyle(color: AppColors.success, fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final newPaid = double.parse(paidController.text.trim());
              Navigator.pop(dialogCtx);

              final billProvider = Provider.of<BillProvider>(context, listen: false);
              final success = await billProvider.updatePaymentAmount(
                bill: _currentBill,
                newPaidAmount: newPaid,
              );

              if (success && mounted) {
                setState(() {
                  final rem = _currentBill.totalAmount - newPaid;
                  _currentBill = _currentBill.copyWith(
                    paidAmount: newPaid,
                    remainingAmount: rem < 0 ? 0.0 : rem,
                    paymentStatus: PaymentStatus.calculate(_currentBill.totalAmount, newPaid),
                  );
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Payment updated successfully!'),
                    backgroundColor: AppColors.success,
                  ),
                );
              }
            },
            child: const Text('Update', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _confirmDelete() {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Bill?', style: TextStyle(fontWeight: FontWeight.w700)),
        content: const Text('Are you sure you want to delete this bill? The image and all details will be permanently removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.unpaid),
            onPressed: () async {
              Navigator.pop(dialogCtx);
              final billProvider = Provider.of<BillProvider>(context, listen: false);
              final success = await billProvider.deleteBill(_currentBill);
              if (mounted) {
                if (success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Bill deleted successfully')),
                  );
                  Navigator.pop(context);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(billProvider.errorMessage ?? 'Delete failed')),
                  );
                }
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _openFullScreenImage() {
    if (_currentBill.signedImageUrl == null || _currentBill.signedImageUrl!.isEmpty) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            iconTheme: const IconThemeData(color: Colors.white),
            title: Text(_currentBill.billName, style: const TextStyle(color: Colors.white, fontSize: 16)),
          ),
          body: Center(
            child: InteractiveViewer(
              panEnabled: true,
              boundaryMargin: const EdgeInsets.all(20),
              minScale: 0.5,
              maxScale: 4,
              child: CachedNetworkImage(
                imageUrl: _currentBill.signedImageUrl!,
                fit: BoxFit.contain,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(_currentBill.billName, style: const TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined, color: AppColors.textPrimary),
            tooltip: 'Edit Bill',
            onPressed: () async {
              final result = await Navigator.pushNamed(
                context,
                AppRoutes.editBill,
                arguments: _currentBill,
              );
              if (result != null && result is BillModel) {
                setState(() => _currentBill = result);
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.unpaid),
            tooltip: 'Delete Bill',
            onPressed: _confirmDelete,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Bill Image Card
            GestureDetector(
              onTap: _openFullScreenImage,
              child: Container(
                width: double.infinity,
                height: 250,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (_currentBill.signedImageUrl != null && _currentBill.signedImageUrl!.isNotEmpty)
                        CachedNetworkImage(
                          imageUrl: _currentBill.signedImageUrl!,
                          fit: BoxFit.cover,
                          placeholder: (c, u) => const Center(child: CircularProgressIndicator()),
                          errorWidget: (c, u, e) => const Center(
                            child: Icon(Icons.broken_image_rounded, size: 48, color: AppColors.textMuted),
                          ),
                        )
                      else
                        const Center(child: Icon(Icons.receipt_long_rounded, size: 48, color: AppColors.textMuted)),

                      // Tap to zoom hint overlay
                      Positioned(
                        bottom: 12,
                        right: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.7),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.zoom_in, color: Colors.white, size: 16),
                              SizedBox(width: 4),
                              Text('Tap to zoom', style: TextStyle(color: Colors.white, fontSize: 12)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Financial Breakdown Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Payment Status', style: TextStyle(fontSize: 14, color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
                      PaymentStatusBadge(status: _currentBill.paymentStatus),
                    ],
                  ),
                  const Divider(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total Bill Amount', style: TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                      Text(Formatters.formatCurrency(_currentBill.totalAmount), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Amount Paid', style: TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                      Text(Formatters.formatCurrency(_currentBill.paidAmount), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.success)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Remaining Balance', style: TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                      Text(
                        Formatters.formatCurrency(_currentBill.remainingAmount),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: _currentBill.paymentStatus == PaymentStatus.paid ? AppColors.textSecondary : AppColors.unpaid,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  CustomButton(
                    text: 'Update Payment',
                    icon: Icons.edit_note_rounded,
                    backgroundColor: AppColors.secondary,
                    onPressed: _showUpdatePaymentDialog,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Metadata Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Bill Information', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                  const SizedBox(height: 14),
                  _buildDetailRow('Bill Date', Formatters.formatDate(_currentBill.billDate)),
                  _buildDetailRow('Category', _currentBill.categoryName ?? 'Unassigned'),
                  _buildDetailRow('Vendor / Shop', _currentBill.vendorName ?? 'None specified'),
                  if (_currentBill.description != null && _currentBill.description!.isNotEmpty)
                    _buildDetailRow('Description', _currentBill.description!),
                  if (_currentBill.createdAt != null)
                    _buildDetailRow('Added On', Formatters.formatDateTime(_currentBill.createdAt!)),
                  if (_currentBill.updatedAt != null)
                    _buildDetailRow('Last Updated', Formatters.formatDateTime(_currentBill.updatedAt!)),
                ],
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
