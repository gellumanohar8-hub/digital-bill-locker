import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/bill_provider.dart';
import '../../providers/emi_provider.dart';
import '../../routes/app_routes.dart';
import '../../services/notification_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/formatters.dart';
import '../../widgets/empty_state_widget.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<NotificationRecord> _history = [];
  bool _loadingHistory = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final user = Provider.of<AuthProvider>(context, listen: false).currentUser;
    if (user == null) {
      if (mounted) setState(() => _loadingHistory = false);
      return;
    }
    final items = await NotificationService().getNotificationHistory(user.id);
    if (mounted) {
      setState(() {
        _history = items;
        _loadingHistory = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final billProvider = context.watch<BillProvider>();
    final emiProvider = context.watch<EmiProvider>();

    final overdueBills = billProvider.overdueBills;
    final upcomingBills = billProvider.upcomingDueBills;
    final overdueEmis = emiProvider.overdueEmis;
    final upcomingEmis = emiProvider.upcomingEmis;

    final hasAlerts = overdueBills.isNotEmpty ||
        upcomingBills.isNotEmpty ||
        overdueEmis.isNotEmpty ||
        upcomingEmis.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reminders & Alerts'),
        actions: [
          IconButton(
            icon: const Icon(Icons.tune_rounded),
            tooltip: 'Reminder Settings',
            onPressed: () => Navigator.pushNamed(context, AppRoutes.settings),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadHistory,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (!hasAlerts && !_loadingHistory && _history.isEmpty)
              const SizedBox(
                height: 360,
                child: EmptyStateWidget(
                  icon: Icons.notifications_none_rounded,
                  title: 'No Upcoming Reminders',
                  description: 'Bills with due dates and active EMIs will appear here automatically.',
                ),
              ),

            if (overdueBills.isNotEmpty || overdueEmis.isNotEmpty) ...[
              const Text(
                'Overdue Payments',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.unpaid),
              ),
              const SizedBox(height: 8),
              ...overdueBills.map((b) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const Icon(Icons.warning_amber_rounded, color: AppColors.unpaid),
                      title: Text(b.billName, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('Overdue since ${Formatters.formatDate(b.dueDate!)}'),
                      trailing: Text(
                        Formatters.formatCurrency(b.remainingAmount),
                        style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.unpaid),
                      ),
                      onTap: () => Navigator.pushNamed(context, AppRoutes.billDetails, arguments: b),
                    ),
                  )),
              ...overdueEmis.map((e) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const Icon(Icons.warning_amber_rounded, color: AppColors.unpaid),
                      title: Text('${e.emiName} EMI', style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('Overdue since ${Formatters.formatDate(e.nextDueDate)}'),
                      trailing: Text(
                        Formatters.formatCurrency(e.emiAmount),
                        style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.unpaid),
                      ),
                      onTap: () => Navigator.pushNamed(context, AppRoutes.emiDetails, arguments: e),
                    ),
                  )),
              const SizedBox(height: 16),
            ],

            if (upcomingBills.isNotEmpty || upcomingEmis.isNotEmpty) ...[
              const Text(
                'Upcoming Due Dates',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              ...upcomingBills.map((b) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const Icon(Icons.event_note_outlined, color: AppColors.secondary),
                      title: Text(b.billName, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('Due ${Formatters.formatDate(b.dueDate!)}'),
                      trailing: Text(
                        Formatters.formatCurrency(b.remainingAmount),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      onTap: () => Navigator.pushNamed(context, AppRoutes.billDetails, arguments: b),
                    ),
                  )),
              ...upcomingEmis.map((e) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const Icon(Icons.account_balance_outlined, color: AppColors.secondary),
                      title: Text('${e.emiName} EMI', style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('Due ${Formatters.formatDate(e.nextDueDate)}'),
                      trailing: Text(
                        Formatters.formatCurrency(e.emiAmount),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      onTap: () => Navigator.pushNamed(context, AppRoutes.emiDetails, arguments: e),
                    ),
                  )),
              const SizedBox(height: 16),
            ],

            if (_history.isNotEmpty) ...[
              const Text(
                'Scheduled Reminder Log',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              ..._history.map((r) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: Icon(
                        r.relatedType == 'emi' ? Icons.account_balance_outlined : Icons.receipt_long_outlined,
                        color: AppColors.textSecondary,
                      ),
                      title: Text(r.title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      subtitle: Text(
                        'Scheduled for ${Formatters.formatDateTime(r.scheduledAt)}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  )),
            ],
          ],
        ),
      ),
    );
  }
}
