class Project {
  const Project({
    required this.id,
    required this.title,
    required this.status,
    required this.startDate,
    this.endDate,
    this.description,
    this.partnershipTitle,
    this.entityName,
    this.slug,
    this.successRate,
    this.tags = const [],
    this.createdAt,
  });

  final int id;
  final String title;
  final String status;
  final DateTime startDate;
  final DateTime? endDate;
  final String? description;
  final String? partnershipTitle;
  final String? entityName;
  final String? slug;
  final double? successRate;
  final List<String> tags;
  final DateTime? createdAt;

  bool get isActive => status == 'in_progress' || status == 'active';

  factory Project.fromJson(Map<String, dynamic> json) => Project(
        id: json['id'] as int,
        title: json['title'] as String? ?? '',
        status: json['status'] as String? ?? '',
        startDate:
            DateTime.tryParse(json['start_date'] as String? ?? '') ?? DateTime.now(),
        endDate: json['end_date'] != null
            ? DateTime.tryParse(json['end_date'] as String)
            : null,
        description: json['description'] as String?,
        partnershipTitle: json['partnership_title'] as String?,
        entityName: json['entity_name'] as String?,
        slug: json['slug'] as String?,
        successRate: (json['success_rate'] as num?)?.toDouble(),
        tags: ((json['tags_data'] as List<dynamic>?) ??
                (json['tags'] as List<dynamic>?) ??
                [])
            .map((e) => e is Map ? (e['name']?.toString() ?? '') : e.toString())
            .where((t) => t.isNotEmpty)
            .toList(),
        createdAt: json['created_at'] != null
            ? DateTime.tryParse(json['created_at'] as String)
            : null,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'status': status,
        'start_date': startDate.toIso8601String(),
        if (endDate != null) 'end_date': endDate!.toIso8601String(),
        if (description != null) 'description': description,
      };
}

class ProjectActivity {
  const ProjectActivity({
    required this.id,
    required this.title,
    required this.status,
    required this.startDate,
    this.endDate,
    this.description,
    this.projectTitle,
  });

  final int id;
  final String title;
  final String status;
  final DateTime startDate;
  final DateTime? endDate;
  final String? description;
  final String? projectTitle;

  factory ProjectActivity.fromJson(Map<String, dynamic> json) =>
      ProjectActivity(
        id: json['id'] as int,
        title: json['title'] as String? ?? '',
        status: json['status'] as String? ?? '',
        startDate:
            DateTime.tryParse(json['start_date'] as String? ?? '') ?? DateTime.now(),
        endDate: json['end_date'] != null
            ? DateTime.tryParse(json['end_date'] as String)
            : null,
        description: json['description'] as String?,
        projectTitle: json['project_title'] as String?,
      );
}
