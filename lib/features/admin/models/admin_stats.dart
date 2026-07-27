class AdminUserStats {
  const AdminUserStats({
    required this.total,
    required this.active,
    required this.recentLogins30d,
    required this.byRole,
    required this.byEntity,
  });

  final int total;
  final int active;
  final int recentLogins30d;
  final List<({String role, int count})> byRole;
  final List<({String entityName, int count})> byEntity;

  factory AdminUserStats.fromJson(Map<String, dynamic> json) {
    List<({String role, int count})> byRole = [];
    if (json['by_role'] is List) {
      byRole = (json['by_role'] as List)
          .whereType<Map<String, dynamic>>()
          .map((e) => (
                role: e['role']?.toString() ?? '',
                count: e['count'] as int? ?? 0,
              ))
          .toList();
    }

    List<({String entityName, int count})> byEntity = [];
    if (json['by_entity'] is List) {
      byEntity = (json['by_entity'] as List)
          .whereType<Map<String, dynamic>>()
          .map((e) => (
                entityName: e['entity__name']?.toString() ?? 'Sans entité',
                count: e['count'] as int? ?? 0,
              ))
          .toList();
    }

    return AdminUserStats(
      total: json['total'] as int? ?? 0,
      active: json['active'] as int? ?? 0,
      recentLogins30d: json['recent_logins_30d'] as int? ?? 0,
      byRole: byRole,
      byEntity: byEntity,
    );
  }
}

class AdminDownloadStats {
  const AdminDownloadStats({
    required this.total,
    required this.last30Days,
    required this.byPlatform,
    required this.byVersion,
  });

  final int total;
  final int last30Days;
  final List<({String platform, int count})> byPlatform;
  final List<({String version, int count})> byVersion;

  factory AdminDownloadStats.fromJson(Map<String, dynamic> json) {
    List<({String platform, int count})> byPlatform = [];
    if (json['by_platform'] is List) {
      byPlatform = (json['by_platform'] as List)
          .whereType<Map<String, dynamic>>()
          .map((e) => (
                platform: e['platform']?.toString() ?? '',
                count: e['count'] as int? ?? 0,
              ))
          .toList();
    }

    List<({String version, int count})> byVersion = [];
    if (json['by_version'] is List) {
      byVersion = (json['by_version'] as List)
          .whereType<Map<String, dynamic>>()
          .map((e) => (
                version: e['version']?.toString() ?? '',
                count: e['count'] as int? ?? 0,
              ))
          .toList();
    }

    return AdminDownloadStats(
      total: json['total'] as int? ?? 0,
      last30Days: json['last_30_days'] as int? ?? 0,
      byPlatform: byPlatform,
      byVersion: byVersion,
    );
  }
}

class ActivityDay {
  const ActivityDay({
    required this.day,
    required this.total,
    required this.logins,
    required this.errors,
  });

  final String day;
  final int total;
  final int logins;
  final int errors;

  factory ActivityDay.fromJson(Map<String, dynamic> json) {
    return ActivityDay(
      day: json['day']?.toString() ?? '',
      total: json['total'] as int? ?? 0,
      logins: json['logins'] as int? ?? 0,
      errors: json['errors'] as int? ?? 0,
    );
  }
}

class ActivityTimeline {
  const ActivityTimeline({
    required this.periodDays,
    required this.byDay,
  });

  final int periodDays;
  final List<ActivityDay> byDay;

  factory ActivityTimeline.fromJson(Map<String, dynamic> json) {
    final byDay = (json['activity_by_day'] as List? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(ActivityDay.fromJson)
        .toList();

    return ActivityTimeline(
      periodDays: json['period_days'] as int? ?? 7,
      byDay: byDay,
    );
  }
}
