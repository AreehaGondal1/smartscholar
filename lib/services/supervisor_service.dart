import '../models/supervisor.dart';
import '../models/opportunity.dart';
import '../models/application.dart';
import 'supabase_service.dart';

/// Supervisor Module (report, 5.2): preferences, posting positions,
/// reviewing ranked applicants, shortlisting/accepting/rejecting.
class SupervisorService {
  final _client = SupabaseService.client;

  Future<Supervisor?> getMyProfile(String userId) async {
    final row = await _client
        .from('supervisors')
        .select()
        .eq('user_id', userId)
        .maybeSingle();
    if (row == null) return null;
    return Supervisor.fromJson(row);
  }

  /// UC-SV-01: Configure Supervision Profile.
  Future<void> upsertProfile(Supervisor supervisor) async {
    await _client.from('supervisors').upsert(supervisor.toJson());
  }

  Future<List<Supervisor>> listAcceptingSupervisors() async {
    final rows = await _client
        .from('supervisors')
        .select()
        .eq('accepting_students', true);
    return (rows as List).map((r) => Supervisor.fromJson(r)).toList();
  }

  /// UC-SV-02: Post Research Position.
  Future<void> postOpportunity(Opportunity opportunity) async {
    await _client.from('opportunities').insert(opportunity.toJson());
  }

  /// UC-SV-05: Manage Position Lifecycle (open/close).
  Future<void> setOpportunityOpen(String opportunityId, bool isOpen) async {
    await _client
        .from('opportunities')
        .update({'is_open': isOpen})
        .eq('id', opportunityId);
  }

  Future<List<Opportunity>> listMyOpportunities(String supervisorId) async {
    final rows = await _client
        .from('opportunities')
        .select()
        .eq('supervisor_id', supervisorId)
        .order('created_at', ascending: false);
    return (rows as List).map((r) => Opportunity.fromJson(r)).toList();
  }

  /// UC-SV-03: Review Ranked Applicants - ordered by match_pct descending.
  Future<List<Application>> listApplicantsFor(String opportunityId) async {
    final rows = await _client
        .from('applications')
        .select()
        .eq('opportunity_id', opportunityId)
        .order('match_pct', ascending: false);
    return (rows as List).map((r) => Application.fromJson(r)).toList();
  }

  /// UC-SV-04: Decide on Applicant (shortlist / accept / reject).
  /// On acceptance, increments current_students and ensures a chat room
  /// exists between the two parties, per the report's sequence diagram.
  Future<void> decideOnApplicant({
    required String applicationId,
    required String decision, // 'shortlisted' | 'accepted' | 'rejected'
    required String supervisorId,
    required String studentId,
  }) async {
    await _client
        .from('applications')
        .update({'status': decision})
        .eq('id', applicationId);

    if (decision == 'accepted') {
      final supervisor = await _client
          .from('supervisors')
          .select('current_students')
          .eq('id', supervisorId)
          .single();
      final current = (supervisor['current_students'] as int?) ?? 0;
      await _client
          .from('supervisors')
          .update({'current_students': current + 1})
          .eq('id', supervisorId);

      await _client.from('chat_rooms').upsert({
        'student_id': studentId,
        'supervisor_id': supervisorId,
      }, onConflict: 'student_id,supervisor_id');
    }

    await _client.from('notifications').insert({
      'user_id': studentId, // note: resolve to auth user_id in a real deployment
      'type': 'decision',
      'body': 'Your application status changed to "$decision".',
    });
  }
}
