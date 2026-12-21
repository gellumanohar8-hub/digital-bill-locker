import 'package:flutter/material.dart';
import '../models/emi_model.dart';
import '../utils/app_colors.dart';
import '../utils/formatters.dart';

class EmiCard extends StatelessWidget {
  final EmiModel emi;
  final VoidCallback onTap;

  const EmiCard({
    super.key,
    required this.emi,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final statusColor = emi.isCompleted
        ? AppColors.success
        : emi.isOverdue
            ? AppColors.unpaid
            : emi.isDueToday
                ? AppColors.partiallyPaid
                : AppColors.secondary;
    final statusBg = emi.isCompleted
        ? AppColors.successLight
        : emi.isOverdue
            ? AppColors.unpaidLight
            : emi.isDueToday
                ? AppColors.partiallyPaidLight
                : AppColors.infoLight;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: (isDark ? AppColors.darkSurface : AppColors.background),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.account_balance_outlined,
                      size: 22,
                      color: isDark ? AppColors.secondaryLight : AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          emi.emiName,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (emi.financeCompany != null && emi.financeCompany!.isNotEmpty)
                          Text(
                            emi.financeCompany!,
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      emi.displayDueStatus.toUpperCase(),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: statusColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Progress bar
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: emi.progress,
                  minHeight: 6,
                  backgroundColor: isDark ? AppColors.darkSurface : AppColors.divider,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    emi.isCompleted ? AppColors.success : AppColors.secondary,
                  ),
                ),
              ),
              const SizedBox(height: 8),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${emi.paidInstallments}/${emi.totalInstallments} paid • ${emi.frequency}',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    '${Formatters.formatCurrency(emi.emiAmount)} / inst.',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: isDark ? AppColors.darkTextPrimary : AppColors.primary,
                    ),
                  ),
                ],
              ),
              if (!emi.isCompleted) ...[
                const SizedBox(height: 4),
                Text(
                  'Next Due: ${Formatters.formatDate(emi.nextDueDate)}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: emi.isOverdue ? AppColors.unpaid : AppColors.textMuted,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
