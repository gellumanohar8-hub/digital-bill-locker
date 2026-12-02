import 'package:flutter/material.dart';
import '../models/bill_model.dart';
import '../utils/app_colors.dart';

class PaymentStatusBadge extends StatelessWidget {
  final PaymentStatus status;
  final bool compact;

  const PaymentStatusBadge({
    super.key,
    required this.status,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color textColor;
    IconData icon;

    switch (status) {
      case PaymentStatus.paid:
        bg = AppColors.successLight;
        textColor = AppColors.success;
        icon = Icons.check_circle_rounded;
        break;
      case PaymentStatus.partiallyPaid:
        bg = AppColors.partiallyPaidLight;
        textColor = AppColors.partiallyPaid;
        icon = Icons.timelapse_rounded;
        break;
      case PaymentStatus.unpaid:
        bg = AppColors.unpaidLight;
        textColor = AppColors.unpaid;
        icon = Icons.error_outline_rounded;
        break;
    }

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 12,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compact ? 12 : 14, color: textColor),
          const SizedBox(width: 4),
          Text(
            status.value,
            style: TextStyle(
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w700,
              color: textColor,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}
