class Opportunity {
  final String id;
  final String supervisorId;
  final String title;
  final String description;
  final List<String> tags;
  final bool isOpen;

  Opportunity({
    required this.id,
    required this.supervisorId,
    required this.title,
    required this.description,
    this.tags = const [],
    this.isOpen = true,
  });

  factory Opportunity.fromJson(Map<String, dynamic> json) => Opportunity(
        id: json['id'] as String,
        supervisorId: json['supervisor_id'] as String,
        title: json['title'] as String,
        description: json['description'] as String,
        tags: List<String>.from(json['tags'] ?? []),
        isOpen: json['is_open'] as bool? ?? true,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'supervisor_id': supervisorId,
        'title': title,
        'description': description,
        'tags': tags,
        'is_open': isOpen,
      };
}
