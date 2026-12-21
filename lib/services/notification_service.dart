import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../config/supabase_config.dart';
import '../models/bill_model.dart';
import '../models/emi_model.dart';

class NotificationRecord {
  final String id;
  final String relatedType;
  final String relatedId;
  final String title;
  final DateTime scheduledAt;

  NotificationRecord({
    required this.id,
    required this.relatedType,
    required this.relatedId,
    required this.title,
    required this.scheduledAt,
  });

  factory NotificationRecord.fromJson(Map<String, dynamic> json) {
    return NotificationRecord(
      id: json['id'] as String,
      relatedType: json['related_type'] as String,
      relatedId: json['related_id'] as String,
      title: json['notification_title'] as String,
      scheduledAt: DateTime.parse(json['scheduled_at'] as String),
    );
  }
}

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  final SupabaseClient _client = SupabaseConfig.client;
  bool _initialized = false;

  static const String _channelId = 'digital_bill_locker_reminders';
  static const String _channelName = 'Payment & EMI Reminders';
  static const String _channelDesc = 'Reminders for upcoming bill due dates and EMI installments';

  Future<void> initialize() async {
    if (_initialized || kIsWeb) {
      _initialized = true;
      return;
    }

    tz.initializeTimeZones();

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
    );

    await _plugin.initialize(initSettings);

    // Request Android 13+ notification permission
    final androidPlugin =
        _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.requestNotificationsPermission();

    _initialized = true;
  }

  int _notificationIdFor(String prefix, String uuid) {
    return ('$prefix:$uuid'.hashCode & 0x7FFFFFFF);
  }

  Future<Map<String, dynamic>> getPreferences(String userId) async {
    try {
      final data = await _client
          .from('notifications_preferences')
          .select()
          .eq('user_id', userId)
          .maybeSingle();

      if (data != null) return data;
    } catch (_) {}
    return {
      'reminders_enabled': true,
      'default_reminder_days': 1,
    };
  }

  Future<void> savePreferences({
    required String userId,
    required bool remindersEnabled,
    required int defaultReminderDays,
  }) async {
    await _client.from('notifications_preferences').upsert({
      'user_id': userId,
      'reminders_enabled': remindersEnabled,
      'default_reminder_days': defaultReminderDays,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'user_id');
  }

  Future<List<NotificationRecord>> getNotificationHistory(String userId) async {
    try {
      final response = await _client
          .from('notification_records')
          .select()
          .eq('user_id', userId)
          .order('scheduled_at', ascending: false)
          .limit(50);

      return (response as List)
          .map((e) => NotificationRecord.fromJson(e))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> scheduleBillReminder({
    required BillModel bill,
    required int daysBefore,
    required bool remindersEnabled,
  }) async {
    final notifId = _notificationIdFor('bill', bill.id);
    await cancelReminder(notifId);

    if (!remindersEnabled || bill.dueDate == null || bill.paymentStatus == PaymentStatus.paid) {
      return;
    }

    final scheduledDate = DateTime(
      bill.dueDate!.year,
      bill.dueDate!.month,
      bill.dueDate!.day,
      9,
      0,
    ).subtract(Duration(days: daysBefore));

    if (scheduledDate.isBefore(DateTime.now())) return;

    final title = daysBefore == 0
        ? '${bill.billName} is due today'
        : '${bill.billName} due in $daysBefore day${daysBefore == 1 ? '' : 's'}';
    final body = 'Remaining amount: ₹${bill.remainingAmount.toStringAsFixed(2)}';

    await _scheduleLocal(id: notifId, title: title, body: body, scheduledDate: scheduledDate);
    await _logRecord(
      userId: bill.userId,
      relatedType: 'bill',
      relatedId: bill.id,
      title: title,
      scheduledAt: scheduledDate,
    );
  }

  Future<void> scheduleEmiReminder({
    required EmiModel emi,
    required int daysBefore,
    required bool remindersEnabled,
  }) async {
    final notifId = _notificationIdFor('emi', emi.id);
    await cancelReminder(notifId);

    if (!remindersEnabled || emi.isCompleted) {
      return;
    }

    final scheduledDate = DateTime(
      emi.nextDueDate.year,
      emi.nextDueDate.month,
      emi.nextDueDate.day,
      9,
      0,
    ).subtract(Duration(days: daysBefore));

    if (scheduledDate.isBefore(DateTime.now())) return;

    final title = daysBefore == 0
        ? '${emi.emiName} EMI is due today'
        : '${emi.emiName} EMI due in $daysBefore day${daysBefore == 1 ? '' : 's'}';
    final body = 'Installment amount: ₹${emi.emiAmount.toStringAsFixed(2)}';

    await _scheduleLocal(id: notifId, title: title, body: body, scheduledDate: scheduledDate);
    await _logRecord(
      userId: emi.userId,
      relatedType: 'emi',
      relatedId: emi.id,
      title: title,
      scheduledAt: scheduledDate,
    );
  }

  Future<void> cancelBillReminder(String billId) async {
    await cancelReminder(_notificationIdFor('bill', billId));
  }

  Future<void> cancelEmiReminder(String emiId) async {
    await cancelReminder(_notificationIdFor('emi', emiId));
  }

  Future<void> cancelReminder(int id) async {
    if (kIsWeb) return;
    try {
      await _plugin.cancel(id);
    } catch (_) {}
  }

  Future<void> cancelAllReminders() async {
    if (kIsWeb) return;
    try {
      await _plugin.cancelAll();
    } catch (_) {}
  }

  Future<void> _scheduleLocal({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
  }) async {
    if (kIsWeb) return;
    try {
      if (!_initialized) await initialize();

      final tzDate = tz.TZDateTime.from(scheduledDate, tz.local);
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDesc,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      );

      await _plugin.zonedSchedule(
        id,
        title,
        body,
        tzDate,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (_) {}
  }

  Future<void> _logRecord({
    required String userId,
    required String relatedType,
    required String relatedId,
    required String title,
    required DateTime scheduledAt,
  }) async {
    try {
      await _client.from('notification_records').insert({
        'user_id': userId,
        'related_type': relatedType,
        'related_id': relatedId,
        'notification_title': title,
        'scheduled_at': scheduledAt.toUtc().toIso8601String(),
      });
    } catch (_) {}
  }
}
