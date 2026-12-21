import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

enum AuthStatus { initial, authenticated, unauthenticated, loading }

class AuthProvider with ChangeNotifier {
  final AuthService _authService = AuthService();

  UserModel? _currentUser;
  AuthStatus _status = AuthStatus.initial;
  String? _errorMessage;

  UserModel? get currentUser => _currentUser;
  AuthStatus get status => _status;
  bool get isAuthenticated => _status == AuthStatus.authenticated && _currentUser != null;
  String? get errorMessage => _errorMessage;

  AuthProvider() {
    _initAuthListener();
  }

  void _initAuthListener() {
    _authService.authStateChanges.listen((data) async {
      final user = data.session?.user;
      if (user != null) {
        try {
          _currentUser = await _authService.getUserProfile(user.id);
          _status = AuthStatus.authenticated;
        } catch (_) {
          _status = AuthStatus.unauthenticated;
        }
      } else {
        _currentUser = null;
        _status = AuthStatus.unauthenticated;
      }
      notifyListeners();
    });
  }

  Future<void> checkSession() async {
    final current = _authService.currentAuthUser;
    if (current != null) {
      try {
        _currentUser = await _authService.getUserProfile(current.id);
        _status = AuthStatus.authenticated;
      } catch (e) {
        _status = AuthStatus.unauthenticated;
      }
    } else {
      _status = AuthStatus.unauthenticated;
    }
    notifyListeners();
  }

  Future<bool> login(String email, String password) async {
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      _currentUser = await _authService.login(email: email, password: password);
      _status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } catch (e) {
      _status = AuthStatus.unauthenticated;
      _errorMessage = _cleanAuthErrorMessage(e);
      notifyListeners();
      return false;
    }
  }

  Future<bool> register(String fullName, String email, String password) async {
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      _currentUser = await _authService.register(
        fullName: fullName,
        email: email,
        password: password,
      );
      _status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } catch (e) {
      _status = AuthStatus.unauthenticated;
      _errorMessage = _cleanAuthErrorMessage(e);
      notifyListeners();
      return false;
    }
  }

  String _cleanAuthErrorMessage(dynamic error) {
    final str = error.toString();
    if (str.contains('User already exists') ||
        str.contains('user_already_exists') ||
        str.contains('already registered')) {
      return 'An account with this email already exists. Please login instead.';
    }
    if (str.contains('over_email_send_rate_limit') || str.contains('email rate limit')) {
      return 'Supabase email limit reached. In Supabase Dashboard -> Authentication -> Providers -> Email, please turn OFF "Confirm email".';
    }
    if (str.contains('Invalid login credentials') || str.contains('invalid_credentials')) {
      return 'Invalid email or password. Please verify your details.';
    }
    if (str.contains('Email not confirmed') || str.contains('email_not_confirmed')) {
      return 'Email is not confirmed yet. Turn OFF "Confirm email" in Supabase Auth settings to log in immediately.';
    }
    if (str.contains('email_address_invalid')) {
      return 'Please enter a real, valid email address to receive a reset link.';
    }
    return str.replaceAll('Exception: ', '').replaceAll('AuthApiException(message: ', '').replaceAll(')', '');
  }

  Future<bool> updateProfile(String fullName) async {
    try {
      await _authService.updateProfile(fullName: fullName);
      if (_currentUser != null) {
        _currentUser = _currentUser!.copyWith(fullName: fullName);
        notifyListeners();
      }
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> sendPasswordReset(String email) async {
    try {
      await _authService.sendPasswordReset(email);
      return true;
    } catch (e) {
      _errorMessage = _cleanAuthErrorMessage(e);
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    await _authService.logout();
    _currentUser = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
