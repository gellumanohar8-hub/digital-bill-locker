import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/bill_model.dart';
import '../../models/emi_model.dart';
import '../../providers/bill_provider.dart';
import '../../providers/emi_provider.dart';
import '../../routes/app_routes.dart';
import '../../utils/app_colors.dart';
import '../../utils/formatters.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _focusedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _selectedDay = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final billProvider = context.watch<BillProvider>();
    final emiProvider = context.watch<EmiProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final dueBills = billProvider.allRawBills.where((b) => b.dueDate != null).toList();
    final activeEmis = emiProvider.activeEmis;

    final selectedBills = dueBills.where((b) => _isSameDay(b.dueDate!, _selectedDay)).toList();
    final selectedEmis = activeEmis.where((e) => _isSameDay(e.nextDueDate, _selectedDay)).toList();

    final daysInMonth = DateUtils.getDaysInMonth(_focusedMonth.year, _focusedMonth.month);
    final firstWeekday = DateTime(_focusedMonth.year, _focusedMonth.month, 1).weekday; // 1=Mon .. 7=Sun
    final leadingEmpty = firstWeekday - 1;

    return Scaffold(
      appBar: AppBar(title: const Text('Payment Calendar')),
      body: Column(
        children: [
          // Month Header
          Container(
            color: isDark ? AppColors.darkSurface : Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left_rounded),
                  onPressed: () {
                    setState(() {
                      _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month - 1);
                    });
                  },
                ),
                Text(
                  DateFormat('MMMM yyyy').format(_focusedMonth),
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right_rounded),
                  onPressed: () {
                    setState(() {
                      _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month + 1);
                    });
                  },
                ),
              ],
            ),
          ),

          // Weekday Labels
          Container(
            color: isDark ? AppColors.darkSurface : Colors.white,
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
                  .map((d) => Expanded(
                        child: Center(
                          child: Text(
                            d,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                      ))
                  .toList(),
            ),
          ),

          // Calendar Grid
          Container(
            color: isDark ? AppColors.darkSurface : Colors.white,
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                childAspectRatio: 1.05,
              ),
              itemCount: leadingEmpty + daysInMonth,
              itemBuilder: (context, index) {
                if (index < leadingEmpty) return const SizedBox.shrink();
                final dayNum = index - leadingEmpty + 1;
                final dayDate = DateTime(_focusedMonth.year, _focusedMonth.month, dayNum);
                final isSelected = _isSameDay(dayDate, _selectedDay);
                final isToday = _isSameDay(dayDate, DateTime.now());

                final dayBills = dueBills.where((b) => _isSameDay(b.dueDate!, dayDate)).toList();
                final dayEmis = activeEmis.where((e) => _isSameDay(e.nextDueDate, dayDate)).toList();
                final hasOverdue = dayBills.any((b) => b.isOverdue) || dayEmis.any((e) => e.isOverdue);
                final hasItems = dayBills.isNotEmpty || dayEmis.isNotEmpty;

                return InkWell(
                  onTap: () => setState(() => _selectedDay = dayDate),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    margin: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primary
                          : isToday
                              ? AppColors.secondary.withValues(alpha: 0.12)
                              : null,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '$dayNum',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: isSelected || isToday ? FontWeight.w700 : FontWeight.w500,
                            color: isSelected ? Colors.white : null,
                          ),
                        ),
                        if (hasItems) ...[
                          const SizedBox(height: 3),
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isSelected
                                  ? Colors.white
                                  : hasOverdue
                                      ? AppColors.unpaid
                                      : AppColors.secondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // Selected Day Events
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Due on ${Formatters.formatDate(_selectedDay)}',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                if (selectedBills.isEmpty && selectedEmis.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Column(
                        children: [
                          Icon(Icons.event_available_outlined, size: 36, color: AppColors.textMuted),
                          SizedBox(height: 8),
                          Text(
                            'No bills or EMIs due on this date',
                            style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                  )
                else ...[
                  ...selectedBills.map((b) => _buildBillTile(context, b)),
                  ...selectedEmis.map((e) => _buildEmiTile(context, e)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBillTile(BuildContext context, BillModel bill) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(
          Icons.receipt_long_outlined,
          color: bill.isOverdue ? AppColors.unpaid : AppColors.primary,
        ),
        title: Text(bill.billName, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text('Bill • ${bill.paymentStatus.value}'),
        trailing: Text(
          Formatters.formatCurrency(bill.remainingAmount > 0 ? bill.remainingAmount : bill.totalAmount),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        onTap: () => Navigator.pushNamed(context, AppRoutes.billDetails, arguments: bill),
      ),
    );
  }

  Widget _buildEmiTile(BuildContext context, EmiModel emi) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(
          Icons.account_balance_outlined,
          color: emi.isOverdue ? AppColors.unpaid : AppColors.secondary,
        ),
        title: Text(emi.emiName, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text('EMI • Installment ${emi.paidInstallments + 1}/${emi.totalInstallments}'),
        trailing: Text(
          Formatters.formatCurrency(emi.emiAmount),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        onTap: () => Navigator.pushNamed(context, AppRoutes.emiDetails, arguments: emi),
      ),
    );
  }
}
