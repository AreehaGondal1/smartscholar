import '../models/application.dart';
import 'supabase_service.dart';

/// Handles the student side of the application lifecycle:
/// UC-ST-05 Apply with Cover Letter, UC-ST-06 Track Application Status.
class ApplicationService {
  final _client = SupabaseService.client;

  /// Auto-generates a personalized cover-letter draft from the student's
  /// profile and the position, as described in the report (5.3): the same
  /// engineered representation drives this auxiliary feature. The student
  /// may edit the draft before submitting (UC-ST-05, step 3).
  String generateCoverLetterDraft({
    required String studentName,
    required String researchInterest,
    required List<String> skills,
    required String opportunityTitle,
    required String supervisorName,
  }) {
    final skillsList = skills.isEmpty ? 'relevant technical skills' : skills.join(', ');
    return 'Dear $supervisorName,\n\n'
        'I am writing to express my interest in the "$opportunityTitle" research '
        'position. My research interest centers on $researchInterest, and I bring '
        'experience in $skillsList that I believe aligns well with your research '
        'group\'s work.\n\n'
        'I would welcome the opportunity to discuss how my background could '
        'contribute to your research. Thank you for considering my application.\n\n'
        'Sincerely,\n$studentName';
  }

  /// UC-ST-05: submits an application with its computed match percentage.
  /// Duplicate prevention is enforced by the (student_id, opportunity_id)
  /// unique constraint in schema.sql.
  Future<void> submitApplication({
    required String studentId,
    required String opportunityId,
    required String coverLetter,
    required double matchPercent,
    required String supervisorUserId,
  }) async {
    await _client.from('applications').insert({
      'student_id': studentId,
      'opportunity_id': opportunityId,
      'cover_letter': coverLetter,
      'match_pct': matchPercent,
      'status': 'pending',
    });

    await _client.from('notifications').insert({
      'user_id': supervisorUserId,
      'type': 'application',
      'body': 'A new application was submitted for your position.',
    });
  }

  /// UC-ST-06: Track Application Status - realtime updates via Supabase.
  Future<List<Application>> listMyApplications(String studentId) async {
    final rows = await _client
        .from('applications')
        .select()
        .eq('student_id', studentId)
        .order('created_at', ascending: false);
    return (rows as List).map((r) => Application.fromJson(r)).toList();
  }

  /// Subscribes to realtime changes on this student's applications, so
  /// status updates (shortlisted/accepted/rejected) reflect within seconds,
  /// matching the report's non-functional reliability requirement.
  Stream<List<Map<String, dynamic>>> watchMyApplications(String studentId) {
    return _client
        .from('applications')
        .stream(primaryKey: ['id'])
        .eq('student_id', studentId)
        .order('created_at');
  }
}
