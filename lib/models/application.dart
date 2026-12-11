class Application {
  final String id;
  final String studentId;
  final String opportunityId;
  final String? coverLetter;
  final double? matchPct;
  final String status; // pending | shortlisted | accepted | rejected
  final DateTime createdAt;

  Application({
    required this.id,
    required this.studentId,
    required this.opportunityId,
    this.coverLetter,
    this.matchPct,
    this.status = 'pending',
    required this.createdAt,
  });

  factory Application.fromJson(Map<String, dynamic> json) => Application(
        id: json['id'] as String,
        studentId: json['student_id'] as String,
        opportunityId: json['opportunity_id'] as String,
        coverLetter: json['cover_letter'] as String?,
        matchPct: (json['match_pct'] as num?)?.toDouble(),
        status: json['status'] as String? ?? 'pending',
        createdAt: DateTime.parse(json['created_at'] as String),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'student_id': studentId,
        'opportunity_id': opportunityId,
        'cover_letter': coverLetter,
        'match_pct': matchPct,
        'status': status,
      };
}
