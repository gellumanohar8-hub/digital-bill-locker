import 'package:flutter/material.dart';
import '../models/bill_model.dart';
import '../models/emi_model.dart';
import '../screens/splash/splash_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/auth/forgot_password_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/bills/all_bills_screen.dart';
import '../screens/bills/add_bill_screen.dart';
import '../screens/bills/bill_details_screen.dart';
import '../screens/bills/edit_bill_screen.dart';
import '../screens/emis/all_emis_screen.dart';
import '../screens/emis/add_emi_screen.dart';
import '../screens/emis/emi_details_screen.dart';
import '../screens/emis/edit_emi_screen.dart';
import '../screens/categories/categories_screen.dart';
import '../screens/categories/add_category_screen.dart';
import '../screens/calendar/calendar_screen.dart';
import '../screens/notifications/notifications_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/profile/settings_screen.dart';

class AppRoutes {
  static const String splash = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String home = '/home';
  static const String allBills = '/bills';
  static const String addBill = '/add-bill';
  static const String billDetails = '/bill-details';
  static const String editBill = '/edit-bill';
  static const String allEmis = '/emis';
  static const String addEmi = '/add-emi';
  static const String emiDetails = '/emi-details';
  static const String editEmi = '/edit-emi';
  static const String categories = '/categories';
  static const String addCategory = '/add-category';
  static const String calendar = '/calendar';
  static const String notifications = '/notifications';
  static const String profile = '/profile';
  static const String settings = '/settings';

  static Route<dynamic> onGenerateRoute(RouteSettings routeSettings) {
    switch (routeSettings.name) {
      case splash:
        return MaterialPageRoute(builder: (_) => const SplashScreen());
      case login:
        return MaterialPageRoute(builder: (_) => const LoginScreen());
      case register:
        return MaterialPageRoute(builder: (_) => const RegisterScreen());
      case forgotPassword:
        return MaterialPageRoute(builder: (_) => const ForgotPasswordScreen());
      case home:
        return MaterialPageRoute(builder: (_) => const HomeScreen());
      case allBills:
        return MaterialPageRoute(builder: (_) => const AllBillsScreen());
      case addBill:
        return MaterialPageRoute(builder: (_) => const AddBillScreen());
      case billDetails:
        final bill = routeSettings.arguments as BillModel;
        return MaterialPageRoute(builder: (_) => BillDetailsScreen(bill: bill));
      case editBill:
        final bill = routeSettings.arguments as BillModel;
        return MaterialPageRoute(builder: (_) => EditBillScreen(bill: bill));
      case allEmis:
        return MaterialPageRoute(builder: (_) => const AllEmisScreen());
      case addEmi:
        return MaterialPageRoute(builder: (_) => const AddEmiScreen());
      case emiDetails:
        final emi = routeSettings.arguments as EmiModel;
        return MaterialPageRoute(builder: (_) => EmiDetailsScreen(emi: emi));
      case editEmi:
        final emi = routeSettings.arguments as EmiModel;
        return MaterialPageRoute(builder: (_) => EditEmiScreen(emi: emi));
      case categories:
        return MaterialPageRoute(builder: (_) => const CategoriesScreen());
      case addCategory:
        return MaterialPageRoute(builder: (_) => const AddCategoryScreen());
      case calendar:
        return MaterialPageRoute(builder: (_) => const CalendarScreen());
      case notifications:
        return MaterialPageRoute(builder: (_) => const NotificationsScreen());
      case profile:
        return MaterialPageRoute(builder: (_) => const ProfileScreen());
      case settings:
        return MaterialPageRoute(builder: (_) => const SettingsScreen());
      default:
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            body: Center(child: Text('No route defined for ${routeSettings.name}')),
          ),
        );
    }
  }
}
