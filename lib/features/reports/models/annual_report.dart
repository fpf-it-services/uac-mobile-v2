class AnnualReport {
  const AnnualReport({
    required this.id,
    required this.projectId,
    required this.projectTitle,
    required this.year,
    required this.description,
    required this.createdAt,
    this.fileUrl,
    this.projectSlug,
  });

  final int id;
  final int projectId;
  final String projectTitle;
  final int year;
  final String description;
  final DateTime createdAt;
  final String? fileUrl;
  final String? projectSlug;

  factory AnnualReport.fromJson(Map<String, dynamic> json) => AnnualReport(
        id: json['id'] as int,
        projectId: json['project'] as int? ?? 0,
        projectTitle: json['project_title'] as String? ?? '',
        year: json['year'] as int? ?? DateTime.now().year,
        description: json['description'] as String? ?? '',
        createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
            DateTime.now(),
        fileUrl: json['file_url'] as String?,
        projectSlug: json['project_slug'] as String?,
      );
}
