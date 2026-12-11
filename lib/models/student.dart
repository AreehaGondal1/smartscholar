class Student {
  final String id;
  final String userId;
  final String fullName;
  final String email;
  final double cgpa;
  final String researchInterest;
  final List<String> researchAreas;
  final List<String> skills;
  final String degreeSought; // 'MPhil' or 'PhD'
  final String university;
  final bool verified;
  final bool needsFunding;
  final String? cvUrl;
  final String? transcriptUrl;
  final String? studentIdUrl;
  final int profileStrength;

  Student({
    required this.id,
    required this.userId,
    required this.fullName,
    required this.email,
    required this.cgpa,
    required this.researchInterest,
    required this.researchAreas,
    required this.skills,
    required this.degreeSought,
    required this.university,
    this.verified = false,
    this.needsFunding = false,
    this.cvUrl,
    this.transcriptUrl,
    this.studentIdUrl,
    this.profileStrength = 0,
  });

  factory Student.fromJson(Map<String, dynamic> json) => Student(
        id: json['id'] as String,
        userId: json['user_id'] as String,
        fullName: json['full_name'] as String,
        email: json['email'] as String,
        cgpa: (json['cgpa'] as num?)?.toDouble() ?? 0,
        researchInterest: json['research_interest'] as String? ?? '',
        researchAreas: List<String>.from(json['research_areas'] ?? []),
        skills: List<String>.from(json['skills'] ?? []),
        degreeSought: json['degree_sought'] as String? ?? 'MPhil',
        university: json['university'] as String? ?? '',
        verified: json['verified'] as bool? ?? false,
        needsFunding: json['needs_funding'] as bool? ?? false,
        cvUrl: json['cv_url'] as String?,
        transcriptUrl: json['transcript_url'] as String?,
        studentIdUrl: json['student_id_url'] as String?,
        profileStrength: json['profile_strength'] as int? ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'full_name': fullName,
        'email': email,
        'cgpa': cgpa,
        'research_interest': researchInterest,
        'research_areas': researchAreas,
        'skills': skills,
        'degree_sought': degreeSought,
        'university': university,
        'verified': verified,
        'needs_funding': needsFunding,
        'cv_url': cvUrl,
        'transcript_url': transcriptUrl,
        'student_id_url': studentIdUrl,
        'profile_strength': profileStrength,
      };

  /// Mirrors the report's profile-strength meter: a simple completeness
  /// score over the fields that matter most for matching.
  static int computeProfileStrength({
    required String researchInterest,
    required List<String> researchAreas,
    required List<String> skills,
    String? cvUrl,
    String? transcriptUrl,
    String? studentIdUrl,
  }) {
    var score = 0;
    if (researchInterest.trim().isNotEmpty) score += 25;
    if (researchAreas.isNotEmpty) score += 20;
    if (skills.isNotEmpty) score += 20;
    if (cvUrl != null) score += 15;
    if (transcriptUrl != null) score += 10;
    if (studentIdUrl != null) score += 10;
    return score.clamp(0, 100);
  }
}
