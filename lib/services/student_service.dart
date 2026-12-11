import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/student.dart';
import 'supabase_service.dart';

/// Student Module (report, 5.2): profile creation/update, document upload
/// to the 'cvs' storage bucket, and profile-strength recomputation.
class StudentService {
  final _client = SupabaseService.client;

  Future<Student?> getMyProfile(String userId) async {
    final row = await _client
        .from('students')
        .select()
        .eq('user_id', userId)
        .maybeSingle();
    if (row == null) return null;
    return Student.fromJson(row);
  }

  /// UC-ST-01: Create Student Profile.
  Future<void> createProfile(Student student) async {
    final strength = Student.computeProfileStrength(
      researchInterest: student.researchInterest,
      researchAreas: student.researchAreas,
      skills: student.skills,
      cvUrl: student.cvUrl,
      transcriptUrl: student.transcriptUrl,
      studentIdUrl: student.studentIdUrl,
    );
    final payload = student.toJson()..['profile_strength'] = strength;
    await _client.from('students').insert(payload);
  }

  /// UC-ST-02: Update Student Profile - recomputes profile_strength on save.
  Future<void> updateProfile(Student student) async {
    final strength = Student.computeProfileStrength(
      researchInterest: student.researchInterest,
      researchAreas: student.researchAreas,
      skills: student.skills,
      cvUrl: student.cvUrl,
      transcriptUrl: student.transcriptUrl,
      studentIdUrl: student.studentIdUrl,
    );
    final payload = student.toJson()..['profile_strength'] = strength;
    await _client.from('students').update(payload).eq('id', student.id);
  }

  /// UC-ST-03: Upload Academic Documents to the 'cvs' storage bucket.
  /// Accepted formats limited to PDF and common image types (per report).
  static const _allowedExtensions = ['pdf', 'png', 'jpg', 'jpeg'];

  Future<String> uploadDocument({
    required String studentId,
    required String fileName,
    required List<int> fileBytes,
  }) async {
    final ext = fileName.split('.').last.toLowerCase();
    if (!_allowedExtensions.contains(ext)) {
      throw Exception('Unsupported file type: .$ext. Allowed: PDF, PNG, JPG.');
    }
    final path = '$studentId/$fileName';
    await _client.storage.from('cvs').uploadBinary(
          path,
          Uint8List.fromList(fileBytes),
          fileOptions: const FileOptions(upsert: true),
        );
    return _client.storage.from('cvs').getPublicUrl(path);
  }

  /// UC-ST-07: bookmark / unbookmark a supervisor.
  Future<void> toggleSaveSupervisor({
    required String studentId,
    required String supervisorId,
    required bool save,
  }) async {
    if (save) {
      await _client.from('saved_supervisors').insert({
        'student_id': studentId,
        'supervisor_id': supervisorId,
      });
    } else {
      await _client
          .from('saved_supervisors')
          .delete()
          .eq('student_id', studentId)
          .eq('supervisor_id', supervisorId);
    }
  }
}
