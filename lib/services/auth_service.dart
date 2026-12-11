import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_service.dart';

/// Implements the Authentication and Role Gate module (report, 5.2):
/// registration creates and stores a role in user_roles with a unique
/// constraint ensuring one role per account; login is role-matched, so a
/// student account cannot sign in via the administrator portal (TC-01).
class AuthService {
  final _client = SupabaseService.client;

  Future<void> registerWithRole({
    required String email,
    required String password,
    required String role, // 'student' | 'supervisor' | 'admin'
  }) async {
    final response = await _client.auth.signUp(email: email, password: password);
    final user = response.user;
    if (user == null) {
      throw Exception('Registration failed: no user returned.');
    }
    await _client.from('user_roles').insert({
      'user_id': user.id,
      'role': role,
    });
  }

  /// Signs in and verifies the account's stored role matches the portal
  /// the user signed in through, rejecting the sign-in otherwise (FR-16).
  Future<void> signInWithRoleCheck({
    required String email,
    required String password,
    required String expectedRole,
  }) async {
    final response =
        await _client.auth.signInWithPassword(email: email, password: password);
    final user = response.user;
    if (user == null) throw Exception('Sign-in failed.');

    final roleRow = await _client
        .from('user_roles')
        .select('role')
        .eq('user_id', user.id)
        .single();

    final actualRole = roleRow['role'] as String;
    if (actualRole != expectedRole) {
      await _client.auth.signOut();
      throw Exception(
          'This account is registered as "$actualRole", not "$expectedRole". '
          'Please sign in through the correct portal.');
    }
  }

  Future<void> signOut() => _client.auth.signOut();

  User? get currentUser => _client.auth.currentUser;

  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;
}
