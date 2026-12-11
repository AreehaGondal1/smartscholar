class Supervisor {
  final String id;
  final String userId;
  final String fullName;
  final String? department;
  final String university;
  final List<String> domains;
  final List<String> requiredSkills;
  final double minCgpa;
  final int maxStudents;
  final int currentStudents;
  final bool acceptingStudents;
  final bool fundingAvailable;

  Supervisor({
    required this.id,
    required this.userId,
    required this.fullName,
    this.department,
    required this.university,
    required this.domains,
    required this.requiredSkills,
    this.minCgpa = 0,
    this.maxStudents = 1,
    this.currentStudents = 0,
    this.acceptingStudents = true,
    this.fundingAvailable = false,
  });

  /// Computed column mirrored client-side: available_slots =
  /// greatest(max_students - current_students, 0), as defined in schema.sql.
  int get availableSlots => (maxStudents - currentStudents).clamp(0, maxStudents);

  factory Supervisor.fromJson(Map<String, dynamic> json) => Supervisor(
        id: json['id'] as String,
        userId: json['user_id'] as String,
        fullName: json['full_name'] as String,
        department: json['department'] as String?,
        university: json['university'] as String? ?? '',
        domains: List<String>.from(json['domains'] ?? []),
        requiredSkills: List<String>.from(json['required_skills'] ?? []),
        minCgpa: (json['min_cgpa'] as num?)?.toDouble() ?? 0,
        maxStudents: json['max_students'] as int? ?? 1,
        currentStudents: json['current_students'] as int? ?? 0,
        acceptingStudents: json['accepting_students'] as bool? ?? true,
        fundingAvailable: json['funding_available'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'full_name': fullName,
        'department': department,
        'university': university,
        'domains': domains,
        'required_skills': requiredSkills,
        'min_cgpa': minCgpa,
        'max_students': maxStudents,
        'current_students': currentStudents,
        'accepting_students': acceptingStudents,
        'funding_available': fundingAvailable,
      };
}
