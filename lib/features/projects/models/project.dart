class ProjectMember {
  const ProjectMember({
    required this.id,
    required this.fullName,
    required this.email,
  });

  final int id;
  final String fullName;
  final String email;

  String get initials {
    final parts = fullName.trim().split(' ');
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    if (parts[0].isNotEmpty) return parts[0][0].toUpperCase();
    return '?';
  }

  factory ProjectMember.fromJson(Map<String, dynamic> json) => ProjectMember(
        id: json['id'] as int,
        fullName: json['full_name'] as String? ?? json['email'] as String? ?? '',
        email: json['email'] as String? ?? '',
      );
}

class ProjectComment {
  const ProjectComment({
    required this.id,
    this.activityId,
    required this.content,
    this.authorName,
    this.createdAt,
  });

  final int id;
  final int? activityId;
  final String content;
  final String? authorName;
  final DateTime? createdAt;

  factory ProjectComment.fromJson(Map<String, dynamic> json) => ProjectComment(
        id: json['id'] as int,
        activityId: json['activity'] as int?,
        content: json['content'] as String? ?? '',
        authorName: json['author_name'] as String?,
        createdAt: json['created_at'] != null
            ? DateTime.tryParse(json['created_at'] as String)
            : null,
      );
}

class ProjectFile {
  const ProjectFile({
    required this.id,
    required this.name,
    this.file,
    this.fileType,
    this.fileSize,
    this.activityId,
    this.createdAt,
  });

  final int id;
  final String name;
  final String? file;
  final String? fileType;
  final int? fileSize;
  final int? activityId;
  final DateTime? createdAt;

  String get displaySize {
    if (fileSize == null) return '';
    if (fileSize! < 1024) return '${fileSize}o';
    if (fileSize! < 1024 * 1024) return '${(fileSize! / 1024).toStringAsFixed(1)} Ko';
    return '${(fileSize! / (1024 * 1024)).toStringAsFixed(1)} Mo';
  }

  factory ProjectFile.fromJson(Map<String, dynamic> json) => ProjectFile(
        id: json['id'] as int,
        name: json['name'] as String? ?? '',
        file: json['file'] as String?,
        fileType: json['file_type'] as String?,
        fileSize: json['file_size'] as int?,
        activityId: json['activity'] as int?,
        createdAt: json['created_at'] != null
            ? DateTime.tryParse(json['created_at'] as String)
            : null,
      );
}

class ProjectActivity {
  const ProjectActivity({
    required this.id,
    required this.title,
    required this.status,
    this.description,
    this.priority,
    this.completionPercentage,
    this.dueDate,
    this.assignedToName,
    this.order,
    this.comments = const [],
    // legacy compat
    this.startDate,
    this.endDate,
    this.projectTitle,
  });

  final int id;
  final String title;
  final String status;
  final String? description;
  final String? priority;
  final double? completionPercentage;
  final DateTime? dueDate;
  final String? assignedToName;
  final int? order;
  final List<ProjectComment> comments;

  // kept for backward compat with activity list screen
  final DateTime? startDate;
  final DateTime? endDate;
  final String? projectTitle;

  factory ProjectActivity.fromJson(Map<String, dynamic> json) => ProjectActivity(
        id: json['id'] as int,
        title: json['title'] as String? ?? '',
        status: json['status'] as String? ?? '',
        description: json['description'] as String?,
        priority: json['priority'] as String?,
        completionPercentage:
            (json['completion_percentage'] as num?)?.toDouble(),
        dueDate: json['due_date'] != null
            ? DateTime.tryParse(json['due_date'] as String)
            : null,
        assignedToName: json['assigned_to_name'] as String?,
        order: json['order'] as int?,
        startDate: json['start_date'] != null
            ? DateTime.tryParse(json['start_date'] as String)
            : null,
        endDate: json['end_date'] != null
            ? DateTime.tryParse(json['end_date'] as String)
            : null,
        projectTitle: json['project_title'] as String?,
      );
}

