import 'package:flutter/material.dart';
import 'package:uac_app/core/theme/app_colors.dart';

class AuditLog {
  const AuditLog({
    required this.id,
    required this.category,
    required this.action,
    required this.severity,
    required this.description,
    required this.success,
    required this.timestamp,
    this.userEmail,
    this.userFullName,
    this.ipAddress,
    this.requestPath,
    this.errorMessage,
  });

  final int id;
  final String? userEmail;
  final String? userFullName;
  final String category;
  final String action;
  final String severity;
  final String description;
  final String? ipAddress;
  final String? requestPath;
  final String? errorMessage;
  final bool success;
  final DateTime timestamp;

  factory AuditLog.fromJson(Map<String, dynamic> json) {
    return AuditLog(
      id: json['id'] as int? ?? 0,
      userEmail: json['user_email']?.toString(),
      userFullName: json['user_full_name']?.toString(),
      category: json['category']?.toString() ?? '',
      action: json['action']?.toString() ?? '',
      severity: json['severity']?.toString() ?? 'info',
      description: json['description']?.toString() ?? '',
      ipAddress: json['ip_address']?.toString(),
      requestPath: json['request_path']?.toString(),
      errorMessage: json['error_message']?.toString(),
      success: json['success'] as bool? ?? true,
      timestamp: DateTime.tryParse(json['timestamp']?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  String get userName => userFullName ?? userEmail ?? 'Inconnu';
  String? get details => errorMessage?.isNotEmpty == true ? errorMessage : (description.isNotEmpty ? description : null);

  String get severityLabel => switch (severity) {
        'info' => 'Info',
        'warning' => 'Avert.',
        'error' => 'Erreur',
        'critical' => 'Critique',
        _ => severity,
      };

  Color get severityColor => switch (severity) {
        'info' => AppColors.info,
        'warning' => AppColors.warning,
        'error' => AppColors.error,
        'critical' => const Color(0xFF7C3AED),
        _ => AppColors.muted,
      };

  String get categoryLabel => switch (category) {
        'auth' => 'Auth',
        'user_management' => 'Utilisateurs',
        'partnership' => 'Partenariat',
        'project' => 'Projet',
        'report' => 'Rapport',
        'system' => 'Système',
        'security' => 'Sécurité',
        _ => category,
      };
}

class AuditSummary {
  const AuditSummary({
    required this.total,
    required this.failures,
    required this.securityEvents,
    required this.activeUsers,
    required this.byCategory,
    required this.bySeverity,
  });

  final int total;
  final int failures;
  final int securityEvents;
  final int activeUsers;
  final List<({String category, int count})> byCategory;
  final List<({String severity, int count})> bySeverity;

  factory AuditSummary.fromJson(Map<String, dynamic> json) {
    List<({String category, int count})> parseCategories(dynamic raw) {
      if (raw is! List) return [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map((e) => (
                category: e['category']?.toString() ?? '',
                count: e['count'] as int? ?? 0,
              ))
          .toList();
    }

    List<({String severity, int count})> parseSeverities(dynamic raw) {
      if (raw is! List) return [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map((e) => (
                severity: e['severity']?.toString() ?? '',
                count: e['count'] as int? ?? 0,
              ))
          .toList();
    }

    return AuditSummary(
      total: json['total'] as int? ?? 0,
      failures: json['failures'] as int? ?? 0,
      securityEvents: json['security_events'] as int? ?? 0,
      activeUsers: json['active_users'] as int? ?? 0,
      byCategory: parseCategories(json['by_category']),
      bySeverity: parseSeverities(json['by_severity']),
    );
  }
}
