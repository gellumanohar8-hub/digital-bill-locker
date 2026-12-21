import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/bill_provider.dart';
import '../../providers/category_provider.dart';
import '../../providers/emi_provider.dart';
import '../../routes/app_routes.dart';
import '../../services/notification_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/formatters.dart';
import '../../widgets/bill_card.dart';
import '../../widgets/emi_card.dart';
import '../../widgets/empty_state_widget.dart';
import '../bills/all_bills_screen.dart';
import '../calendar/calendar_screen.dart';
import '../emis/all_emis_screen.dart';
import '../profile/profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadDashboardData();
    });
  }

  Future<void> _loadDashboardData() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final billProvider = Provider.of<BillProvider>(context, listen: false);
    final categoryProvider = Provider.of<CategoryProvider>(context, listen: false);
    final emiProvider = Provider.of<EmiProvider>(context, listen: false);

    if (authProvider.currentUser != null) {
      final prefs = await NotificationService().getPreferences(authProvider.currentUser!.id);
      final enabled = prefs['reminders_enabled'] as bool? ?? true;
      final days = prefs['default_reminder_days'] as int? ?? 1;
      billProvider.updateReminderSettings(enabled: enabled, daysBefore: days);
      emiProvider.updateReminderSettings(enabled: enabled, daysBefore: days);
    }

    await Future.wait([
      billProvider.fetchBills(),
      categoryProvider.fetchCategories(),
      emiProvider.fetchEmis(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _DashboardTab(
        onRefresh: _loadDashboardData,
        onSwitchTab: (idx) => setState(() => _currentIndex = idx),
      ),
      const AllBillsScreen(),
      const AllEmisScreen(),
      const CalendarScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded),
            label: 'Bills',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_outlined),
            selectedIcon: Icon(Icons.account_balance_rounded),
            label: 'EMIs',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month_rounded),
            label: 'Calendar',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class _DashboardTab extends StatelessWidget {
  final Future<void> Function() onRefresh;
  final ValueChanged<int> onSwitchTab;

  const _DashboardTab({
    required this.onRefresh,
    required this.onSwitchTab,
  });

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final billProvider = context.watch<BillProvider>();
    final emiProvider = context.watch<EmiProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final userName = authProvider.currentUser?.fullName ?? 'User';
    final overdueBills = billProvider.overdueBills;
    final upcomingBills = billProvider.upcomingDueBills;
    final overdueEmis = emiProvider.overdueEmis;
    final activeEmis = emiProvider.activeEmis;
    final alertCount = overdueBills.length + overdueEmis.length;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Digital Bill Locker',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textMuted),
            ),
            Text(
              'Hello, $userName',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Badge(
              isLabelVisible: alertCount > 0,
              label: Text('$alertCount'),
              child: const Icon(Icons.notifications_outlined),
            ),
            tooltip: 'Reminders',
            onPressed: () => Navigator.pushNamed(context, AppRoutes.notifications),
          ),
          IconButton(
            icon: const Icon(Icons.category_outlined),
            tooltip: 'Categories',
            onPressed: () => Navigator.pushNamed(context, AppRoutes.categories),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: onRefresh,
        color: AppColors.secondary,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Clean Financial Summary Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'OVERVIEW',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                              color: AppColors.textMuted,
                            ),
                          ),
                          Text(
                            '${billProvider.totalBillCount} Bills • ${emiProvider.totalEmiCount} EMIs',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        Formatters.formatCurrency(billProvider.totalBillAmount),
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: isDark ? AppColors.darkTextPrimary : AppColors.primary,
                        ),
                      ),
                      const Text(
                        'Total Bill Amount',
                        style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                      const Divider(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: _summaryMetric(
                              'Paid',
                              Formatters.formatCurrency(billProvider.totalPaidAmount),
                              AppColors.success,
                            ),
                          ),
                          Expanded(
                            child: _summaryMetric(
                              'Outstanding',
                              Formatters.formatCurrency(billProvider.totalOutstandingAmount),
                              AppColors.unpaid,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _summaryMetric(
                              'Upcoming Due',
                              '${upcomingBills.length + emiProvider.upcomingEmis.length}',
                              AppColors.secondary,
                            ),
                          ),
                          Expanded(
                            child: _summaryMetric(
                              'Overdue',
                              '${overdueBills.length + overdueEmis.length}',
                              AppColors.unpaid,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Quick Action Buttons
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.pushNamed(context, AppRoutes.addBill),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        elevation: 0,
                      ),
                      icon: const Icon(Icons.add_rounded, size: 20),
                      label: const Text('Add Bill', style: TextStyle(fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.pushNamed(context, AppRoutes.addEmi),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.secondary,
                        side: const BorderSide(color: AppColors.secondary),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      icon: const Icon(Icons.account_balance_outlined, size: 18),
                      label: const Text('Add EMI', style: TextStyle(fontWeight: FontWeight.w600)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),

              // Section 1: Overdue Payments
              if (overdueBills.isNotEmpty || overdueEmis.isNotEmpty) ...[
                _sectionHeader('Overdue Payments', onSeeAll: () {
                  Navigator.pushNamed(context, AppRoutes.notifications);
                }),
                const SizedBox(height: 8),
                ...overdueBills.take(3).map((b) => BillCard(
                      bill: b,
                      onTap: () => Navigator.pushNamed(context, AppRoutes.billDetails, arguments: b),
                    )),
                ...overdueEmis.take(2).map((e) => EmiCard(
                      emi: e,
                      onTap: () => Navigator.pushNamed(context, AppRoutes.emiDetails, arguments: e),
                    )),
                const SizedBox(height: 16),
              ],

              // Section 2: Upcoming Due Dates
              _sectionHeader('Upcoming Due Dates', onSeeAll: () => onSwitchTab(3)),
              const SizedBox(height: 8),
              if (upcomingBills.isEmpty && emiProvider.upcomingEmis.isEmpty)
                _emptyInlineCard('No upcoming due dates scheduled')
              else ...[
                ...upcomingBills.take(3).map((b) => BillCard(
                      bill: b,
                      onTap: () => Navigator.pushNamed(context, AppRoutes.billDetails, arguments: b),
                    )),
                ...emiProvider.upcomingEmis.take(2).map((e) => EmiCard(
                      emi: e,
                      onTap: () => Navigator.pushNamed(context, AppRoutes.emiDetails, arguments: e),
                    )),
              ],
              const SizedBox(height: 16),

              // Section 3: Active EMIs
              _sectionHeader('Active EMIs', onSeeAll: () => onSwitchTab(2)),
              const SizedBox(height: 8),
              if (activeEmis.isEmpty)
                _emptyInlineCard('No active EMIs added yet')
              else
                ...activeEmis.take(3).map((e) => EmiCard(
                      emi: e,
                      onTap: () => Navigator.pushNamed(context, AppRoutes.emiDetails, arguments: e),
                    )),
              const SizedBox(height: 16),

              // Section 4: Recent Bills
              _sectionHeader('Recent Bills', onSeeAll: () => onSwitchTab(1)),
              const SizedBox(height: 8),
              if (billProvider.isLoading)
                const Center(
                  child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()),
                )
              else if (billProvider.recentBills.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: EmptyStateWidget(
                      icon: Icons.receipt_long_outlined,
                      title: 'No Bills Stored Yet',
                      description: 'Add your first bill with or without a paper photo.',
                      actionButtonText: 'Add First Bill',
                      onActionPressed: () => Navigator.pushNamed(context, AppRoutes.addBill),
                    ),
                  ),
                )
              else
                ...billProvider.recentBills.map((bill) => BillCard(
                      bill: bill,
                      onTap: () => Navigator.pushNamed(context, AppRoutes.billDetails, arguments: bill),
                    )),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summaryMetric(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: color),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _sectionHeader(String title, {VoidCallback? onSeeAll}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        if (onSeeAll != null)
          TextButton(
            onPressed: onSeeAll,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(
              'See All',
              style: TextStyle(color: AppColors.secondary, fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
      ],
    );
  }

  Widget _emptyInlineCard(String text) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        child: Row(
          children: [
            const Icon(Icons.info_outline_rounded, size: 18, color: AppColors.textMuted),
            const SizedBox(width: 10),
            Text(text, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}
