import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/bill_model.dart';
import '../utils/app_colors.dart';
import '../utils/formatters.dart';
import 'payment_status_badge.dart';

class BillCard extends StatelessWidget {
  final BillModel bill;
  final VoidCallback onTap;

  const BillCard({
    super.key,
    required this.bill,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasImage = bill.signedImageUrl != null && bill.signedImageUrl!.isNotEmpty;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Thumbnail or Clean Document Placeholder
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: 58,
                  height: 58,
                  color: isDark ? AppColors.darkSurface : AppColors.background,
                  child: hasImage
                      ? CachedNetworkImage(
                          imageUrl: bill.signedImageUrl!,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => const Center(
                            child: SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                          errorWidget: (context, url, error) => const Icon(
                            Icons.description_outlined,
                            size: 26,
                            color: AppColors.textMuted,
                          ),
                        )
                      : Icon(
                          bill.hasAttachment
                              ? Icons.picture_as_pdf_outlined
                              : Icons.description_outlined,
                          size: 26,
                          color: bill.hasAttachment ? AppColors.unpaid : AppColors.secondary,
                        ),
                ),
              ),
              const SizedBox(width: 12),

              // Bill Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (bill.isFavorite) ...[
                          const Icon(Icons.star_rounded, size: 16, color: AppColors.partiallyPaid),
                          const SizedBox(width: 4),
                        ],
                        Expanded(
                          child: Text(
                            bill.billName,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        PaymentStatusBadge(status: bill.paymentStatus, compact: true),
                      ],
                    ),
                    const SizedBox(height: 4),

                    // Vendor & Category
                    Row(
                      children: [
                        if (bill.vendorName != null && bill.vendorName!.isNotEmpty) ...[
                          const Icon(Icons.store_outlined, size: 13, color: AppColors.textMuted),
                          const SizedBox(width: 3),
                          Flexible(
                            child: Text(
                              bill.vendorName!,
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        if (bill.categoryName != null)
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: isDark ? AppColors.darkSurface : AppColors.background,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                bill.categoryName!,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),

                    // Date / Due Status & Amount
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Text(
                              Formatters.formatDate(bill.billDate),
                              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                            ),
                            if (bill.isOverdue) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                decoration: BoxDecoration(
                                  color: AppColors.unpaidLight,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  'OVERDUE',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.unpaid,
                                  ),
                                ),
                              ),
                            ] else if (bill.isDueToday) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                decoration: BoxDecoration(
                                  color: AppColors.partiallyPaidLight,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  'DUE TODAY',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.partiallyPaid,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              Formatters.formatCurrency(bill.totalAmount),
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: isDark ? AppColors.darkTextPrimary : AppColors.primary,
                              ),
                            ),
                            if (bill.paymentStatus != PaymentStatus.paid)
                              Text(
                                'Due: ${Formatters.formatCurrency(bill.remainingAmount)}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: bill.paymentStatus == PaymentStatus.unpaid
                                      ? AppColors.unpaid
                                      : AppColors.partiallyPaid,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
