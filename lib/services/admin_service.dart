import 'supabase_service.dart';

/// Administrator Module (report, 5.2): developed directly from the
/// database, allowing user management and aggregate platform statistics.
class AdminService {
  final _client = SupabaseService.client;

  /// UC-AD-01: Manage Users - lists registered students and supervisors
  /// with their roles.
  Future<List<Map<String, dynamic>>> listUsers() async {
    final roles = await _client.from('user_roles').select();
    return List<Map<String, dynamic>>.from(roles);
  }

  Future<void> deactivateUser(String userId) async {
    // In a real deployment this would call a Supabase Edge Function using
    // the service role key, since client-side code cannot disable an
    // auth.users row directly. Left as a stub matching the report's scope.
    throw UnimplementedError(
        'Deactivation requires a server-side Edge Function with the service role key.');
  }

  /// UC-AD-02: Monitor Platform Statistics - aggregate counts.
  Future<Map<String, int>> getPlatformStatistics() async {
    final students = await _client.from('students').select('id');
    final supervisors = await _client.from('supervisors').select('id');
    final opportunities = await _client.from('opportunities').select('id');
    final applications = await _client.from('applications').select('id');

    return {
      'students': (students as List).length,
      'supervisors': (supervisors as List).length,
      'opportunities': (opportunities as List).length,
      'applications': (applications as List).length,
    };
  }
}
