import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'app.dart';
import 'config/supabase_config.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await dotenv.load(fileName: '.env');
  } catch (_) {}

  try {
    await SupabaseConfig.initialize();
  } catch (e) {
    debugPrint('Supabase initialization notice: $e');
  }

  try {
    await NotificationService().initialize();
  } catch (e) {
    debugPrint('Notification initialization notice: $e');
  }

  runApp(const DigitalBillLockerApp());
}
