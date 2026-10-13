import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/core/constants/api_constants.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';

class SmtpConfig {
  const SmtpConfig({
    required this.host,
    required this.port,
    required this.user,
    required this.password,
    required this.useTls,
  });

  final String host;
  final int port;
  final String user;
  final String password;
  final bool useTls;
}

class EmailConfig {
  const EmailConfig({
    required this.fromEmailNational,
    required this.smtpNational,
    required this.fromEmailInternational,
    required this.smtpInternational,
    required this.fromEmailDefault,
    required this.ccEmails,
    this.updatedBy,
    this.updatedAt,
  });

  final String fromEmailNational;
  final SmtpConfig smtpNational;
  final String fromEmailInternational;
  final SmtpConfig smtpInternational;
  final String fromEmailDefault;
  final List<String> ccEmails;
  final String? updatedBy;
  final String? updatedAt;

  factory EmailConfig.fromJson(Map<String, dynamic> json) => EmailConfig(
        fromEmailNational: json['from_email_national'] as String? ?? '',
        smtpNational: SmtpConfig(
          host: json['smtp_host_national'] as String? ?? '',
          port: json['smtp_port_national'] as int? ?? 587,
          user: json['smtp_user_national'] as String? ?? '',
          password: json['smtp_password_national'] as String? ?? '',
          useTls: json['smtp_tls_national'] as bool? ?? true,
        ),
        fromEmailInternational: json['from_email_international'] as String? ?? '',
        smtpInternational: SmtpConfig(
          host: json['smtp_host_international'] as String? ?? '',
          port: json['smtp_port_international'] as int? ?? 587,
          user: json['smtp_user_international'] as String? ?? '',
          password: json['smtp_password_international'] as String? ?? '',
          useTls: json['smtp_tls_international'] as bool? ?? true,
        ),
        fromEmailDefault: json['from_email_default'] as String? ?? '',
        ccEmails: (json['cc_emails'] as List<dynamic>? ?? [])
            .map((e) => e.toString())
            .toList(),
        updatedBy: json['updated_by'] as String?,
        updatedAt: json['updated_at'] as String?,
      );
}

class EmailConfigNotifier extends AsyncNotifier<EmailConfig> {
  @override
  Future<EmailConfig> build() async {
    final client = ref.read(httpClientProvider);
    final data = await client.get(ApiConstants.emailConfig);
    return EmailConfig.fromJson(data as Map<String, dynamic>);
  }

  Future<void> save(Map<String, dynamic> body) async {
    final client = ref.read(httpClientProvider);
    final data = await client.patch(ApiConstants.emailConfig, body: body);
    state = AsyncData(EmailConfig.fromJson(data as Map<String, dynamic>));
  }
}

final emailConfigProvider =
    AsyncNotifierProvider<EmailConfigNotifier, EmailConfig>(
        EmailConfigNotifier.new);
