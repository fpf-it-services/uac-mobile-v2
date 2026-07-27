class DashboardStats {
  const DashboardStats({
    required this.totalPartnerships,
    required this.activePartnerships,
    required this.totalProjects,
    required this.activeProjects,
    required this.totalPartners,
    required this.pendingAgreements,
    this.recentActivity = const [],
  });

  final int totalPartnerships;
  final int activePartnerships;
  final int totalProjects;
  final int activeProjects;
  final int totalPartners;
  final int pendingAgreements;
  final List<ActivityItem> recentActivity;

  factory DashboardStats.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>? ?? json;
    // Backend returns nested objects: {partnerships:{total,active}, projects:{...}, ...}
    final ps = data['partnerships'] as Map<String, dynamic>? ?? {};
    final pj = data['projects'] as Map<String, dynamic>? ?? {};
    final ag = data['agreements'] as Map<String, dynamic>? ?? {};
    final pa = data['partners'] as Map<String, dynamic>? ?? {};
    return DashboardStats(
      totalPartnerships: ps['total'] as int? ?? data['total_partnerships'] as int? ?? 0,
      activePartnerships: ps['active'] as int? ?? data['active_partnerships'] as int? ?? 0,
      totalProjects: pj['total'] as int? ?? data['total_projects'] as int? ?? 0,
      activeProjects: pj['in_progress'] as int? ?? data['active_projects'] as int? ?? 0,
      totalPartners: pa['total'] as int? ?? data['total_partners'] as int? ?? 0,
      pendingAgreements: ag['total'] as int? ?? data['pending_agreements'] as int? ?? 0,
      recentActivity: (data['recent_activity'] as List<dynamic>? ?? [])
          .map((e) => ActivityItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class ActivityItem {
  const ActivityItem({
    required this.id,
    required this.type,
    required this.title,
    required this.description,
    required this.createdAt,
  });

  final int id;
  final String type;
  final String title;
  final String description;
  final DateTime createdAt;

  factory ActivityItem.fromJson(Map<String, dynamic> json) => ActivityItem(
        id: json['id'] as int? ?? 0,
        type: json['type'] as String? ?? '',
        title: json['title'] as String? ?? '',
        description: json['description'] as String? ?? '',
        createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
            DateTime.now(),
      );
}

class AppStats {
  const AppStats({
    required this.totalUsers,
    required this.totalEntities,
    required this.totalPartnerships,
    required this.totalProjects,
  });

  final int totalUsers;
  final int totalEntities;
  final int totalPartnerships;
  final int totalProjects;

  factory AppStats.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>? ?? json;
    final ps = data['partnerships'] as Map<String, dynamic>? ?? {};
    final pj = data['projects'] as Map<String, dynamic>? ?? {};
    final us = data['users'] as Map<String, dynamic>? ?? {};
    final en = data['entities'] as Map<String, dynamic>? ?? {};
    return AppStats(
      totalUsers: us['total'] as int? ?? data['total_users'] as int? ?? 0,
      totalEntities: en['total'] as int? ?? data['total_entities'] as int? ?? 0,
      totalPartnerships: ps['total'] as int? ?? data['total_partnerships'] as int? ?? 0,
      totalProjects: pj['total'] as int? ?? data['total_projects'] as int? ?? 0,
    );
  }
}
