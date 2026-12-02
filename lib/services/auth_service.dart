import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';
import '../models/user_model.dart';

class AuthService {
  final SupabaseClient _client = SupabaseConfig.client;

  User? get currentAuthUser => _client.auth.currentUser;
  bool get isAuthenticated => _client.auth.currentUser != null;

  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  Future<UserModel> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final cleanName = fullName.trim();

    final response = await _client.auth.signUp(
      email: cleanEmail,
      password: password,
      data: {'full_name': cleanName},
    );

    final user = response.user;
    if (user == null) {
      throw Exception('Registration failed. Please try again.');
    }

    // Supabase returns a user with empty identities if the email is already registered
    if (user.identities != null && user.identities!.isEmpty) {
      throw Exception('User already exists with this email. Please login instead.');
    }

    // If email confirmation is enabled on Supabase, session will be null
    if (response.session == null) {
      throw Exception(
        'Account created, but email confirmation is required. Please confirm your email or disable "Confirm email" in Supabase Auth settings.',
      );
    }

    // Upsert profile in profiles table
    try {
      await _client.from('profiles').upsert({
        'id': user.id,
        'full_name': cleanName,
        'email': cleanEmail,
        'created_at': DateTime.now().toUtc().toIso8601String(),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
    } catch (_) {
      // Profile creation handled by Postgres trigger as fallback
    }

    return UserModel(
      id: user.id,
      fullName: cleanName,
      email: cleanEmail,
    );
  }

  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    final response = await _client.auth.signInWithPassword(
      email: email.trim().toLowerCase(),
      password: password,
    );

    final user = response.user;
    if (user == null || response.session == null) {
      throw Exception('User authentication failed.');
    }

    return await getUserProfile(user.id);
  }

  Future<UserModel> getUserProfile(String userId) async {
    try {
      final data = await _client
          .from('profiles')
          .select()
          .eq('id', userId)
          .maybeSingle();

      if (data != null) {
        return UserModel.fromJson(data);
      }
    } catch (_) {}

    final authUser = _client.auth.currentUser;
    return UserModel(
      id: userId,
      fullName: authUser?.userMetadata?['full_name'] as String? ?? 'User',
      email: authUser?.email ?? '',
    );
  }

  Future<void> updateProfile({required String fullName}) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('User not logged in');

    await _client.from('profiles').update({
      'full_name': fullName.trim(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', user.id);

    await _client.auth.updateUser(
      UserAttributes(data: {'full_name': fullName.trim()}),
    );
  }

  Future<void> sendPasswordReset(String email) async {
    await _client.auth.resetPasswordForEmail(email.trim());
  }

  Future<void> logout() async {
    await _client.auth.signOut();
  }
}
