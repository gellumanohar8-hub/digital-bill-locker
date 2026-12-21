import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/bill_model.dart';
import '../../providers/bill_provider.dart';
import '../../routes/app_routes.dart';
import '../../services/export_service.dart';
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
        title: const Text('Update Paid Amount'),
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
              const SizedBox(height: 8),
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
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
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
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }

  void _confirmDelete() {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Delete Bill?'),
        content: const Text('Are you sure you want to delete this bill? All details and attached files will be permanently removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.unpaid, foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.pop(dialogCtx);
              final billProvider = Provider.of<BillProvider>(context, listen: false);
              final success = await billProvider.deleteBill(_currentBill);
              if (mounted) {
                if (success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Bill deleted')),
                  );
                  Navigator.pop(context);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(billProvider.errorMessage ?? 'Delete failed')),
                  );
                }
              }
            },
            child: const Text('Delete'),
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

  Future<void> _openAttachment() async {
    final url = _currentBill.signedAttachmentUrl;
    if (url == null || url.isEmpty) return;
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasImage = _currentBill.signedImageUrl != null && _currentBill.signedImageUrl!.isNotEmpty;
    final hasPdf = _currentBill.signedAttachmentUrl != null && _currentBill.signedAttachmentUrl!.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text(_currentBill.billName),
        actions: [
          IconButton(
            icon: Icon(
              _currentBill.isFavorite ? Icons.star_rounded : Icons.star_outline_rounded,
              color: _currentBill.isFavorite ? AppColors.partiallyPaid : null,
            ),
            tooltip: 'Favorite',
            onPressed: () async {
              final provider = Provider.of<BillProvider>(context, listen: false);
              final ok = await provider.toggleFavorite(_currentBill);
              if (ok && mounted) {
                setState(() {
                  _currentBill = _currentBill.copyWith(isFavorite: !_currentBill.isFavorite);
                });
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.share_outlined),
            tooltip: 'Share Bill',
            onPressed: () => ExportService.shareSingleBill(_currentBill),
          ),
          IconButton(
            icon: const Icon(Icons.edit_outlined),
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
          PopupMenuButton<String>(
            onSelected: (val) async {
              if (val == 'archive') {
                final provider = Provider.of<BillProvider>(context, listen: false);
                final ok = await provider.toggleArchive(_currentBill);
                if (ok && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(_currentBill.isArchived ? 'Bill restored from archive' : 'Bill archived'),
                    ),
                  );
                  Navigator.pop(context);
                }
              } else if (val == 'delete') {
                _confirmDelete();
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'archive',
                child: Text(_currentBill.isArchived ? 'Restore from Archive' : 'Archive Bill'),
              ),
              const PopupMenuItem(
                value: 'delete',
                child: Text('Delete Bill', style: TextStyle(color: AppColors.unpaid)),
              ),
            ],
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Bill Image or Clean Document Placeholder
            if (hasImage)
              GestureDetector(
                onTap: _openFullScreenImage,
                child: Card(
                  clipBehavior: Clip.antiAlias,
                  child: SizedBox(
                    width: double.infinity,
                    height: 240,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CachedNetworkImage(
                          imageUrl: _currentBill.signedImageUrl!,
                          fit: BoxFit.cover,
                          placeholder: (c, u) => const Center(child: CircularProgressIndicator()),
                          errorWidget: (c, u, e) => const Center(
                            child: Icon(Icons.broken_image_rounded, size: 48, color: AppColors.textMuted),
                          ),
                        ),
                        Positioned(
                          bottom: 10,
                          right: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.7),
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
              )
            else
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.secondary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.description_outlined, size: 32, color: AppColors.secondary),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Digital Record Only', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                            SizedBox(height: 2),
                            Text(
                              'No paper bill photo attached. You can add one anytime via Edit.',
                              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            if (hasPdf) ...[
              const SizedBox(height: 12),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.picture_as_pdf_rounded, color: AppColors.unpaid),
                  title: const Text('Attached PDF Document', style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: const Text('Tap to open or download'),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                  onTap: _openAttachment,
                ),
              ),
            ],
            const SizedBox(height: 16),

            // Financial Breakdown
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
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
                    _amountRow('Total Bill Amount', Formatters.formatCurrency(_currentBill.totalAmount)),
                    const SizedBox(height: 8),
                    _amountRow('Amount Paid', Formatters.formatCurrency(_currentBill.paidAmount), valueColor: AppColors.success),
                    const SizedBox(height: 8),
                    _amountRow(
                      'Remaining Balance',
                      Formatters.formatCurrency(_currentBill.remainingAmount),
                      valueColor: _currentBill.paymentStatus == PaymentStatus.paid ? AppColors.textSecondary : AppColors.unpaid,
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
            ),
            const SizedBox(height: 16),

            // Bill Information
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Bill Information', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 12),
                    _buildDetailRow('Bill Date', Formatters.formatDate(_currentBill.billDate)),
                    if (_currentBill.dueDate != null)
                      _buildDetailRow(
                        'Due Date',
                        '${Formatters.formatDate(_currentBill.dueDate!)} (${_currentBill.dueStatusLabel})',
                      ),
                    _buildDetailRow('Category', _currentBill.categoryName ?? 'Unassigned'),
                    _buildDetailRow('Vendor / Shop', _currentBill.vendorName ?? 'Not specified'),
                    if (_currentBill.billNumber != null && _currentBill.billNumber!.isNotEmpty)
                      _buildDetailRow('Bill Number', _currentBill.billNumber!),
                    if (_currentBill.description != null && _currentBill.description!.isNotEmpty)
                      _buildDetailRow('Description', _currentBill.description!),
                    if (_currentBill.createdAt != null)
                      _buildDetailRow('Added On', Formatters.formatDateTime(_currentBill.createdAt!)),
                    if (_currentBill.updatedAt != null)
                      _buildDetailRow('Last Updated', Formatters.formatDateTime(_currentBill.updatedAt!)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _amountRow(String label, String val, {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
        Text(val, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: valueColor)),
      ],
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
