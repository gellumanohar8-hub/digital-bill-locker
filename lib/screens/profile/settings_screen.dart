import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/bill_provider.dart';
import '../../providers/emi_provider.dart';
import '../../providers/theme_provider.dart';
import '../../services/notification_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_constants.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _remindersEnabled = true;
  int _reminderDays = 1;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final user = Provider.of<AuthProvider>(context, listen: false).currentUser;
    if (user != null) {
      final prefs = await NotificationService().getPreferences(user.id);
      if (mounted) {
        setState(() {
          _remindersEnabled = prefs['reminders_enabled'] as bool? ?? true;
          _reminderDays = prefs['default_reminder_days'] as int? ?? 1;
          _loading = false;
        });
      }
    } else if (mounted) {
      setState(() => _loading = false);
    }
  }

  Future<void> _saveNotificationPrefs(bool enabled, int days) async {
    setState(() {
      _remindersEnabled = enabled;
      _reminderDays = days;
    });

    final user = Provider.of<AuthProvider>(context, listen: false).currentUser;
    final billProvider = Provider.of<BillProvider>(context, listen: false);
    final emiProvider = Provider.of<EmiProvider>(context, listen: false);

    billProvider.updateReminderSettings(enabled: enabled, daysBefore: days);
    emiProvider.updateReminderSettings(enabled: enabled, daysBefore: days);

    if (user != null) {
      await NotificationService().savePreferences(
        userId: user.id,
        remindersEnabled: enabled,
        defaultReminderDays: days,
      );
      if (!enabled) {
        await NotificationService().cancelAllReminders();
      }
    }
  }

  void _showPrivacyPolicy() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Privacy Policy'),
        content: const SingleChildScrollView(
          child: Text(
            'Digital Bill Locker stores your account profile, bills, EMI records, and uploaded documents securely in private user-isolated storage.\n\n'
            '• Only you can access your records and documents.\n'
            '• Bill photographs and PDFs are stored privately and accessed through time-limited signed links.\n'
            '• Logging out does not delete your stored cloud data.\n'
            '• Local reminders are scheduled on your device and depend on device availability.',
            style: TextStyle(fontSize: 13, height: 1.5),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text('Appearance', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Card(
                  child: Column(
                    children: [
                      RadioListTile<ThemeMode>(
                        title: const Text('System Default'),
                        value: ThemeMode.system,
                        groupValue: themeProvider.themeMode,
                        onChanged: (m) {
                          if (m != null) themeProvider.setThemeMode(m);
                        },
                      ),
                      const Divider(height: 1),
                      RadioListTile<ThemeMode>(
                        title: const Text('Light Mode'),
                        value: ThemeMode.light,
                        groupValue: themeProvider.themeMode,
                        onChanged: (m) {
                          if (m != null) themeProvider.setThemeMode(m);
                        },
                      ),
                      const Divider(height: 1),
                      RadioListTile<ThemeMode>(
                        title: const Text('Dark Mode'),
                        value: ThemeMode.dark,
                        groupValue: themeProvider.themeMode,
                        onChanged: (m) {
                          if (m != null) themeProvider.setThemeMode(m);
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                const Text('Payment Reminders', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Card(
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: const Text('Enable Due Date Reminders'),
                        subtitle: const Text('Local device notifications for bills & EMIs'),
                        value: _remindersEnabled,
                        activeColor: AppColors.secondary,
                        onChanged: (val) => _saveNotificationPrefs(val, _reminderDays),
                      ),
                      if (_remindersEnabled) ...[
                        const Divider(height: 1),
                        ListTile(
                          title: const Text('Remind Me'),
                          trailing: DropdownButton<int>(
                            value: _reminderDays,
                            underline: const SizedBox.shrink(),
                            items: AppConstants.reminderDayOptions.map((d) {
                              final label = d == 0
                                  ? 'On due date'
                                  : '$d day${d == 1 ? '' : 's'} before';
                              return DropdownMenuItem<int>(value: d, child: Text(label));
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) _saveNotificationPrefs(_remindersEnabled, val);
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                const Text('Legal & Privacy', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.privacy_tip_outlined),
                    title: const Text('Privacy Policy'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: _showPrivacyPolicy,
                  ),
                ),
              ],
            ),
    );
  }
}