class Project {
  const Project({
    required this.id,
    required this.title,
    required this.status,
    required this.startDate,
    this.endDate,
    this.number,
    this.slug,
    this.description,
    this.objectives,
    this.coordinator,
    this.donorOrPtf,
    this.amount,
    this.currency,
    this.amountXof,
    this.duration,
    this.partnershipTitle,
    this.partnershipId,
    this.entityName,
    this.beneficiaryEntityId,
    this.beneficiaryEntityName,
    this.creatorName,
    this.memberCount,
    this.activityCount,
    this.successRate,
    this.tags = const [],
    this.tagIds = const [],
    this.membersData = const [],
    this.activities = const [],
    this.comments = const [],
    this.files = const [],
    this.createdAt,
  });

  final int id;
  final String title;
  final String status;
  final DateTime startDate;
  final DateTime? endDate;
  final String? number;
  final String? slug;
  final String? description;
  final String? objectives;
  final String? coordinator;
  final String? donorOrPtf;
  final double? amount;
  final String? currency;
  final double? amountXof;
  final int? duration;
  final String? partnershipTitle;
  final int? partnershipId;
  final String? entityName;
  final int? beneficiaryEntityId;
  final String? beneficiaryEntityName;
  final String? creatorName;
  final int? memberCount;
  final int? activityCount;
  final double? successRate;
  final List<String> tags;
  final List<int> tagIds;
  final List<ProjectMember> membersData;
  final List<ProjectActivity> activities;
  final List<ProjectComment> comments;
  final List<ProjectFile> files;
  final DateTime? createdAt;

  bool get isActive => status == 'in_progress' || status == 'active';

  List<ProjectComment> get projectComments =>
      comments.where((c) => c.activityId == null).toList();

  factory Project.fromJson(Map<String, dynamic> json) {
    final tagsData = (json['tags_data'] as List<dynamic>?) ?? [];
    return Project(
      id: json['id'] as int,
      title: json['title'] as String? ?? '',
      status: json['status'] as String? ?? '',
      startDate: DateTime.tryParse(json['start_date'] as String? ?? '') ??
          DateTime.now(),
      endDate: json['end_date'] != null
          ? DateTime.tryParse(json['end_date'] as String)
          : null,
      number: json['number'] as String?,
      slug: json['slug'] as String?,
      description: json['description'] as String?,
      objectives: json['objectives'] as String?,
      coordinator: json['coordinator'] as String?,
      donorOrPtf: json['donor_or_ptf'] as String?,
      amount: (json['amount'] as num?)?.toDouble(),
      currency: json['currency'] as String?,
      amountXof: (json['amount_xof'] as num?)?.toDouble(),
      duration: json['duration'] as int?,
      partnershipTitle: json['partnership_title'] as String?,
      partnershipId: json['partnership'] as int?,
      entityName: json['entity_name'] as String?,
      beneficiaryEntityId: json['beneficiary_entity'] as int?,
      beneficiaryEntityName: json['beneficiary_entity_name'] as String?,
      creatorName: json['creator_name'] as String?,
      memberCount: json['member_count'] as int?,
      activityCount: json['activity_count'] as int?,
      successRate: (json['success_rate'] as num?)?.toDouble(),
      tags: tagsData
          .map((e) => e is Map ? (e['name']?.toString() ?? '') : e.toString())
          .where((t) => t.isNotEmpty)
          .toList(),
      tagIds: tagsData
          .map((e) => e is Map ? (e['id'] as int? ?? 0) : 0)
          .where((id) => id > 0)
          .toList(),
      membersData: ((json['members_data'] as List<dynamic>?) ?? [])
          .map((e) => ProjectMember.fromJson(e as Map<String, dynamic>))
          .toList(),
      activities: ((json['activities'] as List<dynamic>?) ?? [])
          .map((e) => ProjectActivity.fromJson(e as Map<String, dynamic>))
          .toList(),
      comments: ((json['comments'] as List<dynamic>?) ?? [])
          .map((e) => ProjectComment.fromJson(e as Map<String, dynamic>))
          .toList(),
      files: ((json['files'] as List<dynamic>?) ?? [])
          .map((e) => ProjectFile.fromJson(e as Map<String, dynamic>))
          .toList(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'status': status,
        'start_date': startDate.toIso8601String(),
        if (endDate != null) 'end_date': endDate!.toIso8601String(),
        if (description != null) 'description': description,
      };
}
